class_name Retarget
extends RefCounted
## Runtime animation retargeting: bakes the UAL animation library (res://assets/characters/ual/anims.glb)
## onto any character skeleton that uses the same UE-style bone names (MPFB game_engine rig, see
## docs/art-pipeline.md). Works in model space: each bone gets the source bone's world-space rotation
## delta from its rest pose, applied on top of the target's own rest. Pelvis height scales by hip height;
## horizontal root motion is dropped (gameplay owns position). Results are cached per skeleton signature.

const SOURCE := "res://assets/characters/ual/anims.glb"
const FPS := 30.0

## Godot SkeletonProfileHumanoid names (ARTIST's BoneMap renames MPFB bones to these) -> UE/UAL names.
const HUMANOID := {"Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02", "UpperChest": "spine_03", "Neck": "neck_01", "Head": "Head",
	"LeftShoulder": "clavicle_l", "LeftUpperArm": "upperarm_l", "LeftLowerArm": "lowerarm_l", "LeftHand": "hand_l",
	"RightShoulder": "clavicle_r", "RightUpperArm": "upperarm_r", "RightLowerArm": "lowerarm_r", "RightHand": "hand_r",
	"LeftUpperLeg": "thigh_l", "LeftLowerLeg": "calf_l", "LeftFoot": "foot_l", "LeftToes": "ball_l",
	"RightUpperLeg": "thigh_r", "RightLowerLeg": "calf_r", "RightFoot": "foot_r", "RightToes": "ball_r",
	"LeftThumbMetacarpal": "thumb_01_l", "LeftThumbProximal": "thumb_02_l", "LeftThumbDistal": "thumb_03_l",
	"LeftIndexProximal": "index_01_l", "LeftIndexIntermediate": "index_02_l", "LeftIndexDistal": "index_03_l",
	"LeftMiddleProximal": "middle_01_l", "LeftMiddleIntermediate": "middle_02_l", "LeftMiddleDistal": "middle_03_l",
	"LeftRingProximal": "ring_01_l", "LeftRingIntermediate": "ring_02_l", "LeftRingDistal": "ring_03_l",
	"LeftLittleProximal": "pinky_01_l", "LeftLittleIntermediate": "pinky_02_l", "LeftLittleDistal": "pinky_03_l",
	"RightThumbMetacarpal": "thumb_01_r", "RightThumbProximal": "thumb_02_r", "RightThumbDistal": "thumb_03_r",
	"RightIndexProximal": "index_01_r", "RightIndexIntermediate": "index_02_r", "RightIndexDistal": "index_03_r",
	"RightMiddleProximal": "middle_01_r", "RightMiddleIntermediate": "middle_02_r", "RightMiddleDistal": "middle_03_r",
	"RightRingProximal": "ring_01_r", "RightRingIntermediate": "ring_02_r", "RightRingDistal": "ring_03_r",
	"RightLittleProximal": "pinky_01_r", "RightLittleIntermediate": "pinky_02_r", "RightLittleDistal": "pinky_03_r"}

## Dev/QA only: false reproduces the pre-v0.2c bake (pelvis ratio without ankle-clearance mapping).
static var contact_fix := true
static var _cache := {}


## Finds a bone by UE name or its humanoid-profile alias (and case-insensitive "head").
static func find_bone(skel: Skeleton3D, ue_name: String) -> int:
	var i := skel.find_bone(ue_name)
	if i >= 0:
		return i
	for k in HUMANOID:
		if HUMANOID[k].to_lower() == ue_name.to_lower():
			i = skel.find_bone(k)
			if i >= 0:
				return i
	return skel.find_bone(ue_name.capitalize())


static func _ue(name: String) -> String:
	return HUMANOID.get(name, name)
static var _src_scene: Node = null


## helper #7: MERCY-authored clips on the same UE/UAL bone names (riding seat, thrown-flat knockdown
## and get-up, Mira carried over the saddle) live in a second source baked the same way.
const EXTRA := "res://assets/characters/anims/mercy_anims.glb"
const EXTRA_CLIPS := ["Ride_Idle", "Ride_Charge", "Knockdown_Back", "Down_Back", "GetUp_Back", "Carried_Over"]


