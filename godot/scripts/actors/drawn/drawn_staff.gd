class_name DrawnStaff
extends RefCounted
## DRAW: Elias's gnarled pilgrim/shepherd staff (model target): a slightly crooked, knotted ash shaft with a curled
## crook at the top. Same local frame as Fx.make_staff (root "Staff", shaft along +Y, foot at y = -SHAFT_BELOW) so
## StaffGrip and Appearance sockets treat it identically. Albedo-only drawn_cel material (BC spec).

const SHAFT_BELOW := 0.625
const LENGTH := 1.44          # straight part, foot to the start of the crook
const R0 := 0.026             # radius at the foot
const R1 := 0.021             # radius under the crook


static func _centerline() -> PackedVector3Array:
	var pts := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1295
	var n := 22
	var off := Vector2.ZERO
	for i in n + 1:
		var t := float(i) / n
		# gentle bends: two long waves + small jitter (a cut branch, not a lathe pole)
		off = Vector2(0.018 * sin(t * 5.1 + 0.6) + 0.008 * sin(t * 13.0), 0.012 * sin(t * 4.3 + 2.0))
		off += Vector2(rng.randf_range(-0.003, 0.003), rng.randf_range(-0.003, 0.003))
		pts.append(Vector3(off.x, -SHAFT_BELOW + t * LENGTH, off.y))
	# crook: rises a little more, then curls over outward (+x) and down into a spiral hook
	var top := pts[pts.size() - 1]
	var c := top + Vector3(0.075, 0.0, 0.0)
	var r := 0.052
	for i in range(1, 19):
		var a := PI - float(i) / 18.0 * PI * 1.45       # from the shaft side over the top and down
		var rr := r * (1.0 - 0.28 * float(i) / 18.0)    # tightening curl
		pts.append(c + Vector3(cos(a) * rr, sin(a) * rr + 0.04 * sin(float(i) / 18.0 * PI), 0.0))
	return pts


static func make() -> Node3D:
	var root := Node3D.new()
	root.name = "Staff"
	var pts := _centerline()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 8
	var rings: Array = []
	var prev_n := Vector3.RIGHT
	for i in pts.size():
		var tng := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nrm := (prev_n - tng * prev_n.dot(tng)).normalized()
		prev_n = nrm
		var bin := tng.cross(nrm)
		var t := float(i) / (pts.size() - 1)
		var r := lerpf(R0, R1, minf(1.0, t * 1.3))
		if i > pts.size() - 6:
			r *= 0.82 + 0.03 * (pts.size() - i)    # tapered tip of the curl
		if i in [5, 11, 16]:
			r *= 1.35                               # knots
		var ring := []
		for k in seg:
			var a := TAU * k / seg
			ring.append([pts[i] + (nrm * cos(a) + bin * sin(a)) * r, (nrm * cos(a) + bin * sin(a))])
		rings.append(ring)
	for i in rings.size() - 1:
		var v0 := float(i) / (rings.size() - 1)
		var v1 := float(i + 1) / (rings.size() - 1)
		for k in seg:
			var k1 := (k + 1) % seg
			var quad := [[rings[i][k], v0], [rings[i + 1][k], v1], [rings[i + 1][k1], v1], [rings[i][k1], v0]]
			for idx in [0, 1, 2, 0, 2, 3]:
				var e: Array = quad[idx]
				st.set_normal(e[0][1])
				st.set_uv(Vector2(0.5, e[1]))
				st.add_vertex(e[0][0])
	# foot cap
	st.set_normal(Vector3.DOWN)
	for k in seg:
		st.add_vertex(pts[0]); st.add_vertex(rings[0][(k + 1) % seg][0]); st.add_vertex(rings[0][k][0])
	var m := MeshInstance3D.new()
	m.name = "StaffMesh"
	m.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = DrawnLook.CEL
	sm.set_shader_parameter("paint_tex", _grain())
	sm.set_shader_parameter("shadow_value", 0.55)
	sm.set_shader_parameter("rim_amount", 0.4)
	m.material_override = sm
	root.add_child(m)
	return root


## Small painted wood strip: mid brown with darker knots/streaks along v (albedo only).
static func _grain() -> ImageTexture:
	var img := Image.create(8, 128, false, Image.FORMAT_RGB8)
	var base := Color("#6b4a2e")
	for y in 128:
		var t := float(y) / 127.0
		var d := 0.88 + 0.12 * sin(t * 61.0) * sin(t * 17.0)
		for kt in [5.0 / 40.0, 11.0 / 40.0, 16.0 / 40.0]:
			d -= 0.30 * exp(-pow((t - kt) / 0.012, 2.0))
		for x in 8:
			img.set_pixel(x, y, base * d)
	return ImageTexture.create_from_image(img)
