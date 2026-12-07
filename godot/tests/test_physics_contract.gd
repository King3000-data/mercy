extends TestCase

func test_actor_is_collision_body() -> void:
	var a: Node = Actor.new()
	check(a is CharacterBody3D, "Actors must use real CharacterBody3D collision")
	a.free()

func test_real_scale_gravity() -> void:
	near(Actor.GRAVITY, 9.81, 0.01, "Gravity in metres per second squared")