## Returns an AnimationLibrary whose tracks address `skel` relative to `root` (the AnimationPlayer root).
static func library_for(root: Node, skel: Skeleton3D, names: PackedStringArray = []) -> AnimationLibrary:
	var base := PackedStringArray()
	var extra := PackedStringArray()
	for n in names:
		if n in EXTRA_CLIPS:
			extra.append(n)
		else:
			base.append(n)
	if names.size() > 0 and base.size() == 0:
		base.append("Idle")
	var lib := _library_from(SOURCE, root, skel, base)
	if (names.size() == 0 or extra.size() > 0) and ResourceLoader.exists(EXTRA):
		lib = _library_from(EXTRA, root, skel, extra if extra.size() > 0 else PackedStringArray(EXTRA_CLIPS))
	return lib


static func _library_from(src_path: String, root: Node, skel: Skeleton3D, names: PackedStringArray = []) -> AnimationLibrary:
	var key := "%s|%d|%s" % [skel.get_bone_name(1), skel.get_bone_count(), str(root.get_path_to(skel))]
	var ua := find_bone(skel, "upperarm_l")
	if ua >= 0:
		key += "|" + str(skel.get_bone_rest(ua).basis.get_rotation_quaternion())
	var lib: AnimationLibrary = _cache.get(key, null)
	if lib == null:
		lib = AnimationLibrary.new()
	var wanted := names if names.size() > 0 else PackedStringArray()
	if wanted.size() > 0:
		var all_have := true
		for an in wanted:
			if not lib.has_animation(an):
				all_have = false
		if all_have:
			return lib
	if _src_scene == null:
		_src_scene = (load(src_path) as PackedScene).instantiate()
	var src_skel: Skeleton3D = _src_scene.find_children("*", "Skeleton3D", true, false)[0]
	var src_ap: AnimationPlayer = _src_scene.find_child("AnimationPlayer", true, false)
	var src_model := _chain(_src_scene, src_skel)
	var dst_model := _chain(root, skel)
	var src_rest_g := _rest_globals(src_skel, src_model)
	var dst_rest_g := _rest_globals(skel, dst_model)
	# bone map by name
	var pairs := {} # dst idx -> src idx
	for i in skel.get_bone_count():
		var j := src_skel.find_bone(_ue(skel.get_bone_name(i)))
		if j >= 0:
			pairs[i] = j
	var sp := src_skel.find_bone("pelvis")
	var dp := find_bone(skel, "pelvis")
	var ratio := 1.0
	if sp >= 0 and dp >= 0:
		ratio = dst_rest_g[dp].origin.y / maxf(src_rest_g[sp].origin.y, 0.01)
	var skel_path := str(root.get_path_to(skel))
	var list := names if names.size() > 0 else src_ap.get_animation_list()
	for an in list:
		if not src_ap.has_animation(an) or lib.has_animation(an):
			continue
		var sa: Animation = src_ap.get_animation(an)
		var tracks := {} # src bone idx -> [pos_track, rot_track]
		for t in sa.get_track_count():
			var path := str(sa.track_get_path(t))
			var bn := path.get_slice(":", 1)
			var bi := src_skel.find_bone(bn)
			if bi < 0:
				continue
			if not tracks.has(bi):
				tracks[bi] = [-1, -1]
			if sa.track_get_type(t) == Animation.TYPE_POSITION_3D:
				tracks[bi][0] = t
			elif sa.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				tracks[bi][1] = t
		var da := Animation.new()
		da.length = sa.length
		da.loop_mode = sa.loop_mode
		var rot_t := {}
		for i in pairs:
			if i == 0 and skel.get_bone_parent(0) == -1 and skel.get_bone_name(0) == "Root":
				continue
			var ti := da.add_track(Animation.TYPE_ROTATION_3D)
			da.track_set_path(ti, "%s:%s" % [skel_path, skel.get_bone_name(i)])
			rot_t[i] = ti
		var pos_t := -1
		if dp >= 0:
			pos_t = da.add_track(Animation.TYPE_POSITION_3D)
			da.track_set_path(pos_t, "%s:%s" % [skel_path, skel.get_bone_name(dp)])
		# v0.2c ground contact: map the source's lowest-ankle clearance onto the target, so a planted
		# source foot stays planted on the floor whatever the leg-length/pelvis ratio (this pelvis
		# ratio alone sank MPFB feet ~11 cm into the ground in Idle).
		var s_ank: Array[int] = [src_skel.find_bone("foot_l"), src_skel.find_bone("foot_r")]
		var d_ank: Array[int] = [find_bone(skel, "foot_l"), find_bone(skel, "foot_r")]
		var contact: bool = contact_fix and s_ank[0] >= 0 and s_ank[1] >= 0 and d_ank[0] >= 0 and d_ank[1] >= 0 and dp >= 0 and sp >= 0
		var frames := maxi(2, int(ceil(sa.length * FPS)) + 1)
		for f in frames:
			var time := minf(f / FPS, sa.length)
			# source globals at time
			var sg: Array[Transform3D] = []
			sg.resize(src_skel.get_bone_count())
			for b in src_skel.get_bone_count():
				var rest := src_skel.get_bone_rest(b)
				var pos := rest.origin
				var rot := rest.basis.get_rotation_quaternion()
				var sc := rest.basis.get_scale()
				if tracks.has(b):
					if tracks[b][0] >= 0:
						pos = sa.position_track_interpolate(tracks[b][0], time)
					if tracks[b][1] >= 0:
						rot = sa.rotation_track_interpolate(tracks[b][1], time)
				var local := Transform3D(Basis(rot).scaled(sc), pos)
				var par := src_skel.get_bone_parent(b)
				sg[b] = (sg[par] if par >= 0 else src_model) * local
			# target globals
			var dg: Array[Transform3D] = []
			dg.resize(skel.get_bone_count())
			var pelvis_pg := Transform3D.IDENTITY
			var pelvis_want := Vector3.ZERO
			for b in skel.get_bone_count():
				var par := skel.get_bone_parent(b)
				var pg: Transform3D = dg[par] if par >= 0 else dst_model
				var rest_g: Transform3D = dst_rest_g[b]
				var g := rest_g
				if pairs.has(b):
					var s: int = pairs[b]
					var d := sg[s].basis.orthonormalized() * src_rest_g[s].basis.orthonormalized().inverse()
					g = Transform3D(d * rest_g.basis.orthonormalized(), rest_g.origin)
				# position follows parent except pelvis
				var local_rest := skel.get_bone_rest(b)
				var local_basis := (pg.basis.orthonormalized().inverse() * g.basis).orthonormalized()
				var local_pos := local_rest.origin
				if b == dp and sp >= 0:
					var delta := (sg[sp].origin - src_rest_g[sp].origin) * ratio
					delta.x = 0.0
					delta.z = 0.0
					var want := dst_rest_g[dp].origin + delta
					local_pos = pg.affine_inverse() * want
					pelvis_pg = pg
					pelvis_want = want
				dg[b] = pg * Transform3D(local_basis, local_pos)
				if rot_t.has(b):
					da.rotation_track_insert_key(rot_t[b], time, local_basis.get_rotation_quaternion())
			if pos_t >= 0 and sp >= 0:
				if contact:
					var s_rest := minf(src_rest_g[s_ank[0]].origin.y, src_rest_g[s_ank[1]].origin.y)
					var d_rest := minf(dst_rest_g[d_ank[0]].origin.y, dst_rest_g[d_ank[1]].origin.y)
					var s_low := minf(sg[s_ank[0]].origin.y, sg[s_ank[1]].origin.y)
					var d_low := minf(dg[d_ank[0]].origin.y, dg[d_ank[1]].origin.y)
					pelvis_want.y += d_rest + (s_low - s_rest) * ratio - d_low
				da.position_track_insert_key(pos_t, time, pelvis_pg.affine_inverse() * pelvis_want)
		if an in ["Ride_Idle", "Carried_Over"]:
			da.loop_mode = Animation.LOOP_LINEAR   # helper #7: authored loops (glTF carries no loop flag)
		lib.add_animation(an, da)
	_cache[key] = lib
	# The off-tree source instance is only needed while baking. It is not SceneTree-owned;
	# retaining it in a static field leaked its nodes, mesh and ~30 resources on normal exit.
	_src_scene.free()
	_src_scene = null
	return lib


static func _chain(root: Node, n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur := n
	var stack: Array = []
	while cur and cur != root:
		if cur is Node3D:
			stack.push_front(cur.transform)
		cur = cur.get_parent()
	for x in stack:
		t = t * x
	return t


static func _rest_globals(skel: Skeleton3D, model: Transform3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	out.resize(skel.get_bone_count())
	for b in skel.get_bone_count():
		var par := skel.get_bone_parent(b)
		out[b] = (out[par] if par >= 0 else model) * skel.get_bone_rest(b)
	return out