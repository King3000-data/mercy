class_name FootIK
extends SkeletonModifier3D
## Ground-contact layer for every humanoid CharacterModel (generic per skeleton: works for any
## mesh set skinned to the shared UE/MPFB humanoid rig, incl. new/replacement Elias models).
## Runs after the AnimationPlayer and AnimLayer each frame:
##  1. sole points: the lowest shoe/foot vertices (bottom 4 cm in rest) are sampled once from the
##     visible skinned meshes and stored in foot/ball bone space, so the real sole (not the ankle
##     joint) is tracked in every pose;
##  2. per foot a ground ray under the heel and the toe (collision layer 1 = world) gives height
##     and normal; the foot keeps its animated clearance above the REAL ground and is never below it;
##  3. pelvis drops/raises by the lower foot's correction (smoothed) so legs can reach down steps
##     and slopes; the other leg bends;
##  4. analytic two-bone IK (thigh/calf, knee kept in its animated bend plane) puts each ankle on
##     target; planted feet rotate to the ground normal.
## Owner sets `grounded` (Actor: is_on_floor) so jumps/falls leave the legs free.

const SOLE_BAND := 0.04       # rest-pose height band that counts as sole (m)
const MAX_POINTS := 24
const RAY_UP := 0.75
const RAY_DOWN := 0.9
const PLANT_LO := 0.03
const PLANT_HI := 0.14
const CULL_DIST := 32.0
const VERIFY_CELL := 0.04   # plan-grid for the verify pass rays (m)
static var cull_enabled := true   # tests/captures measure every character regardless of camera

var grounded := true
var enabled_ik := true      # false = measure only (tests compare against the raw animation)
const FOOT_DETAIL_LAYER := 32   # visual-exact step/tread collision that only feet see
const MOVE_PROXY_LAYER := 64    # smooth ramps only the capsule rides (never sampled by feet)
var ray_mask := 1 | FOOT_DETAIL_LAYER
var bones := {}               # "thigh_l" -> idx ...
var soles := {"l": [], "r": []}   # Array of [bone_idx, local Vector3]
var ready_soles := false
var pelvis_off := 0.0         # world metres applied to the pelvis (smoothed)
var weight := 1.0
var last := {}                # debug/test: per side {"anim_h", "shift", "ground"}
var exclude: Array[RID] = []
var _pel_w := 0.0
var _pel_w_init := false
var _mesh_sig := ""


func setup(skel: Skeleton3D) -> void:
	for k in ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]:
		var i := Retarget.find_bone(skel, k)
		if i >= 0:
			bones[k] = i


