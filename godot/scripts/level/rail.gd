class_name Rail
extends RefCounted
## 2.5D rail: a polyline in world space with arc-length parameter u (metres).
## pos(u, lateral) = point on the line + lateral * side, where side points toward the camera.
## Ground height comes from a smoothed height profile (sampled once from the terrain when available).

var pts: PackedVector3Array = []
var cum: PackedFloat32Array = []
var length := 0.0
var heights: PackedFloat32Array = [] ## one sample per metre
var h_step := 1.0


func _init(points: PackedVector3Array = PackedVector3Array()) -> void:
	if points.size() >= 2:
		set_points(points)


func set_points(points: PackedVector3Array) -> void:
	pts = points
	cum.resize(pts.size())
	cum[0] = 0.0
	for i in range(1, pts.size()):
		cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
	length = cum[pts.size() - 1]
	heights.resize(int(length) + 2)
	for i in heights.size():
		heights[i] = _raw(float(i)).y


func _seg(u: float) -> int:
	u = clampf(u, 0.0, length)
	var lo := 0
	var hi := pts.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= u:
			lo = mid
		else:
			hi = mid
	return lo


func _raw(u: float) -> Vector3:
	var i := _seg(u)
	var j := mini(i + 1, pts.size() - 1)
	var span := maxf(cum[j] - cum[i], 0.0001)
	return pts[i].lerp(pts[j], clampf((u - cum[i]) / span, 0.0, 1.0))


## Smoothed tangent (horizontal, normalized), averaged over +-4 m to avoid camera jitter at vertices.
func tangent(u: float) -> Vector3:
	var a := _raw(clampf(u - 4.0, 0.0, length))
	var b := _raw(clampf(u + 4.0, 0.0, length))
	var t := b - a
	t.y = 0.0
	return t.normalized() if t.length() > 0.001 else Vector3.RIGHT


## Side vector (toward the camera): T x Y.
func side(u: float) -> Vector3:
	return tangent(u).cross(Vector3.UP).normalized()


func ground(u: float) -> float:
	var f := clampf(u, 0.0, length) / h_step
	var i := int(f)
	var j := mini(i + 1, heights.size() - 1)
	return lerpf(heights[i], heights[j], f - i)


func pos(u: float, lateral := 0.0, y := NAN) -> Vector3:
	var p := _raw(u) + side(u) * lateral
	p.y = ground(u) if is_nan(y) else y
	return p


## Replace the height profile from a sampler (Callable(x, z) -> float), smoothed with a window.
func sample_heights(sampler: Callable, smooth := 3) -> void:
	var raw := PackedFloat32Array()
	raw.resize(heights.size())
	for i in heights.size():
		var p := _raw(float(i))
		raw[i] = float(sampler.call(p.x, p.z))
	for i in heights.size():
		var s := 0.0
		var n := 0
		for k in range(-smooth, smooth + 1):
			var idx := clampi(i + k, 0, raw.size() - 1)
			s += raw[idx]
			n += 1
		heights[i] = s / n

func closest_u(p: Vector3, hint: float) -> float:
	var best := clampf(hint, 0, length)
	var d := INF
	for i in range(maxi(0, _seg(hint) - 3), mini(pts.size() - 1, _seg(hint) + 4)):
		var a := pts[i]
		var b := pts[i + 1]
		a.y = 0.0
		b.y = 0.0
		var flat := Vector3(p.x, 0, p.z)
		var t := clampf((flat - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0, 1)
		var dist := flat.distance_squared_to(a.lerp(b, t))
		if dist < d:
			d = dist
			best = lerpf(cum[i], cum[i + 1], t)
	return best

