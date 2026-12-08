class_name DrawnPose
extends SkeletonModifier3D
## Drawn-look idle attitude (DRAW): turns the stock UAL idle (square, wide-legged, arms held off the body - an
## A-pose read) into a contrapposto stance like the key art. Additive bone rotations on the humanoid profile
## (SkeletonProfileHumanoid names), blended by `weight`; DrawnLook fades it out when the clip is not an idle so
## locomotion, attacks and FootIK are untouched. Weight on the right leg, left knee eased forward and in,
## pelvis tilted down to the free side, shoulders counter-tilted, arms settled against the body, head turned.

@export_range(0.0, 1.0) var weight := 1.0
## degrees; signs verified against drawn_compare captures (see docs/drawn-elias-handoff.md)
@export var hips_tilt := 2.0
@export var hips_twist := -6.0
@export var chest_tilt := -5.0
@export var chest_twist := 7.0
@export var head_turn := 8.0
@export var head_tilt := 4.0
@export var leg_in := 11.0         # both thighs adduct: narrower, grounded stance (round 4: 7 left it wide)
@export var free_knee := 16.0      # relaxed leg: knee bent, heel eased up
@export var arm_down := 12.0       # upper arms settle against the body
@export var elbow := 12.0

var anim: AnimationPlayer


func _rot(sk: Skeleton3D, bone: String, axis: Vector3, deg: float) -> void:
	if absf(deg) < 0.01:
		return
	var i := sk.find_bone(bone)
	if i < 0:
		return
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(axis, deg_to_rad(deg * weight)))


## Swing a limb bone in SKELETON space so its direction turns `deg` toward `toward` (no reliance on the
## per-bone axis conventions of the retargeted rig). Skeleton space: +Y up, +Z the character's forward.
func _swing(sk: Skeleton3D, bone: String, toward: Vector3, deg: float) -> void:
	if absf(deg) < 0.01:
		return
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var g := sk.get_bone_global_pose(i)
	var dir := g.basis.y.normalized()
	var axis := dir.cross(toward.normalized())
	if axis.length() < 1e-4:
		return
	var q := Quaternion(axis.normalized(), deg_to_rad(deg * weight))
	var p := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(p).basis if p >= 0 else Basis()
	var nb := pb.inverse() * (Basis(q) * g.basis)
	sk.set_bone_pose_rotation(i, nb.get_rotation_quaternion())


func _process(dt: float) -> void:
	# idle-only: fade in on idle clips, out on everything else
	var target := 1.0
	if anim and anim.current_animation != "":
		target = 1.0 if anim.current_animation.to_lower().contains("idle") else 0.0
	weight = move_toward(weight, target, dt * 4.0)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or weight <= 0.001:
		return
	# pelvis drops toward the free (left) leg and turns; the chest counters (the S-curve)
	_rot(sk, "Hips", Vector3.FORWARD, hips_tilt)
	_rot(sk, "Hips", Vector3.UP, hips_twist)
	_rot(sk, "Chest", Vector3.FORWARD, chest_tilt)
	_rot(sk, "UpperChest", Vector3.UP, chest_twist)
	_rot(sk, "Head", Vector3.UP, head_turn)
	_rot(sk, "Head", Vector3.FORWARD, head_tilt)
	# legs: both thighs swing in toward the midline (narrow, grounded); the free left leg eases forward with the
	# knee bent (thigh forward, shin back)
	for side in ["Left", "Right"]:
		var bi := sk.find_bone(side + "UpperLeg")
		if bi >= 0:
			var x := sk.get_bone_global_pose(bi).origin.x
			_swing(sk, side + "UpperLeg", Vector3(-signf(x), 0, 0), leg_in)
	_swing(sk, "LeftUpperLeg", Vector3.BACK, free_knee)
	_swing(sk, "LeftLowerLeg", Vector3.FORWARD, free_knee * 1.8)
	# arms: settle down against the body, elbows softly bent forward
	_swing(sk, "LeftUpperArm", Vector3.DOWN, arm_down)
	_swing(sk, "RightUpperArm", Vector3.DOWN, arm_down)
	_swing(sk, "LeftLowerArm", Vector3.BACK, elbow)
	_swing(sk, "RightLowerArm", Vector3.BACK, elbow)
