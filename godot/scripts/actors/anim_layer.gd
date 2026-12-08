class_name AnimLayer
extends SkeletonModifier3D
## Round 3 procedural animation layer (BC-snappy timing on top of the UAL clips).
## Runs after the AnimationPlayer every frame and adds, in bone-local space:
##  - breathing: chest/clavicle heave + head counter-motion (idle 0.25 Hz, faster after exertion),
##  - weight: on the run, pelvis drop/roll and spine counter-twist per step, head stabilised,
##  - attack arc: anticipation (coil back, 70-110 ms) -> snap strike (overshoot) -> follow-through
##    settle, driven by attack(heavy) so every swing has wind-up and a held finish,
##  - hit reaction: damped springs kick the spine/neck back from the blow direction,
##  - secondary motion: head and arms lag the body's acceleration through critically-damped
##    springs (hair/hood and sleeves follow because they're skinned to those bones),
##  - menace (demon): slow heaving breath, shoulders rising, sudden head twitches.
## Owner code just calls: kick(dir, amount), attack(heavy), set_motion(speed, run_speed).

var profile := "human"      # human | demon
var speed := 0.0
var run_speed := 5.0
var exertion := 0.0
var t := 0.0
var bones := {}
# springs: value, velocity (per channel)
var hit := Vector2.ZERO
var hit_v := Vector2.ZERO
var lag := Vector2.ZERO
var lag_v := Vector2.ZERO
var atk_t := -1.0
var atk_heavy := false
var twitch_t := 0.0
var twitch := Vector2.ZERO
var last_pos := Vector3.ZERO
var vel := Vector3.ZERO
var rng := RandomNumberGenerator.new()
## v0.5 buckler guard: 0..1 target set by the owner; the arm raises the buckler to the front
var guard_target := 0.0
var guard_w := 0.0
var guard_fwd := Vector3.FORWARD          # world facing direction (owner sets)
var guard_face_local := Vector3.UP        # buckler face normal in hand-bone space (owner sets)
var guard_reach := 0.40                   # fist distance in front of the chest (m)
var guard_drop := 0.02                    # fist height below the chest bone (m)
var pray_target := 0.0                    # v0.5: 1 = hands joined before the chest, head bowed
var pray_w := 0.0
var limp_arm := 0.0                     # 1295 gate: Corrado's crushed sword arm hangs (0..1)


func _bone_rot_local(skel: Skeleton3D, i: int, global_basis: Basis) -> Quaternion:
	var par := skel.get_bone_parent(i)
	var pb := skel.get_bone_global_pose(par).basis if par >= 0 else Basis()
	return (pb.orthonormalized().inverse() * global_basis.orthonormalized()).get_rotation_quaternion()


