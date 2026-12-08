class_name StaffGrip
extends SkeletonModifier3D
## DRAW: walking-staff grip for Elias in the GAME. The staff stays parented to the hand_R BoneAttachment3D socket
## (Appearance.equip), but on idle and locomotion clips this modifier
##   1. eases the right arm into a grip pose: upper arm a little out and forward, elbow bent so the forearm points
##      forward, and
##   2. stands the staff upright THROUGH the fist, leaning slightly out and forward, foot about 2 cm off the
##      ground, so the shaft is clear of the face in every view (lead review: "the staff runs through his face").
## On attacks, guard, prayer and so on the weight fades to 0 and the staff returns to the socket's own transform,
## so combat animation keeps driving it. Runs as the LAST skeleton modifier, after FootIK, so the fist it reads is
## the final one.

@export_range(0.0, 1.0) var weight := 0.0
@export var arm_out := 32.0       # deg: right upper arm swings out from the body
@export var arm_fwd := 4.0        # deg: and a little forward
@export var elbow_bend := 24.0    # deg: forearm forward
@export var lean_out := 0.15      # staff axis = up + out*lean_out + fwd*lean_fwd
@export var lean_fwd := 0.05
@export var fist_out := 0.04      # m: shaft centre sits on the outer side of the fist
@export var shaft_below := 0.625  # Fx.make_staff: shaft runs from -0.625 to +1.125 along the root's local Y
@export var socket_name := "hand_R"
## c1 (lead b18r #2): the staff goes THROUGH a closed fist. The hand is turned so its knuckle axis (bone X) runs
## along the shaft, the fingers curl round it, and the shaft passes through the palm centre (bone-local offsets).
@export var close_fist := true
@export var finger_curl := 78.0   # deg per finger joint (proximal, intermediate, distal share it 45/35/20 %)
@export var fist_along := 0.0     # m along the hand bone (toward the fingers) to the palm centre
@export var fist_palm := 0.0      # m toward the palm (+bone Z on the humanoid profile)
@export var curl_sign := 1.0
@export var thumb_wrap := 55.0   # d1: deg, thumb folds over the curled fingers

var anim: AnimationPlayer
var _staff: Node3D
var _rest_local := Transform3D()
var _snap := false
var _side := -1.0   # sign of x of the right arm in skeleton space


static func clip_wants_grip(clip: String) -> bool:
	var c := clip.to_lower()
	if c == "":
		return true
	for k in ["attack", "slash", "swing", "guard", "block", "pray", "kneel", "hit", "death", "die", "cast", "roll",
			"dodge", "interact", "pick"]:
		if c.contains(k):
			return false
	return true


## Any BoneAttachment3D on the right hand (Appearance's "hand_R" socket or CharacterModel's own) holding a Staff.
func _find_staff() -> Node3D:
	var sk := get_skeleton()
	if sk == null:
		return null
	var hand := sk.find_bone("RightHand")
	for sock in sk.get_children():
		if not sock is BoneAttachment3D:
			continue
		if String(sock.name) != socket_name and sk.find_bone((sock as BoneAttachment3D).bone_name) != hand:
			continue
		for c in sock.get_children():
			if c is Node3D and String(c.name).begins_with("Staff"):
				return c
	return null


func _process(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	# stay the last modifier (FootIK and friends may be added after DrawnLook)
	if get_index() != sk.get_child_count() - 1:
		sk.move_child(self, sk.get_child_count() - 1)
	var s := _find_staff()
	if s != _staff:
		if is_instance_valid(_staff):
			_staff.top_level = false
			_staff.transform = _rest_local
		_staff = s
		if _staff:
			_rest_local = _staff.transform
			_snap = true
	var target := 0.0
	if _staff and (anim == null or clip_wants_grip(anim.current_animation)):
		target = 1.0
	if _snap:
		weight = target   # first frame with a staff: start in the right pose, no visible swing-in
		_snap = false
	weight = move_toward(weight, target, dt * 5.0)
	if OS.is_debug_build() and Engine.get_process_frames() % 60 == 1 and OS.get_cmdline_user_args().has("--grip_dbg"):
		print("GRIP staff=", _staff, " clip=", anim.current_animation if anim else "-", " w=", weight)
	if _staff and weight <= 0.001 and _staff.top_level:
		_staff.top_level = false
		_staff.transform = _rest_local


func _swing(sk: Skeleton3D, bone: String, toward: Vector3, deg: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or absf(deg) < 0.01:
		return
	var g := sk.get_bone_global_pose(i)
	var axis := g.basis.y.normalized().cross(toward.normalized())
	if axis.length() < 1e-4:
		return
	var q := Quaternion(axis.normalized(), deg_to_rad(deg * weight))
	var p := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(p).basis if p >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pb.inverse() * (Basis(q) * g.basis)).get_rotation_quaternion())


