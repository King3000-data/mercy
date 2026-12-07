class_name StudioPose
extends SkeletonModifier3D
## Authored portrait / key-art poses for the portrait studio. Runs after the held clip frame and drives bones in
## SKELETON space (+Y up, +Z the character's forward, +X the character's left), so no per-bone axis conventions
## are needed (the retargeted rig's local axes are inconsistent - see DrawnPose).
##
## A pose is a list of ops (Arrays), applied in order:
##   ["turn", bone, deg]                rotate about skeleton UP (+ = toward the character's left)
##   ["swing", bone, dir, deg]          turn the bone's direction `deg` toward `dir`
##   ["aim", bone, dir]                 point the bone's direction exactly along `dir`
##   ["ik", side, target, pole]         two-bone arm IK: wrist to `target` (metres, relative to the UpperChest
##                                      origin, character axes), elbow bent toward `pole`
##   ["hand", side, fingers_dir, palm_dir]  orient the hand: fingers point along fingers_dir, palm faces palm_dir
##   ["curl", side, amt, thumb]         close the fingers (0 open .. 1 fist); thumb 0..1 across the palm
##   ["fan", side, amt]                 relaxed hand: each finger a little more curled than the last
## Ops whose bone is missing are skipped.

var ops: Array = []
var meters := 1.0   # skeleton units per metre
## +1/-1: which side of the knuckle plane is the palm (set from the hand test shot)
static var palm_sign := 1.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or ops.is_empty():
		return
	meters = 1.0 / maxf(sk.global_transform.basis.get_scale().x, 1e-4)
	for op: Array in ops:
		match String(op[0]):
			"turn":
				_rotate_global(sk, op[1], Quaternion(Vector3.UP, deg_to_rad(op[2])))
			"swing":
				_swing(sk, op[1], op[2], op[3])
			"aim":
				_aim(sk, op[1], op[2])
			"ik":
				_ik(sk, op[1], op[2], op[3])
			"hand":
				_hand(sk, op[1], op[2], op[3])
			"curl":
				_curl(sk, op[1], op[2], op[3])
			"fan":
				_fan(sk, op[1], op[2])
	if debug_left > 0:
		debug_left -= 1
		print("DBG studio_pose ops=", ops.size(), " RightHand=", _pos(sk, "RightHand"), " LeftHand=", _pos(sk, "LeftHand"))
	# outside the modification pass get_bone_global_pose returns the un-modified pose: keep the posed result for
	# the studio (prop placement, camera framing, eye points)
	posed.resize(sk.get_bone_count())
	for i in sk.get_bone_count():
		posed[i] = sk.get_bone_global_pose(i)


var debug_left := 0
var posed: Array[Transform3D] = []


## skeleton-space posed transform of `bone` (after the ops); falls back to the live pose before the first pass
func posed_xf(bone: String) -> Transform3D:
	var sk := get_skeleton()
	var i := sk.find_bone(bone)
	if i < 0:
		return Transform3D()
	return posed[i] if i < posed.size() else sk.get_bone_global_pose(i)


func _rotate_global(sk: Skeleton3D, bone: String, q: Quaternion) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var g := sk.get_bone_global_pose(i)
	var p := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(p).basis if p >= 0 else Basis()
	var nb := pb.orthonormalized().inverse() * (Basis(q) * g.basis.orthonormalized())
	sk.set_bone_pose_rotation(i, nb.get_rotation_quaternion())


func _dir(sk: Skeleton3D, i: int) -> Vector3:
	# the bone's direction: toward its first child if it has one (robust to odd roll), else its +Y
	var g := sk.get_bone_global_pose(i)
	var ch := sk.get_bone_children(i)
	if ch.size() > 0:
		var d := sk.get_bone_global_pose(ch[0]).origin - g.origin
		if d.length() > 1e-5:
			return d.normalized()
	return g.basis.y.normalized()


