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
	var r := rail()
	var desired := r.pos(nu, lat_target, global_position.y)
	var horizontal := desired - global_position
	horizontal.y = 0.0
	var max_speed := maxf(absf(vu), 3.5 if absf(lat_target - lat) > 0.15 else 0.0)
	velocity = horizontal.limit_length(max_speed * delta) / maxf(delta, 0.0001)
	velocity.y = vy
	var impact := -vy
	if on_ground and horizontal.length() > 0.001 and test_move(global_transform, Vector3(velocity.x, 0, velocity.z) * delta):
		_step_up(Vector3(velocity.x, 0, velocity.z) * delta)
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
	_face_visual()

func _step_up(motion: Vector3) -> void:
	var rise := Vector3.UP * 0.35
	if test_move(global_transform, rise):
		return
	var elevated := global_transform.translated(rise)
	var forward := motion.normalized() * maxf(motion.length(), 0.22)
	if test_move(elevated, forward):
		return
	var land := KinematicCollision3D.new()
	if not test_move(elevated.translated(forward), Vector3.DOWN * 0.4, land):
		return
	if land.get_normal().dot(Vector3.UP) < cos(floor_max_angle):
		return
	move_and_collide(rise)
	move_and_collide(forward)
	move_and_collide(Vector3.DOWN * 0.4)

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
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z), 0.35)
		# Round 3 posture: pitch into the run so the silhouette reads as motion, not a mannequin
		visual.rotation.x = lerpf(visual.rotation.x, float(visual.get_meta("hunch", 0.0)) + (clampf(absf(vu) / 5.0, 0.0, 1.2) * 0.13 if on_ground else 0.0), 0.2)

func world_dir() -> Vector3:
	return rail().tangent(u) * facing

func center() -> Vector3:
	return global_position + Vector3.UP * body_height * 0.55

