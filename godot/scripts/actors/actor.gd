class_name Actor
extends CharacterBody3D
## Swept capsule physics. Rails provide intent; no runtime teleports through geometry.
const GRAVITY := 9.81
var level: Node
var u := 0.0
var lat := 0.0
var lat_target := 0.0
var y := 0.0
var vy := 0.0
var vu := 0.0
var facing := 1.0
var on_ground := false
var hp := 1.0
var max_hp := 1.0
var dead := false
var visual: CharacterModel
var body_height := 1.72
var radius := 0.32
var mass := 65.0
var capsule: CollisionShape3D
var placed := false
var step_credit := 0.0   # metres already covered by a step-up, repaid from later frames

func _ready() -> void:
	collision_layer = 2 if self is Player else 4
	collision_mask = 1 | 64   # world + capsule-only movement proxies (smooth stair ramps)
	safe_margin = 0.008
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(48.0)
	floor_stop_on_slope = true
	capsule = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = body_height
	shape.radius = radius
	capsule.shape = shape
	capsule.position.y = body_height * 0.5
	add_child(capsule)

func rail() -> Rail:
	return level.rail

func ground_y() -> float:
	return level.ground_at(u, lat, y)

func physics_step(delta: float) -> void:
	if not placed:
		_place()
	var was := on_ground
	if not on_ground or vy > 0.0:
		vy -= GRAVITY * delta
	else:
		vy = 0.0
	var nu: float = level.clamp_blockers(u, clampf(u + vu * delta, level.u_min, level.u_max), lat)
	# v0.5 boss QA: fighters are solid along the rail (no walking / lunging through each other)
	if level.has_method("clamp_bodies"):
		nu = level.clamp_bodies(self, u, nu)
	var r := rail()
	var desired := r.pos(nu, lat_target, global_position.y)
	var horizontal := desired - global_position
	horizontal.y = 0.0
	var max_speed := maxf(absf(vu), 3.5 if absf(lat_target - lat) > 0.15 else 0.0)
	# v0.4b: a step-up moves the capsule forward by >= 0.22 m in one go; that overshoot is paid back
	# from the following frames so ground speed is the same both ways (it used to be added on top of
	# the normal move: ~17 % faster walking toward rising steps/cobbles than away from them).
	var lim := max_speed * delta
	var pay := minf(step_credit, lim)
	step_credit -= pay
	lim -= pay
	velocity = horizontal.limit_length(lim) / maxf(delta, 0.0001)
	velocity.y = vy
	var impact := -vy
	var hmove := Vector3(velocity.x, 0, velocity.z) * delta
	if on_ground and hmove.length() > 0.001 and test_move(global_transform, hmove):
		var moved := _step_up(hmove)
		if moved > 0.0:
			step_credit += maxf(0.0, moved - hmove.length())
			velocity.x = 0.0
			velocity.z = 0.0
	move_and_slide()
	on_ground = is_on_floor()
	vy = velocity.y
	if is_on_ceiling() and vy > 0.0:
		vy = 0.0
	if on_ground and not was:
		_landed(impact)
	u = r.closest_u(global_position, u)
	lat = (global_position - r.pos(u)).dot(r.side(u))
	y = global_position.y
	if visual and visual.foot:
		visual.foot.grounded = on_ground and not dead and visual.current not in ["Roll", "Death01", "Fixing_Kneeling", "Sitting_Idle"]
		visual.foot.full_rate = self is Player   # NPC/enemy verify pass runs every other frame (v0.5 perf)
	_face_visual()

## Returns the horizontal distance moved (0 = no step taken).
func _step_up(motion: Vector3) -> float:
	var rise := Vector3.UP * 0.35
	if test_move(global_transform, rise):
		return 0.0
	var elevated := global_transform.translated(rise)
	var forward := motion.normalized() * maxf(motion.length(), 0.22)
	if test_move(elevated, forward):
		return 0.0
	var land := KinematicCollision3D.new()
	if not test_move(elevated.translated(forward), Vector3.DOWN * 0.4, land):
		return 0.0
	if land.get_normal().dot(Vector3.UP) < cos(floor_max_angle):
		return 0.0
	var p0 := global_position
	move_and_collide(rise)
	move_and_collide(forward)
	move_and_collide(Vector3.DOWN * 0.4)
	return Vector2(global_position.x - p0.x, global_position.z - p0.z).length()

func _landed(_fall_speed: float) -> void:
	pass

## Spawn / respawn only. Runtime movement uses physics_step.
func _place() -> void:
	global_position = rail().pos(u, lat, y + 0.06)
	placed = true
	reset_physics_interpolation()
	_face_visual()

func _face_visual() -> void:
	if visual:
		var dir := rail().tangent(u) * facing
		var want := atan2(dir.x, dir.z)
		if self is Player or not placed:
			# v0.6 (Jared: no walking with his back to the camera): Elias always turns THROUGH the
			# camera-facing side (a 3/4-front swing), never through his back
			var cam_a := want
			if rail().has_method("side"):
				var sd: Vector3 = rail().side(u)
				cam_a = atan2(sd.x, sd.z)
			var rc := wrapf(visual.rotation.y - cam_a, -PI, PI)
			var rw := wrapf(want - cam_a, -PI, PI)
			if self is Player:
				# v0.6b: at rest / in cutscene poses a true three-quarter-front stance (45 deg off the
				# camera; at 65 deg the cape read as his back); once he runs he faces straight along the
				# run direction (test_run_symmetry: heading near 1.0)
				rw *= lerpf(0.5, 1.0, clampf((absf(vu) - 0.3) / 1.2, 0.0, 1.0))
				want = cam_a + rw
			if self is Player and placed and absf(rc) <= PI * 0.5 + 0.25 and absf(rw) <= PI * 0.5 + 0.25:
				visual.rotation.y = cam_a + lerpf(rc, rw, 0.35)
			else:
				visual.rotation.y = lerp_angle(visual.rotation.y, want, 0.35)
		else:
			# v0.5 boss QA: enemies turn at a readable max rate (no one-frame 180-degree snaps
			# when Elias rolls through); Corrado, heavy in mail, turns slowest.
			var rate := 7.0 if get("kind") == "corrado" else 10.0
			var d := wrapf(want - visual.rotation.y, -PI, PI)
			visual.rotation.y += clampf(d, -rate * get_physics_process_delta_time(), rate * get_physics_process_delta_time())
		# Round 3 posture: pitch into the run so the silhouette reads as motion, not a mannequin
		visual.rotation.x = lerpf(visual.rotation.x, float(visual.get_meta("hunch", 0.0)) + (clampf(absf(vu) / 5.0, 0.0, 1.2) * 0.13 if on_ground else 0.0), 0.2)

func world_dir() -> Vector3:
	return rail().tangent(u) * facing

func center() -> Vector3:
	return global_position + Vector3.UP * body_height * 0.55