func _guard_ik(skel: Skeleton3D, w: float) -> void:
	for k in ["upperarm_l", "lowerarm_l", "hand_l", "spine_03"]:
		if not bones.has(k):
			return
	var ua: int = bones.upperarm_l
	var la: int = bones.lowerarm_l
	var hd: int = bones.hand_l
	var inv := skel.global_transform.basis.inverse()
	var fwd := (inv * guard_fwd).normalized()
	var up := (inv * Vector3.UP).normalized()
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var gua := skel.get_bone_global_pose(ua)
	var gla := skel.get_bone_global_pose(la)
	var ghd := skel.get_bone_global_pose(hd)
	var chest := skel.get_bone_global_pose(bones.spine_03).origin
	var sc := skel.global_transform.basis.get_scale().x
	var A := gua.origin
	var B := gla.origin
	var C := ghd.origin
	var l1 := (B - A).length()
	var l2 := (C - B).length()
	var T := chest + fwd * guard_reach / sc - up * guard_drop / sc
	var d := clampf((T - A).length(), 0.05, (l1 + l2) * 0.985)
	var dir := (T - A).normalized()
	T = A + dir * d
	var out := A - chest
	out = (out - up * out.dot(up) - fwd * out.dot(fwd)).normalized()
	var pole := -up + out * 0.6 - fwd * 0.2
	var pv := (pole - dir * pole.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var E := A + dir * l1 * ca + pv * l1 * sqrt(1.0 - ca * ca)
	var q1 := Quaternion((B - A).normalized(), (E - A).normalized())
	var nua := Basis(q1) * gua.basis.orthonormalized()
	var q2 := Quaternion((Basis(q1) * (C - B)).normalized(), (T - E).normalized())
	var nla := Basis(q2) * Basis(q1) * gla.basis.orthonormalized()
	var nhd0 := Basis(q2) * Basis(q1) * ghd.basis.orthonormalized()
	var face := (nhd0 * guard_face_local).normalized()
	var nhd := Basis(Quaternion(face, fwd)) * nhd0
	# local rotations (parents' NEW globals for the chain)
	var lua := _bone_rot_local(skel, ua, nua)
	var lla := (nua.inverse() * nla).get_rotation_quaternion()
	var lhd := (nla.inverse() * nhd).get_rotation_quaternion()
	skel.set_bone_pose_rotation(ua, skel.get_bone_pose_rotation(ua).slerp(lua, w))
	skel.set_bone_pose_rotation(la, skel.get_bone_pose_rotation(la).slerp(lla, w))
	skel.set_bone_pose_rotation(hd, skel.get_bone_pose_rotation(hd).slerp(lhd, w))

## Generic two-bone arm IK to a target point T (skeleton space). Keeps the hand's pose relative
## to the forearm, then optionally turns the palm normal `palm_local` toward `palm_to`.
func _arm_to(skel: Skeleton3D, ua: int, la: int, hd: int, T: Vector3, pole: Vector3, w: float, palm_local := Vector3.ZERO, palm_to := Vector3.ZERO) -> void:
	var gua := skel.get_bone_global_pose(ua)
	var gla := skel.get_bone_global_pose(la)
	var ghd := skel.get_bone_global_pose(hd)
	var A := gua.origin
	var B := gla.origin
	var C := ghd.origin
	var l1 := (B - A).length()
	var l2 := (C - B).length()
	if l1 < 1e-4 or l2 < 1e-4:
		return
	var d := clampf((T - A).length(), 0.05, (l1 + l2) * 0.985)
	var dir := (T - A).normalized()
	T = A + dir * d
	var pv := (pole - dir * pole.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var E := A + dir * l1 * ca + pv * l1 * sqrt(1.0 - ca * ca)
	var q1 := Quaternion((B - A).normalized(), (E - A).normalized())
	var nua := Basis(q1) * gua.basis.orthonormalized()
	var q2 := Quaternion((Basis(q1) * (C - B)).normalized(), (T - E).normalized())
	var nla := Basis(q2) * Basis(q1) * gla.basis.orthonormalized()
	var nhd := Basis(q2) * Basis(q1) * ghd.basis.orthonormalized()
	if palm_local != Vector3.ZERO:
		var face := (nhd * palm_local).normalized()
		nhd = Basis(Quaternion(face, palm_to.normalized())) * nhd
	skel.set_bone_pose_rotation(ua, skel.get_bone_pose_rotation(ua).slerp(_bone_rot_local(skel, ua, nua), w))
	skel.set_bone_pose_rotation(la, skel.get_bone_pose_rotation(la).slerp((nua.inverse() * nla).get_rotation_quaternion(), w))
	skel.set_bone_pose_rotation(hd, skel.get_bone_pose_rotation(hd).slerp((nla.inverse() * nhd).get_rotation_quaternion(), w))


## v0.5 prayer: kneeling clip underneath; both hands meet palm-to-palm a hand's breadth in front
## of the chest, fingers up, elbows low, head bowed. Generic per skeleton (standard bone names).
func _pray_ik(skel: Skeleton3D, w: float) -> void:
	for k in ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r", "spine_03"]:
		if not bones.has(k):
			return
	var inv := skel.global_transform.basis.inverse()
	var sc := skel.global_transform.basis.get_scale().x
	var fwd := (inv * guard_fwd).normalized()
	var up := (inv * Vector3.UP).normalized()
	fwd = (fwd - up * fwd.dot(up)).normalized()
	# kneel upright: the kneeling clip is hunched over a task; straighten the spine chain toward
	# vertical (a slight forward devotional lean) before placing the hands
	var lean := (up * 0.97 + fwd * 0.12).normalized()
	for sb in ["spine_01", "spine_02", "spine_03"]:
		if not bones.has(sb):
			continue
		var si: int = bones[sb]
		var gs := skel.get_bone_global_pose(si)
		var yax := gs.basis.y.normalized()
		var nb := Basis(Quaternion(yax, lean)).slerp(Basis.IDENTITY, 0.35) * gs.basis.orthonormalized()
		skel.set_bone_pose_rotation(si, skel.get_bone_pose_rotation(si).slerp(_bone_rot_local(skel, si, nb), w))
	var chest := skel.get_bone_global_pose(bones.spine_03).origin
	var right := up.cross(fwd).normalized()
	var T := chest + fwd * 0.24 / sc - up * 0.04 / sc
	for side in [["upperarm_l", "lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r", "hand_r"]]:
		var A := skel.get_bone_global_pose(bones[side[0]]).origin
		var out := A - chest
		out = (out - up * out.dot(up) - fwd * out.dot(fwd)).normalized()
		var pole := -up + out * 0.5 - fwd * 0.3
		var gap := out * 0.025 / sc   # palms just touching
		_arm_to(skel, bones[side[0]], bones[side[1]], bones[side[2]], T + gap, pole, w)
	# head bowed / neck forward: rotate about the body's side axis in skeleton space
	for hb in [["neck_01", 0.18], ["head", 0.32]]:
		if not bones.has(hb[0]):
			continue
		var i: int = bones[hb[0]]
		var g := skel.get_bone_global_pose(i)
		var axis := fwd.cross(-up).normalized()
		var nb := Basis(axis, float(hb[1]) * w) * g.basis.orthonormalized()
		skel.set_bone_pose_rotation(i, _bone_rot_local(skel, i, nb))


## Crushed right arm: hangs slack at the side, a little behind the hip, shoulder dropped.
func _limp_ik(skel: Skeleton3D, w: float) -> void:
	for k in ["upperarm_r", "lowerarm_r", "hand_r", "spine_03"]:
		if not bones.has(k):
			return
	var inv := skel.global_transform.basis.inverse()
	var sc := skel.global_transform.basis.get_scale().x
	var fwd := (inv * guard_fwd).normalized()
	var up := (inv * Vector3.UP).normalized()
	var A := skel.get_bone_global_pose(bones.upperarm_r).origin
	var sway := sin(t * 2.3) * 0.03
	var T := A - up * 0.56 / sc - fwd * (0.05 + sway) / sc
	_arm_to(skel, bones.upperarm_r, bones.lowerarm_r, bones.hand_r, T, fwd * 0.5 - up, w)


func setup(skel: Skeleton3D, prof := "human") -> void:
	profile = prof
	rng.seed = hash(prof) + skel.get_bone_count()
	for k in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "hand_l", "lowerarm_r", "hand_r"]:
		var i := Retarget.find_bone(skel, k)
		if i >= 0:
			bones[k] = i

func set_motion(s: float, rs: float) -> void:
	speed = s
	run_speed = maxf(rs, 0.1)

func kick(dir: Vector2, amount := 1.0) -> void:
	hit_v += dir * 9.0 * amount
	exertion = minf(exertion + 0.3, 1.0)

func attack(heavy: bool) -> void:
	atk_t = 0.0
	atk_heavy = heavy
	exertion = minf(exertion + 0.25, 1.0)

func _spring(x: Vector2, v: Vector2, target: Vector2, k: float, damp: float, dt: float) -> Array:
	var a := (target - x) * k - v * damp
	v += a * dt
	x += v * dt
	return [x, v]

func _rot(skel: Skeleton3D, key: String, euler: Vector3, w := 1.0) -> void:
	if not bones.has(key) or euler.is_zero_approx():
		return
	var i: int = bones[key]
	var q := skel.get_bone_pose_rotation(i)
	skel.set_bone_pose_rotation(i, q * Quaternion.from_euler(euler * w * influence))

## Dev perf counters (read by slice_autotest PHASETICK): total usec spent in _process_modification.
static var perf_us := 0
static var perf_calls := 0


func _process_modification() -> void:
	var _t0 := Time.get_ticks_usec()
	_process_mod_inner()
	perf_us += Time.get_ticks_usec() - _t0
	perf_calls += 1


func _process_mod_inner() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	var dt := clampf(get_process_delta_time(), 0.0, 0.05)
	t += dt
	exertion = maxf(exertion - dt * 0.08, 0.0)
	# body velocity (world) -> secondary lag springs
	var p := skel.global_position
	var nv := (p - last_pos) / maxf(dt, 1e-4)
	var acc := (nv - vel) / maxf(dt, 1e-4)
	vel = nv
	last_pos = p
	if acc.length() > 200.0:   # teleports / warps
		acc = Vector3.ZERO
	var r := _spring(lag, lag_v, Vector2(clampf(acc.x * 0.004, -0.25, 0.25), clampf(-acc.y * 0.003, -0.2, 0.2)), 160.0, 18.0, dt)
	lag = r[0]; lag_v = r[1]
	r = _spring(hit, hit_v, Vector2.ZERO, 220.0, 16.0, dt)
	hit = r[0]; hit_v = r[1]
	var run := clampf(absf(speed) / run_speed, 0.0, 1.3)
	# breathing (idle-weighted)
	var br_rate := 0.27 + exertion * 0.35
	var br := sin(t * TAU * br_rate)
	var idle_w := 1.0 - clampf(run * 2.0, 0.0, 1.0)
	if profile == "demon":
		# menace: deep heaving, shoulders rise, head twitches every few seconds
		br = sin(t * TAU * 0.18) * 1.8
		twitch_t -= dt
		if twitch_t <= 0.0:
			twitch_t = rng.randf_range(1.6, 3.8)
			twitch = Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.25))
		twitch = twitch.lerp(Vector2.ZERO, clampf(dt * 2.5, 0.0, 1.0))
		_rot(skel, "head", Vector3(twitch.y, twitch.x, twitch.x * 0.6))
		_rot(skel, "neck_01", Vector3(0.12 + br * 0.03, 0, 0))
	_rot(skel, "spine_02", Vector3(-br * 0.022, 0, 0), idle_w + 0.3)
	_rot(skel, "spine_03", Vector3(-br * 0.03, 0, 0), idle_w + 0.3)
	_rot(skel, "clavicle_l", Vector3(0, 0, br * 0.03), idle_w)
	_rot(skel, "clavicle_r", Vector3(0, 0, -br * 0.03), idle_w)
	_rot(skel, "head", Vector3(br * 0.02, 0, 0), idle_w)
	# weight on the run: step phase from distance travelled
	if run > 0.05:
		var ph := t * TAU * (1.3 + run * 0.9)
		_rot(skel, "pelvis", Vector3(0, sin(ph) * 0.06, sin(ph) * 0.05) * run)
		_rot(skel, "spine_02", Vector3(0.04 * run, -sin(ph) * 0.09 * run, 0))
		_rot(skel, "head", Vector3(-0.05 * run, sin(ph) * 0.05 * run, 0))
	# secondary lag: head/arms trail the body's acceleration
	_rot(skel, "neck_01", Vector3(lag.y * 0.6, 0, -lag.x * 0.5))
	_rot(skel, "head", Vector3(lag.y * 0.5, 0, -lag.x * 0.6))
	_rot(skel, "upperarm_l", Vector3(0, 0, lag.x * 0.8 + lag.y * 0.4))
	_rot(skel, "upperarm_r", Vector3(0, 0, lag.x * 0.8 - lag.y * 0.4))
	# hit reaction spring
	_rot(skel, "spine_01", Vector3(-hit.y * 0.25, 0, hit.x * 0.2))
	_rot(skel, "spine_03", Vector3(-hit.y * 0.35, hit.x * 0.2, hit.x * 0.25))
	_rot(skel, "head", Vector3(-hit.y * 0.4, 0, hit.x * 0.3))
	# attack arc: anticipation -> strike overshoot -> follow-through settle
	# v0.5 buckler guard: fast raise (~70 ms), slower lower. Two-bone IK puts the left fist in front
	# of the chest and turns the hand so the buckler face looks along the facing direction; works
	# for any skeleton with upperarm_l/lowerarm_l/hand_l and identically facing left or right.
	guard_w = move_toward(guard_w, guard_target, dt * (14.0 if guard_target > guard_w else 6.0))
	if guard_w > 0.001:
		_guard_ik(skel, smoothstep(0.0, 1.0, guard_w))
	pray_w = move_toward(pray_w, pray_target, dt * 2.2)   # slow, reverent join (~0.45 s)
	if pray_w > 0.001:
		_pray_ik(skel, smoothstep(0.0, 1.0, pray_w))
	if limp_arm > 0.001:
		_limp_ik(skel, limp_arm)
	if atk_t >= 0.0:
		atk_t += dt
		var ant := 0.11 if atk_heavy else 0.07
		var k := 0.0
		if atk_t < ant:
			k = -smoothstep(0.0, ant, atk_t)                                   # coil back
		elif atk_t < ant + 0.09:
			k = -1.0 + 2.25 * smoothstep(ant, ant + 0.09, atk_t)               # snap past neutral
		elif atk_t < ant + 0.45:
			k = 1.25 * (1.0 - smoothstep(ant + 0.09, ant + 0.45, atk_t))       # held, then settle
		else:
			atk_t = -1.0
		var s := 1.4 if atk_heavy else 1.0
		_rot(skel, "spine_01", Vector3(0.05 * k, 0.16 * k, 0) * s)
		_rot(skel, "spine_02", Vector3(0.06 * k, 0.20 * k, 0) * s)
		_rot(skel, "spine_03", Vector3(0.04 * k, 0.16 * k, 0) * s)
		_rot(skel, "pelvis", Vector3(0, -0.08 * k, 0) * s)
