extends TestCase
## Uses the production Actor controller in a real Jolt world (no terrain/model fixture).
class TestWorld extends Node3D:
	var rail := Rail.new(PackedVector3Array([Vector3.ZERO, Vector3(20, 0, 0)]))
	var u_min := 0.0
	var u_max := 20.0
	func ground_at(_u: float, _lat: float, _y: float) -> float:
		return 0.0
	func clamp_blockers(_u: float, next: float, _lat: float) -> float:
		return next

func _box(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	body.position = at

func test_swept_capsule_steps_and_cannot_cross_wall() -> void:
	var world := TestWorld.new()
	add_child(world)
	_box(world, Vector3(8, -0.5, 0), Vector3(24, 1, 8))
	_box(world, Vector3(2, 0.11, 0), Vector3(1, 0.22, 4))
	_box(world, Vector3(5, 2, 0), Vector3(0.3, 4, 4))
	var actor := Actor.new()
	actor.level = world
	world.add_child(actor)
	await physics_frames(2)
	var highest := 0.0
	var lowest := 10.0
	for i in 180:
		actor.vu = 9.5 # fast roll movement
		actor.physics_step(1.0 / 60.0)
		highest = maxf(highest, actor.position.y)
		lowest = minf(lowest, actor.position.y)
		await physics_frames(1)
	check(highest >= 0.2, "Walkable threshold is climbed by swept motion")
	check(actor.position.x > 4.3 and actor.position.x < 4.6, "Capsule stops before wall")
	check(lowest >= -0.02, "Never beneath ground")
	world.free()