## World transform of the gripped staff root for a given (final) skeleton pose. Static-ish for tests.
func grip_transform(sk: Skeleton3D, hand: int) -> Transform3D:
	var xf := sk.global_transform
	var hand_g := xf * sk.get_bone_global_pose(hand)
	var out := (xf.basis * Vector3(_side, 0, 0)).normalized()
	var fwd := (xf.basis * Vector3(0, 0, 1)).normalized()
	var up := (xf.basis * Vector3.UP).normalized()
	var axis := (up + out * lean_out + fwd * lean_fwd).normalized()
	var bas := Basis(Quaternion(Vector3.UP, axis))
	var fist := hand_g * Vector3(0.0, 0.045, 0.025) + out * fist_out
	if close_fist:
		fist = hand_g * Vector3(0.0, fist_along, fist_palm)
		# c3: measured on the BC mesh: the curled fingers fold back over the palm, so the visible fist (and the
		# shaft) sits at the wrist end of the hand bone (measured: 0.0 m along) from the wrist, not at the finger-bone ring centre (~9 cm).
	# slide the shaft along its axis so its foot is ~2 cm over the ground (skeleton origin height)
	var ground := xf.origin.y + 0.02
	var g := clampf((fist.y - ground) / maxf(axis.y, 0.2) - shaft_below, -0.25, 0.7)
	return Transform3D(bas, fist - axis * g)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _staff == null or not is_instance_valid(_staff) or weight <= 0.001:
		return
	var ua := sk.find_bone("RightUpperArm")
	var hand := sk.find_bone("RightHand")
	if ua < 0 or hand < 0:
		return
	_side = signf(sk.get_bone_global_pose(ua).origin.x)
	if _side == 0.0:
		_side = -1.0
	_swing(sk, "RightUpperArm", Vector3(_side, -1.0, 0.0), arm_out)
	_swing(sk, "RightUpperArm", Vector3(0, -0.3, 1.0), arm_fwd)
	_swing(sk, "RightLowerArm", Vector3(0, 0, 1.0), elbow_bend)
	if close_fist:
		_close_fist(sk, hand)
	var socket_g := (sk.global_transform * sk.get_bone_global_pose(hand)) * _rest_local
	var grip := grip_transform(sk, hand)
	_staff.top_level = true
	_staff.global_transform = socket_g.interpolate_with(grip, weight)
	if OS.get_cmdline_user_args().has("pose_dbg") and Engine.get_process_frames() % 30 == 5:
		var hg := sk.get_bone_global_pose(hand)
		for b in ["RightLowerArm", "RightHand", "RightMiddleProximal", "RightMiddleIntermediate", "RightMiddleDistal", "RightIndexProximal", "RightLittleProximal"]:
			var bi := sk.find_bone(b)
			if bi >= 0:
				print("GB ", b, " ", sk.get_bone_global_pose(bi).origin, " rest_rel_len=", sk.get_bone_rest(bi).origin.length())
		print("GRIP hand o=", hg.origin, " y=", hg.basis.y.normalized(), " x=", hg.basis.x.normalized(), " fist=", sk.global_transform.affine_inverse() * (grip.origin), " skscale=", sk.global_transform.basis.get_scale())


func _rot_global(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var g := sk.get_bone_global_pose(i)
	var p := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(p).basis if p >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pb.inverse() * (Basis(q) * g.basis)).get_rotation_quaternion())


## Turn the hand so its knuckle axis lies along the staff, then curl the four fingers (and the thumb a little) round it.
func _close_fist(sk: Skeleton3D, hand: int) -> void:
	var axis := (Vector3.UP + Vector3(_side, 0, 0) * lean_out + Vector3(0, 0, 1) * lean_fwd).normalized()
	var hx := sk.get_bone_global_pose(hand).basis.x.normalized()
	var tgt := axis if hx.dot(axis) >= 0.0 else -axis
	var ax := hx.cross(tgt)
	if ax.length() > 1e-4:
		_rot_global(sk, hand, Quaternion(ax.normalized(), hx.angle_to(tgt) * weight))
	var share := {"Proximal": 0.45, "Intermediate": 0.35, "Distal": 0.20}
	for f in ["Index", "Middle", "Ring", "Little"]:
		for j in ["Proximal", "Intermediate", "Distal"]:
			var b := sk.find_bone("Right" + f + j)
			if b < 0:
				continue
			var kx := sk.get_bone_global_pose(hand).basis.x.normalized()
			_rot_global(sk, b, Quaternion(kx, deg_to_rad(finger_curl * 3.0 * share[j] * curl_sign * weight)))
	for j in ["Metacarpal", "Proximal", "Distal"]:
		var b := sk.find_bone("RightThumb" + j)
		if b >= 0:
			var kz := sk.get_bone_global_pose(hand).basis.y.normalized()
			_rot_global(sk, b, Quaternion(kz, deg_to_rad(thumb_wrap * (0.5 if j == "Metacarpal" else 1.0) * curl_sign * weight)))
