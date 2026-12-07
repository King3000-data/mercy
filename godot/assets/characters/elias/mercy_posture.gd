@tool
class_name MercyPosture
extends SkeletonModifier3D
## Additive posture layer on top of any (retargeted UAL) animation. Driven by EliasLook.
## hardness 0..1: chin down and forward, shoulders raised and rolled in, upper chest hunched, a wider
##                guarded stance in the arms: a hard, wary idle on the dark path.
## weariness 0..1: head and shoulders sag (penitent/exhausted).
## Bone names are SkeletonProfileHumanoid (the character imports retarget onto it).

@export_range(0.0, 1.0) var hardness := 0.0
@export_range(0.0, 1.0) var weariness := 0.0

func _bone_rot(sk: Skeleton3D, name: String, axis: Vector3, deg: float) -> void:
	if absf(deg) < 0.01:
		return
	var i := sk.find_bone(name)
	if i < 0:
		return
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(axis, deg_to_rad(deg)))

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or (hardness <= 0.0 and weariness <= 0.0):
		return
	var h := hardness
	var w := weariness
	# +X on a humanoid-profile spine bone bends the character forward (rest fixer overwrites axes).
	_bone_rot(sk, "UpperChest", Vector3.RIGHT, 6.0 * h + 5.0 * w)
	_bone_rot(sk, "Neck", Vector3.RIGHT, 7.0 * h + 4.0 * w)
	_bone_rot(sk, "Head", Vector3.RIGHT, 5.0 * h + 9.0 * w)
	for s in [["Left", 1.0], ["Right", -1.0]]:
		var side: String = s[0]
		var sign: float = s[1]
		# shoulders: up and forward when hard, down when weary
		_bone_rot(sk, side + "Shoulder", Vector3.FORWARD, sign * (-7.0 * h + 5.0 * w))
		_bone_rot(sk, side + "Shoulder", Vector3.UP, sign * 6.0 * h)
		_bone_rot(sk, side + "UpperArm", Vector3.FORWARD, sign * 5.0 * h)
		_bone_rot(sk, side + "LowerArm", Vector3.RIGHT, -8.0 * h)
