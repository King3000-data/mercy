extends RefCounted
## Belmont-style low lens. Metres. The rail tangent sets azimuth only; the camera never tilts.
## The eye sits EYE_H above the walking surface, and the vista is raised by an off-axis lens
## shift (tan units), so verticals stay vertical, the lane's near edge falls into the bottom
## ~15 % of the frame (covered by a foreground lip), and the horizon sits ~35 % up the frame.
const EYE_H := 1.12   # Round 3c: lower eye -> road band foreshortened, lane lip low in frame
const DIST := 9.15   # Round 3c: Elias ~25% of frame height (projected 0.273)
const FOV := 38.0
const SHIFT := 0.0785  # Round 3: horizon ~39% up, less sky

static func solve(rail: Rail, u: float, y: float, lateral: float) -> Dictionary:
	var focus := rail.pos(u, lateral, y + EYE_H)
	return {"focus": focus, "eye": focus + rail.side(u) * DIST, "fov": FOV, "shift": SHIFT}

## Apply the shifted frustum to a Camera3D (keep-height aspect).
static func apply(cam: Camera3D, frame: Dictionary, shake := Vector2.ZERO) -> void:
	var near := 0.08
	var half := tan(deg_to_rad(float(frame.fov) * 0.5))
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.set_frustum(2.0 * near * half, Vector2(shake.x, float(frame.shift) + shake.y) * near, near, 32000.0)
	cam.global_position = frame.eye
	cam.look_at(frame.focus, Vector3.UP)
