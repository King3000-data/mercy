class_name StandPose
extends SkeletonModifier3D
## DRAW capture helper: the key-art stand for match sheets (lead b10 #5). Aims both arms straight down at the
## sides in skeleton space (+Y up, +Z forward), overriding whatever the idle clip does with them, so the figure
## reads like the approved model target. The in-game StaffGrip runs after it and bends the right arm onto the staff.
## Capture-only: not added by DrawnLook, so gameplay animation is untouched.

@export var upper_out := 0.03   # sideways lean of the upper arm direction (x component, per side)
@export var upper_fwd := 0.02
@export var lower_out := 0.06
@export var lower_fwd := 0.10
@export var left_twist := 0.0   # deg about the left forearm axis (buckler facing)
## c1: arms are aimed from their REST orientation (not the clip's), so the forearm twist is the rest twist and the
## buckler strapped to the left forearm keeps its built-in facing instead of turning into a tray.


func _aim(sk: Skeleton3D, bone: String, dir: Vector3, twist_deg := 0.0) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var rest := sk.get_bone_global_rest(i).basis
	var cur := rest.y.normalized()
	var to := dir.normalized()
	var nb := rest
	var axis := cur.cross(to)
	if axis.length() > 1e-5:
		nb = Basis(Quaternion(axis.normalized(), cur.angle_to(to))) * rest
	if absf(twist_deg) > 0.01:
		nb = Basis(Quaternion(to, deg_to_rad(twist_deg))) * nb
	var p := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(p).basis if p >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pb.inverse() * nb).get_rotation_quaternion())


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if OS.get_cmdline_user_args().has("pose_dbg") and Engine.get_process_frames() % 30 == 5:
		for bi in sk.get_bone_count():
			var bn := sk.get_bone_name(bi)
			if bn.begins_with("cloak") or bn.begins_with("thigh") or bn.begins_with("spine"):
				var d := sk.get_bone_pose_rotation(bi).angle_to(sk.get_bone_rest(bi).basis.get_rotation_quaternion())
				print("CHAIN ", bn, " rotdiff_deg=", snappedf(rad_to_deg(d), 0.1), " par=", sk.get_bone_name(sk.get_bone_parent(bi)))
	for side in ["Left", "Right"]:
		var ua := sk.find_bone(side + "UpperArm")
		if ua < 0:
			continue
		var sx := signf(sk.get_bone_global_pose(ua).origin.x)
		_aim(sk, side + "UpperArm", Vector3(sx * upper_out, -1.0, upper_fwd))
		_aim(sk, side + "LowerArm", Vector3(sx * lower_out, -1.0, lower_fwd), left_twist if side == "Left" else 0.0)
		var lo := sk.find_bone(side + "LowerArm")
		var h := sk.find_bone(side + "Hand")
		if h >= 0 and lo >= 0:   # hand straight on the forearm (rest-relative)
			var rel := sk.get_bone_global_rest(lo).basis.inverse() * sk.get_bone_global_rest(h).basis
			sk.set_bone_pose_rotation(h, rel.get_rotation_quaternion())
		if OS.get_cmdline_user_args().has("pose_dbg") and Engine.get_process_frames() % 30 == 5:
			for b in [side + "UpperArm", side + "LowerArm", side + "Hand"]:
				var g := sk.get_bone_global_pose(sk.find_bone(b))
				print("POSE ", b, " o=", g.origin, " y=", g.basis.y.normalized(), " z=", g.basis.z.normalized())