func _swing(sk: Skeleton3D, bone: String, toward: Vector3, deg: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or absf(deg) < 0.01:
		return
	var axis := _dir(sk, i).cross(toward.normalized())
	if axis.length() < 1e-4:
		return
	_rotate_global(sk, bone, Quaternion(axis.normalized(), deg_to_rad(deg)))


func _aim(sk: Skeleton3D, bone: String, dir: Vector3) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	_aim_vec(sk, bone, _dir(sk, i), dir.normalized())


func _aim_vec(sk: Skeleton3D, bone: String, cur: Vector3, want: Vector3) -> void:
	var ang := cur.angle_to(want)
	var axis := cur.cross(want)
	if axis.length() < 1e-5 or ang < 1e-4:
		return
	_rotate_global(sk, bone, Quaternion(axis.normalized(), ang))


func _pos(sk: Skeleton3D, bone: String) -> Vector3:
	var i := sk.find_bone(bone)
	return sk.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO


func _ik(sk: Skeleton3D, side: String, target_m: Vector3, pole: Vector3) -> void:
	var ua := side + "UpperArm"
	var la := side + "LowerArm"
	var hd := side + "Hand"
	if sk.find_bone(ua) < 0 or sk.find_bone(hd) < 0:
		return
	var s := _pos(sk, ua)
	var e := _pos(sk, la)
	var w := _pos(sk, hd)
	var a := s.distance_to(e)
	var b := e.distance_to(w)
	var t := _pos(sk, "UpperChest") + target_m * meters
	var st := t - s
	var dist := clampf(st.length(), absf(a - b) + 1e-3, (a + b) * 0.999)
	var u := st.normalized()
	# elbow: on the circle where the two bone-length spheres meet, on the pole side
	var x := (a * a - b * b + dist * dist) / (2.0 * dist)
	var r := sqrt(maxf(a * a - x * x, 0.0))
	var pl := pole.normalized()
	var pn := pl - u * u.dot(pl)
	if pn.length() < 1e-4:
		pn = Vector3.DOWN - u * u.dot(Vector3.DOWN)
	var elbow := s + u * x + pn.normalized() * r
	_aim_vec(sk, ua, (e - s).normalized(), (elbow - s).normalized())
	var e2 := _pos(sk, la)
	var w2 := _pos(sk, hd)
	_aim_vec(sk, la, (w2 - e2).normalized(), ((s + u * dist) - e2).normalized())


func _palm_normal(sk: Skeleton3D, side: String) -> Vector3:
	# geometric palm normal from the knuckles, independent of the rig's bone roll
	var h := _pos(sk, side + "Hand")
	var idx := _pos(sk, side + "IndexProximal")
	var lit := _pos(sk, side + "LittleProximal")
	var mid := _pos(sk, side + "MiddleProximal")
	var n := (mid - h).normalized().cross((lit - idx).normalized()).normalized()
	return n * palm_sign if side == "Left" else -n * palm_sign


func _hand(sk: Skeleton3D, side: String, fingers: Vector3, palm: Vector3) -> void:
	var hd := side + "Hand"
	if sk.find_bone(hd) < 0:
		return
	var f0 := (_pos(sk, side + "MiddleProximal") - _pos(sk, hd)).normalized()
	_aim_vec(sk, hd, f0, fingers.normalized())
	# roll about the finger direction so the palm faces `palm`
	var f := (_pos(sk, side + "MiddleProximal") - _pos(sk, hd)).normalized()
	var cur := _palm_normal(sk, side)
	var want := palm.normalized() - f * f.dot(palm.normalized())
	cur = cur - f * f.dot(cur)
	if want.length() < 1e-4 or cur.length() < 1e-4:
		return
	_rotate_global(sk, hd, Quaternion(f, cur.normalized().signed_angle_to(want.normalized(), f)))


const FINGERS := ["Index", "Middle", "Ring", "Little"]


func _curl(sk: Skeleton3D, side: String, amt: float, thumb: float) -> void:
	if sk.find_bone(side + "Hand") < 0:
		return
	for k in FINGERS.size():
		_curl_finger(sk, side, FINGERS[k], amt * (1.0 + 0.07 * k))
	var palm := _palm_normal(sk, side)
	var across := (_pos(sk, side + "LittleProximal") - _pos(sk, side + "IndexProximal")).normalized()
	_swing(sk, side + "ThumbMetacarpal", (palm + across).normalized(), 28.0 * thumb)
	_swing(sk, side + "ThumbProximal", (palm + across * 0.6).normalized(), 30.0 * thumb)
	_swing(sk, side + "ThumbDistal", palm, 35.0 * thumb)


func _curl_finger(sk: Skeleton3D, side: String, f: String, amt: float) -> void:
	var degs := [62.0, 88.0, 55.0]
	var segs := ["Proximal", "Intermediate", "Distal"]
	for s in 3:
		var palm := _palm_normal(sk, side)
		_swing(sk, side + f + segs[s], palm, degs[s] * clampf(amt, 0.0, 1.3))


func _fan(sk: Skeleton3D, side: String, amt: float) -> void:
	for k in FINGERS.size():
		_curl_finger(sk, side, FINGERS[k], amt * (0.35 + 0.22 * k))
	var palm := _palm_normal(sk, side)
	_swing(sk, side + "ThumbProximal", palm, 18.0 * amt)
	_swing(sk, side + "ThumbDistal", palm, 22.0 * amt)