func has_legs() -> bool:
	for k in ["pelvis", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
		if not bones.has(k):
			return false
	return true


func _foot_set(skel: Skeleton3D, side: String) -> Dictionary:
	var out := {}
	var stack: Array = [bones["foot_" + side]]
	while not stack.is_empty():
		var b: int = stack.pop_back()
		out[b] = true
		for c in skel.get_bone_children(b):
			stack.append(c)
	return out


var _sig_tick := 0
## true for the player: the per-sample verify pass runs every frame. Other characters run it every
## other frame and re-apply the last correction in between (v0.5 perf: verify was ~70% of FootIK).
var full_rate := true
var _vcache := {"l": 0.0, "r": 0.0}
var _vframe := 0
var _q: PhysicsRayQueryParameters3D


func _signature(skel: Skeleton3D) -> String:
	var s := ""
	for mi in skel.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree() and mi.mesh:
			s += str(mi.get_instance_id()) + ","
	return s


## Samples the sole points from the currently visible skinned meshes (call again after swapping
## boots/models; it also re-runs automatically when the visible mesh set changes).
func refresh(skel: Skeleton3D = null) -> void:
	if skel == null:
		skel = get_skeleton()
	if skel == null or not has_legs():
		return
	_mesh_sig = _signature(skel)
	# v0.3 perf: the vertex scan below runs in GDScript over every skinned vertex (200-450 ms per
	# character). Instances of one model share mesh/skin resources and rest pose, so cache the result
	# by resource identity; only the first character of a given outfit pays, during the load prewarm.
	var key := _resource_key(skel)
	if _sole_cache.has(key):
		soles = _sole_cache[key].duplicate(true)
		ready_soles = not soles["l"].is_empty() and not soles["r"].is_empty()
		return
	var rest_g: Array[Transform3D] = []
	rest_g.resize(skel.get_bone_count())
	for b in skel.get_bone_count():
		rest_g[b] = skel.get_bone_global_rest(b)
	var sets := {"l": _foot_set(skel, "l"), "r": _foot_set(skel, "r")}
	var cand := {"l": [], "r": []}
	var min_y := {"l": INF, "r": INF}
	for node in skel.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.is_visible_in_tree():
			continue
		var skin := mi.skin
		var bind_bone: Array[int] = []
		for j in skin.get_bind_count():
			var bb := skin.get_bind_bone(j)
			if bb < 0:
				bb = skel.find_bone(skin.get_bind_name(j))
			bind_bone.append(bb)
		var touches_feet := false
		for bb in bind_bone:
			if sets["l"].has(bb) or sets["r"].has(bb):
				touches_feet = true
				break
		if not touches_feet:
			continue
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bw = arr[Mesh.ARRAY_BONES]
			var ww = arr[Mesh.ARRAY_WEIGHTS]
			if bw == null or ww == null or verts.is_empty():
				continue
			var per := int(bw.size() / verts.size())
			for v in verts.size():
				var best := -1
				var bestw := 0.0
				var p := Vector3.ZERO
				var wsum := 0.0
				for k in per:
					var w: float = ww[v * per + k]
					if w <= 0.0:
						continue
					var j: int = bw[v * per + k]
					if j < 0 or j >= bind_bone.size() or bind_bone[j] < 0:
						continue
					var b := bind_bone[j]
					p += (rest_g[b] * skin.get_bind_pose(j) * verts[v]) * w
					wsum += w
					if w > bestw:
						bestw = w
						best = b
				if best < 0 or wsum <= 0.0 or bestw < 0.55:
					continue
				p /= wsum
				for side in ["l", "r"]:
					if sets[side].has(best):
						cand[side].append([best, p])
						min_y[side] = minf(min_y[side], p.y)
	for side in ["l", "r"]:
		var pts: Array = []
		for c in cand[side]:
			if (c[1] as Vector3).y <= min_y[side] + SOLE_BAND:
				pts.append(c)
		# keep an even spread along the foot (sorted heel->toe) plus the extremes
		pts.sort_custom(func(a, b): return (a[1] as Vector3).z < (b[1] as Vector3).z)
		var keep: Array = []
		if pts.size() <= MAX_POINTS:
			keep = pts
		else:
			for i in MAX_POINTS:
				keep.append(pts[int(round(float(i) * (pts.size() - 1) / float(MAX_POINTS - 1)))])
		soles[side] = []
		for c in keep:
			var b: int = c[0]
			soles[side].append([b, rest_g[b].affine_inverse() * (c[1] as Vector3)])
	ready_soles = not soles["l"].is_empty() and not soles["r"].is_empty()
	_sole_cache[key] = soles.duplicate(true)


static var _sole_cache := {}

func _resource_key(skel: Skeleton3D) -> String:
	var k := str(skel.get_bone_count()) + "|" + str(skel.get_bone_global_rest(0)) + "|"
	for node in skel.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh and mi.skin and mi.is_visible_in_tree():
			k += str(mi.mesh.get_instance_id()) + ":" + str(mi.skin.get_instance_id()) + ","
	return k


## World-space sole points for one side under the skeleton's current pose.
func sole_points(side: String, skel: Skeleton3D = null) -> PackedVector3Array:
	if skel == null:
		skel = get_skeleton()
	var out := PackedVector3Array()
	var xf := skel.global_transform
	# v0.5 perf: sole samples share 1-3 bones; fetch each bone's global pose once per call (each
	# get_bone_global_pose after a set_bone_global_pose re-resolves the dirty pose chain).
	var cache := {}
	for s in soles[side]:
		var bi: int = s[0]
		var g: Transform3D
		if cache.has(bi):
			g = cache[bi]
		else:
			g = xf * skel.get_bone_global_pose(bi)
			cache[bi] = g
		out.append(g * (s[1] as Vector3))
	return out


func _ray(space: PhysicsDirectSpaceState3D, at: Vector3, top: float, bottom: float) -> Dictionary:
	# v0.5 perf: one reused query object (allocation was a large share of the per-ray GDScript cost)
	if _q == null:
		_q = PhysicsRayQueryParameters3D.new()
		_q.hit_back_faces = false
	_q.from = Vector3(at.x, top, at.z)
	_q.to = Vector3(at.x, bottom, at.z)
	_q.collision_mask = ray_mask
	_q.exclude = exclude
	perf_rays += 1
	return space.intersect_ray(_q)


## Dev perf counters (read by slice_autotest PHASETICK): total usec spent in _process_modification.
static var perf_us := 0
static var perf_calls := 0
static var perf_rays := 0
static var perf_verify_us := 0
static var perf_flat := 0
## Dev A/B of the v0.5 perf shortcuts: `-- --fik=noflat,noring,half,grid,iter2` (defaults: flat+ring on)
static var _fik_opts := ""


static func _opt(k: String) -> bool:
	if _fik_opts == "":
		_fik_opts = "-"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--fik="):
				_fik_opts = a.substr(6)
	return _fik_opts.contains(k)
static var perf_sides := 0


func _process_modification() -> void:
	var _t0 := Time.get_ticks_usec()
	_process_mod_inner()
	perf_us += Time.get_ticks_usec() - _t0
	perf_calls += 1


func _process_mod_inner() -> void:
	var skel := get_skeleton()
	if skel == null or not has_legs() or not skel.is_inside_tree():
		return
	# v0.5 perf: the visible-mesh signature walks every MeshInstance under the rig and builds a string;
	# per frame per character that cost ~1-2 ms in 3-enemy fights. Re-check every 20 frames instead
	# (a model/boot swap is picked up within a third of a second).
	_sig_tick -= 1
	if not ready_soles or (_sig_tick <= 0 and _signature(skel) != _mesh_sig):
		refresh(skel)
		if not ready_soles:
			return
	if _sig_tick <= 0:
		_sig_tick = 20
	if _culled(skel):
		_shift_pelvis(skel, pelvis_off)
		return
	var dt := clampf(get_process_delta_time(), 0.0, 0.05)
	weight = move_toward(weight, 1.0 if grounded else 0.0, dt * 8.0)
	if weight <= 0.001:
		pelvis_off = lerpf(pelvis_off, 0.0, clampf(dt * 10.0, 0.0, 1.0))
		_pel_w_init = false
		_shift_pelvis(skel, pelvis_off)
		return
	var space := skel.get_world_3d().direct_space_state
	var owner3d := _character_root(skel)
	var root_y := owner3d.global_position.y if owner3d else skel.global_position.y
	var info := {}
	for side in ["l", "r"]:
		var pts := sole_points(side, skel)
		var lo := INF
		var heel := pts[0]
		var toe := pts[pts.size() - 1]
		for p in pts:
			lo = minf(lo, p.y)
		var anim_h := lo - root_y
		var top := maxf(root_y, lo) + RAY_UP
		var hits := []
		for at in [heel, toe]:
			var h := _ray(space, at, top, root_y - RAY_DOWN)
			hits.append(h)
		if hits[0].is_empty() or hits[1].is_empty():
			# heel/toe overhang an edge (wall-walk lip, tread nosing): any sole point that is over
			# collision stands in for the missing end, so a half-supported foot is still solved.
			var alt := {}
			for p in pts:
				var h2 := _ray(space, p, top, root_y - RAY_DOWN)
				if not h2.is_empty() and (alt.is_empty() or (h2.position as Vector3).y > (alt.position as Vector3).y):
					alt = h2
			if not alt.is_empty():
				if hits[0].is_empty():
					hits[0] = alt
				if hits[1].is_empty():
					hits[1] = alt
		if hits[0].is_empty() and hits[1].is_empty():
			info[side] = {"ok": false, "anim_h": anim_h}
			continue
		var hh: Dictionary = hits[0] if not hits[0].is_empty() else hits[1]
		var th: Dictionary = hits[1] if not hits[1].is_empty() else hits[0]
		var axis := Vector2(toe.x - heel.x, toe.z - heel.z)
		var need := -INF
		var g_low := 0.0
		var low_p := pts[0]
		for p in pts:
			var t := 0.5 if axis.length_squared() < 1e-6 else Vector2(p.x - heel.x, p.z - heel.z).dot(axis) / axis.length_squared()
			var hit: Dictionary = hh if t < 0.5 else th
			var g := _plane_y(hit, p)
			need = maxf(need, g - p.y)
			if p.y <= low_p.y:
				low_p = p
				g_low = g
		var plant := 1.0 - smoothstep(PLANT_LO, PLANT_HI, anim_h)
		# a planted foot sits ON the ground; a lifting/swinging foot keeps its animated clearance
		var target_low := g_low + maxf(anim_h, 0.0) * (1.0 - plant)
		var shift := maxf(target_low - low_p.y, need)
		var n: Vector3 = ((hh.normal as Vector3) + (th.normal as Vector3)).normalized()
		# flat support: heel and toe land on the same level, upright surface of the same collider -> the
		# plane solution is exact and the per-sample verify pass below can be skipped (v0.5 perf).
		# (gentle ground only, <= ~16 deg: test_foot_contact slope25 needs the per-sample verify)
		var flat: bool = (hh.normal as Vector3).dot(th.normal as Vector3) > 0.999 \
			and (hh.normal as Vector3).y > 0.96 \
			and absf(_plane_y(hh, th.position) - (th.position as Vector3).y) < 0.002 \
			and hh.get("collider_id", 0) == th.get("collider_id", 1)
		if flat and not _opt("noring"):
			# the plane must also extend 12 cm around the foot (front/back/both sides): a wall-top edge,
			# stair nosing or kerb beside the foot disqualifies it, since the leg solve can move the
			# footprint sideways onto it. 4 rays instead of the 24-72 per-sample verify rays.
			var mid := (heel + toe) * 0.5
			var ax := Vector3(toe.x - heel.x, 0.0, toe.z - heel.z)
			ax = ax.normalized() if ax.length_squared() > 1e-6 else Vector3.RIGHT
			var lat := Vector3(-ax.z, 0.0, ax.x)
			for off in [ax * (0.5 * Vector2(toe.x - heel.x, toe.z - heel.z).length() + 0.12), -ax * (0.5 * Vector2(toe.x - heel.x, toe.z - heel.z).length() + 0.12), lat * 0.12, -lat * 0.12]:
				var at: Vector3 = mid + off
				var hr := _ray(space, at, top, root_y - RAY_DOWN)
				# coplanar neighbouring colliders (tiled floors) count as the same support; a kerb, step or
				# wall-top edge breaks the plane test either way
				if _opt("dbgring") and Engine.get_process_frames() % 120 == 0:
					print("RINGDBG ", skel.get_parent().get_parent().name, " ", side, " off=", off, " empty=", hr.is_empty(), " dy=", (absf(_plane_y(hh, hr.position) - (hr.position as Vector3).y) if not hr.is_empty() else -1.0), " col=", (hr.collider.name if not hr.is_empty() and hr.collider else "-"), " heelcol=", hh.collider.name if hh.collider else "-")
				if hr.is_empty() or absf(_plane_y(hh, hr.position) - (hr.position as Vector3).y) > 0.002:
					flat = false
					break
		perf_sides += 1
		if flat:
			perf_flat += 1
		info[side] = {"ok": true, "anim_h": anim_h, "shift": shift, "normal": n, "plant": plant, "ground": g_low, "flat": flat}
	if not enabled_ik:
		last = info
		return
	var shifts: Array[float] = []
	for side in ["l", "r"]:
		if info[side].ok:
			shifts.append(info[side].shift)
	if shifts.is_empty():
		last = info
		return
	var want: float = float(shifts.min()) * weight
	# The pelvis world height is smoothed only while RISING (eases out of crouches, absorbs the
	# capsule's step-up pop); it drops at once whenever a foot needs the reach, so no foot floats.
	var target_w := root_y + want
	if _pel_w_init:
		_pel_w = clampf(lerpf(_pel_w, target_w, clampf(dt * 12.0, 0.0, 1.0)), target_w - 0.10, target_w)
	else:
		_pel_w = target_w
		_pel_w_init = true
	pelvis_off = _pel_w - root_y
	_shift_pelvis(skel, pelvis_off)
	var inv := skel.global_transform.affine_inverse()
	for side in ["l", "r"]:
		if not info[side].ok:
			continue
		var d: float = (info[side].shift * weight) - pelvis_off
		_leg(skel, side, inv.basis * Vector3(0, d, 0), inv.basis * (info[side].normal as Vector3), float(info[side].plant) * weight)
	# Rotation moves heel/toe horizontally; a stair edge may now be under a DIFFERENT tread.
	# Resolve against the actual collision at every final sole sample, not an interpolated plane.
	# Repeat after the leg solve because reach clamping can also change its horizontal footprint.
	# Every pass tests every sole point (a tread can sit under mid-foot, and each leg correction moves
	# the footprint onto a different tread); further passes run only if the previous one corrected.
	# Measured cost: no difference vs FootIK disabled in the native A/B (Iris Xe).
	var _tv := Time.get_ticks_usec()
	_vframe += 1
	if not full_rate and _vframe % 2 == 1 and _opt("half"):
		for side in ["l", "r"]:
			if info[side].ok and not info[side].get("flat", false) and absf(_vcache[side]) > 0.0005:
				_leg(skel, side, inv.basis * Vector3(0, _vcache[side] * weight, 0), Vector3.UP, 0.0)
		perf_verify_us += Time.get_ticks_usec() - _tv
		last = info
		return
	_vcache = {"l": 0.0, "r": 0.0}
	for iteration in (2 if _opt("iter2") else 3):
		var moved := false
		for side in ["l", "r"]:
			if not info[side].ok or (info[side].get("flat", false) and not _opt("noflat")):
				continue
			var need := -INF
			# samples closer than VERIFY_CELL in plan share one ray from the lowest of them (v0.5 perf)
			var cells := {}
			for p in sole_points(side, skel):
				var key := Vector2i(floori(p.x / VERIFY_CELL), floori(p.z / VERIFY_CELL)) if _opt("grid") else Vector2i(cells.size(), 0)
				if not cells.has(key) or p.y < (cells[key] as Vector3).y:
					cells[key] = p
			for p in cells.values():
				var hit := _ray(space, p, maxf(root_y, p.y) + RAY_UP, minf(root_y, p.y) - RAY_DOWN)
				if not hit.is_empty():
					need = maxf(need, (hit.position as Vector3).y - p.y)
			if need == -INF:
				continue
			# Swing clearance stays animated. Only planted feet may be pulled down onto a tread.
			if float(info[side].plant) < 0.99:
				need = maxf(need, 0.0)
			if absf(need) > 0.0005:
				moved = true
				_leg(skel, side, inv.basis * Vector3(0, need * weight, 0), Vector3.UP, 0.0)
				_vcache[side] += need
		if not moved:
			break
	perf_verify_us += Time.get_ticks_usec() - _tv
	last = info


## Far characters (> CULL_DIST from the camera) keep their last pelvis offset and skip all rays:
## at that distance a centimetre of contact is sub-pixel.
func _culled(skel: Skeleton3D) -> bool:
	if not cull_enabled:
		return false
	var cam := skel.get_viewport().get_camera_3d() if skel.get_viewport() else null
	if cam == null:
		return false
	return cam.global_position.distance_squared_to(skel.global_position) > CULL_DIST * CULL_DIST


func _character_root(skel: Skeleton3D) -> Node3D:
	var n: Node = skel
	while n:
		if n is CharacterModel:
			return n as Node3D
		n = n.get_parent()
	return null


static func _plane_y(hit: Dictionary, p: Vector3) -> float:
	var hp: Vector3 = hit.position
	var n: Vector3 = hit.normal
	if n.y < 0.2:
		return hp.y
	return hp.y - (n.x * (p.x - hp.x) + n.z * (p.z - hp.z)) / n.y


func _shift_pelvis(skel: Skeleton3D, off: float) -> void:
	if absf(off) < 1e-5:
		return
	var p: int = bones["pelvis"]
	var g := skel.get_bone_global_pose(p)
	g.origin += skel.global_transform.affine_inverse().basis * Vector3(0, off, 0)
	skel.set_bone_global_pose(p, g)


func _leg(skel: Skeleton3D, side: String, delta: Vector3, n_local: Vector3, plant: float) -> void:
	var ti: int = bones["thigh_" + side]
	var ci: int = bones["calf_" + side]
	var fi: int = bones["foot_" + side]
	var thigh := skel.get_bone_global_pose(ti)
	var calf := skel.get_bone_global_pose(ci)
	var foot := skel.get_bone_global_pose(fi)
	var hip := thigh.origin
	var knee := calf.origin
	var ankle := foot.origin
	var target := ankle + delta
	var a := hip.distance_to(knee)
	var b := knee.distance_to(ankle)
	if a < 1e-4 or b < 1e-4:
		return
	var to_t := target - hip
	var dist := clampf(to_t.length(), absf(a - b) + 1e-3, a + b - 1e-3)
	var dir := to_t.normalized()
	target = hip + dir * dist
	var bend := (knee - hip) - dir * (knee - hip).dot(dir)
	if bend.length() < 1e-4:
		bend = (skel.global_transform.affine_inverse().basis * (skel.global_transform.basis.z)).normalized()
		bend = bend - dir * bend.dot(dir)
	bend = bend.normalized()
	var cos_h := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var new_knee := hip + dir * a * cos_h + bend * a * sqrt(1.0 - cos_h * cos_h)
	var q1 := _arc(knee - hip, new_knee - hip)
	var foot_basis := foot.basis
	skel.set_bone_global_pose(ti, Transform3D(Basis(q1) * thigh.basis, hip))
	var calf2 := skel.get_bone_global_pose(ci)
	var ankle2 := skel.get_bone_global_pose(fi).origin
	var q2 := _arc(ankle2 - calf2.origin, target - calf2.origin)
	skel.set_bone_global_pose(ci, Transform3D(Basis(q2) * calf2.basis, calf2.origin))
	# foot keeps its animated orientation, tilted onto the ground when planted
	var tilt := Quaternion.IDENTITY
	if plant > 0.0 and n_local.length() > 0.1:
		var up_l := (skel.global_transform.affine_inverse().basis * Vector3.UP).normalized()
		tilt = Quaternion.IDENTITY.slerp(_arc(up_l, n_local.normalized()), clampf(plant, 0.0, 1.0))
	skel.set_bone_global_pose(fi, Transform3D(Basis(tilt) * foot_basis, skel.get_bone_global_pose(fi).origin))


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	if from.length() < 1e-6 or to.length() < 1e-6:
		return Quaternion.IDENTITY
	var f := from.normalized()
	var t := to.normalized()
	if f.dot(t) > 0.999999:
		return Quaternion.IDENTITY
	if f.dot(t) < -0.999999:
		return Quaternion(f.cross(Vector3.RIGHT).normalized(), PI)
	return Quaternion(f, t)
