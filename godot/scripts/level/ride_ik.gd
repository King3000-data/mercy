class_name RideIK
extends SkeletonModifier3D
## helper #7: a rider's legs straddle the horse with the feet in the stirrups. Runs after the
## riding clip (Ride_Idle / Ride_Charge) as the last modifier on the rider's skeleton: each leg is
## a two-bone solve from the hip to the stirrup socket on the horse (Stirrup_L / Stirrup_R in
## horse.glb), knee bent forward and out around the barrel; the foot keeps the clip's orientation
## (toe forward, heel down). Works for any rider size: the reach is clamped to the leg length.

var stirrups := {}            # "l"/"r" -> Node3D (horse sockets)
var horse: Node3D             # forward = the horse model's +Z after its yaw
var weight := 1.0
var _bones := {}


func setup(sk: Skeleton3D, l: Node3D, r: Node3D, h: Node3D) -> void:
	stirrups = {"l": l, "r": r}
	horse = h
	for side in ["l", "r"]:
		for b in ["thigh_", "calf_", "foot_"]:
			_bones[b + side] = Retarget.find_bone(sk, b + side)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or weight <= 0.001 or horse == null or not is_instance_valid(horse):
		return
	var inv := sk.global_transform.affine_inverse()
	var fwd_w: Vector3 = horse.global_transform.basis.z.normalized()
	# pair each hip with the stirrup on its own side (robust to the rig's left/right convention)
	var sl: Node3D = stirrups.get("l")
	var sr: Node3D = stirrups.get("r")
	if sl == null or sr == null or not is_instance_valid(sl) or not is_instance_valid(sr):
		return
	var tl: int = _bones.get("thigh_l", -1)
	if tl >= 0:
		var hip_l: Vector3 = sk.global_transform * sk.get_bone_global_pose(tl).origin
		if hip_l.distance_to(sr.global_position) < hip_l.distance_to(sl.global_position):
			var tmp := sl
			sl = sr
			sr = tmp
	var pair := {"l": sl, "r": sr}
	for side in ["l", "r"]:
		var st: Node3D = pair[side]
		if st == null or not is_instance_valid(st):
			continue
		var ti: int = _bones["thigh_" + side]
		var ci: int = _bones["calf_" + side]
		var fi: int = _bones["foot_" + side]
		if ti < 0 or ci < 0 or fi < 0:
			continue
		var thigh := sk.get_bone_global_pose(ti)
		var calf := sk.get_bone_global_pose(ci)
		var foot := sk.get_bone_global_pose(fi)
		var hip := thigh.origin
		var knee := calf.origin
		var ankle := foot.origin
		var a := hip.distance_to(knee)
		var b := knee.distance_to(ankle)
		if a < 1e-4 or b < 1e-4:
			continue
		var target: Vector3 = ankle.lerp(inv * st.global_position, weight)
		var to_t := target - hip
		var dist := clampf(to_t.length(), absf(a - b) + 1e-3, (a + b) * 0.995)
		var dir := to_t.normalized()
		target = hip + dir * dist
		# knee: forward of the hip and out over the horse's side (away from the barrel)
		var out_w: Vector3 = (st.global_position - horse.global_position)
		out_w -= fwd_w * out_w.dot(fwd_w)
		out_w.y = 0.0
		var pole := inv.basis * (fwd_w + out_w.normalized() * 0.55)
		var bend := pole - dir * pole.dot(dir)
		if bend.length() < 1e-4:
			continue
		bend = bend.normalized()
		var cos_h := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
		var new_knee := hip + dir * a * cos_h + bend * a * sqrt(1.0 - cos_h * cos_h)
		var foot_basis := foot.basis
		var q1 := FootIK._arc(knee - hip, new_knee - hip)
		sk.set_bone_global_pose(ti, Transform3D(Basis(q1) * thigh.basis, hip))
		var calf2 := sk.get_bone_global_pose(ci)
		var ankle2 := sk.get_bone_global_pose(fi).origin
		var q2 := FootIK._arc(ankle2 - calf2.origin, target - calf2.origin)
		sk.set_bone_global_pose(ci, Transform3D(Basis(q2) * calf2.basis, calf2.origin))
		sk.set_bone_global_pose(fi, Transform3D(foot_basis, sk.get_bone_global_pose(fi).origin))
