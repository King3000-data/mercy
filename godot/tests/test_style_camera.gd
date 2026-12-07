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
		check(frame.eye.y >= 1.0 and frame.eye.y <= 1.6, "eye 1.0-1.6 m above lane")
		check(absf(rad_to_deg(atan2(sight.y, Vector2(sight.x, sight.z).length()))) <= 1.0, "near-zero tilt")
		check(frame.has("shift") and float(frame.get("shift", 0.0)) > 0.0, "vista raised by lens shift, not tilt")
		var fraction: float = 1.72 / (2.0 * sight.length() * tan(deg_to_rad(frame.fov * 0.5)))
		check(fraction >= 0.245 and fraction <= 0.28, "Round 3: Elias projected 24.5-28%% of height (~22-25%% on screen) (got %.3f)" % fraction)
		if not frame.has("shift"):
			continue
		var edge := _bottom_fraction(frame, rail.pos(u, 1.6, 0.0))
		check(edge >= 0.12 and edge <= 0.18, "lane near edge in bottom 12-18%% (got %.3f)" % edge)
		var horizon := 0.5 - float(frame.shift) / tan(deg_to_rad(frame.fov * 0.5)) * 0.5
		check(horizon >= 0.30 and horizon <= 0.45, "horizon raised into lower-middle (got %.3f)" % horizon)

## Round 2: BC-style low lens. Zero tilt, eye 1.0-1.6 m above the lane, vista raised by an
## off-axis lens shift (verticals stay vertical), lane near edge in the bottom 12-18 % of the frame.
func _bottom_fraction(frame: Dictionary, p: Vector3) -> float:
	var sight: Vector3 = frame.focus - frame.eye
	var flat := Vector3(sight.x, 0, sight.z)
	var d: float = (p - frame.eye).dot(flat.normalized())
	var tan_y: float = (p.y - frame.eye.y) / d
	var ndc: float = (tan_y - float(frame.shift)) / tan(deg_to_rad(frame.fov * 0.5))
	return 0.5 + ndc * 0.5
