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

func setup(skel: Skeleton3D, prof := "human") -> void:
	profile = prof
	rng.seed = hash(prof) + skel.get_bone_count()
	for k in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"]:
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

func _process_modification() -> void:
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
