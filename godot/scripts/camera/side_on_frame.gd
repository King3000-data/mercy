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

## v0.5 prototype (BC technique, unverified): orthographic gameplay projection behind a flag
## (`ortho` user arg or ORTHO = true). Same framing as the perspective lens at the focus plane.
static var ORTHO := false  # v0.5: ortho is a flag (`proj=ortho`); r6 verdict: drawn Elias shrinks to ~8 % and the road slab dominates (see FIX-V05-STATUS A)
const ORTHO_EYE_DIST := 70.0
const ORTHO_SIZE := 9.0     # Elias ~1.70 m -> ~19 % of frame height
static var _ortho_checked := false
## dev diagnosis hooks (station_shots toggles); defaults are the shipping values
static var dev_near := 0.08
static var dev_far := 32000.0


static func ortho_enabled() -> bool:
	if not _ortho_checked:
		_ortho_checked = true
		for a in OS.get_cmdline_user_args():
			var t := String(a).trim_prefix("--")
			if t == "ortho" or t == "proj=ortho":
				ORTHO = true
			elif t == "proj=persp":
				ORTHO = false
	return ORTHO


## Apply the shifted frustum to a Camera3D (keep-height aspect).
static func apply(cam: Camera3D, frame: Dictionary, shake := Vector2.ZERO) -> void:
	var near := dev_near
	var half := tan(deg_to_rad(float(frame.fov) * 0.5))
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	if ortho_enabled():
		var d: float = (frame.eye - frame.focus).length()
		var target: float = cam.get_meta("ortho_size", ORTHO_SIZE)
		var cur: float = cam.get_meta("ortho_size_cur", target)
		cur = lerpf(cur, target, 0.05)   # ~0.8 s ease at 60 fps for boss / interior changes
		cam.set_meta("ortho_size_cur", cur)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = cur
		cam.near = 0.05
		cam.far = 500.0
		var sh := Vector2(shake.x, shake.y) * d
		sh = sh.limit_length(cur * 0.006 * 4.0)
		cam.h_offset = sh.x
		cam.v_offset = float(frame.shift) * d + sh.y
		# parallel rays: pull the eye far back along the same view line so the lower-frame rays
		# start above the ground (otherwise the foreground ground is seen from below = void)
		var back_dir: Vector3 = (frame.eye - frame.focus).normalized()
		cam.global_position = frame.focus + back_dir * maxf(d, ORTHO_EYE_DIST)
		cam.look_at(frame.focus, Vector3.UP)
		var bd = cam.get_meta("ortho_backdrop", null)
		if bd and is_instance_valid(bd):
			var bh := cur * 0.5 / d
			var bc: Camera3D = bd.bg_cam
			bc.keep_aspect = Camera3D.KEEP_HEIGHT
			bc.projection = Camera3D.PROJECTION_FRUSTUM
			bc.set_frustum(2.0 * near * bh, Vector2(cam.h_offset, cam.v_offset) / d * near, near, 32000.0)
			bc.global_position = frame.eye
			bc.look_at(frame.focus, Vector3.UP)
		return
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.set_frustum(2.0 * near * half, Vector2(shake.x, float(frame.shift) + shake.y) * near, near, dev_far)
	cam.global_position = frame.eye
	cam.look_at(frame.focus, Vector3.UP)
