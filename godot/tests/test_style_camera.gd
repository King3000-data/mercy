extends TestCase

func test_side_on_curves_keep_low_eye_and_actor_scale() -> void:
	var path := "res://scripts/camera/side_on_frame.gd"
	check(ResourceLoader.exists(path), "Side-on camera frame solver exists")
	if not ResourceLoader.exists(path):
		return
	var solver = load(path)
	var rail := Rail.new(PackedVector3Array([Vector3.ZERO, Vector3(20, 0, 0), Vector3(30, 0, -10), Vector3(30, 0, -30)]))
	for u in [2.0, 19.0, 28.0, 45.0]:
		var frame: Dictionary = solver.solve(rail, u, 0.0, 0.0)
		var sight: Vector3 = frame.eye - frame.focus
		near(sight.normalized().dot(rail.tangent(u)), 0.0, 0.001, "perpendicular to curve tangent")
		check(frame.eye.y >= 1.5 and frame.eye.y <= 3.0, "eye 1.5–3m above lane")
		check(rad_to_deg(atan2(sight.y, Vector2(sight.x, sight.z).length())) <= 8.0, "ground stays a thin strip")
		var fraction: float = 1.72 / (2.0 * sight.length() * tan(deg_to_rad(frame.fov * 0.5)))
		check(fraction >= 0.20 and fraction <= 0.26, "Elias occupies 20–26% of height")
