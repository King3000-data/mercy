extends RefCounted
## (preloaded as ChurchEnds by church_level.gd)
## The real ends of the church in the side-on cutaway (Jared, v0.6: "where are the front and back
## of the church?"). Replaces the near-black 0.8 x 10 x 10 silhouette boxes.
##
## West front: a 0.9 m stone wall hinged at the north-west corner and splayed toward the camera
## (a theatre-set rake) so its INNER face, the oak doors and the rear-arch read from the gameplay
## camera. The Romanesque portal GLB sits in the outer half of the wall thickness, front to the
## street; the nave sees the plank door leaves inside the reveal (the drama's WestDoor/Leaf).
##
## East end: a semicircular apse (plan radius 3.1 m) with a half-dome, opened by a solid
## voussoir chancel arch. Our Lady is painted ON the curved apse wall (fresco, no frame).
## Coordinates: x = nave axis (door 0 -> altar 31 -> apse), z = -4.3 north wall, camera at +z.

const SPLAY := 0.55            # rad the west wall is raked toward the camera
const WEST_LEN := 10.0         # along the raked wall, from the north-west corner
const PORTAL_AT := 2.4         # portal centre, metres along the raked wall from the corner
const APSE_C := Vector3(35.5, 0.18, -1.2)
const APSE_R := 3.1
const APSE_SPRING := 6.2
const APSE_A0 := -PI * 0.5     # north end of the apse curve
const APSE_A1 := deg_to_rad(28.0)   # cut-away end (the camera side)


## Builds the west front; returns the WestDoor node (drama contract: child 0 is not a mesh,
## mesh children after it become the falling Leaf; local +Z points into the nave).
static func west_front(L: Node, root: Node3D, stone: Material, stone_dk: Material, wood: Material, iron: Material) -> Node3D:
	var wf := Node3D.new()
	wf.name = "WestFront"
	wf.position = Vector3(0, 0, -4.3)
	wf.rotation.y = -SPLAY            # local +Z runs along the wall toward the camera; local +X = into the nave
	root.add_child(wf)
	var t := 0.9
	var half_w := 1.0                 # inner door opening: 2.0 x 2.8 under a flat rear-arch lintel
	var door_h := 2.8
	var a := PORTAL_AT - half_w
	var b := PORTAL_AT + half_w
	# wall pieces around the opening (inner half) ...
	L._box(wf, Vector3(t, 11.0, a), Vector3(-t * 0.5, 5.5, a * 0.5), stone, true)
	L._box(wf, Vector3(t, 11.0, WEST_LEN - b), Vector3(-t * 0.5, 5.5, (b + WEST_LEN) * 0.5), stone, true)
	L._box(wf, Vector3(t * 0.45, 11.0 - door_h, 2.0 * half_w), Vector3(-t * 0.225, (11.0 + door_h) * 0.5, PORTAL_AT), stone)
	# ... and the outer half, cut to the portal's own 2.62 x 3.8 opening
	L._box(wf, Vector3(t * 0.55, 11.0 - 3.8, 2.0 * half_w), Vector3(-t * 0.725, (11.0 + 3.8) * 0.5, PORTAL_AT), stone)
	# stone dado and a plain chamfered plinth carried round from the north wall
	L._box(wf, Vector3(0.12, 1.1, WEST_LEN), Vector3(0.06, 0.55, WEST_LEN * 0.5), stone_dk)
	# rear-arch: a flat oak-and-stone lintel with relieving voussoirs over it, jamb reveals
	L._box(wf, Vector3(0.5, 0.36, 2.0 * half_w + 0.5), Vector3(0.05, door_h + 0.18, PORTAL_AT), stone_dk)
	for k in 7:
		var ang := PI * (0.12 + 0.76 * k / 6.0)
		var v: MeshInstance3D = L._box(wf, Vector3(0.14, 0.42, 0.32), Vector3(0.02, door_h + 0.36 + sin(ang) * 0.75, PORTAL_AT + cos(ang) * 1.35), stone_dk if k % 2 == 0 else stone)
		v.rotation.x = -(ang - PI * 0.5)
	for side in [-1.0, 1.0]:
		L._box(wf, Vector3(0.16, door_h + 0.36, 0.2), Vector3(0.02, (door_h + 0.36) * 0.5, PORTAL_AT + side * (half_w + 0.1)), stone_dk)
	# the portal itself, front to the street (west)
	var portal: Node3D = EnvProps.spawn("church_portal", wf, Vector3(-t * 0.72, 0.0, PORTAL_AT), -90.0)
	if portal:
		portal.add_to_group("env_props")
	# the night street beyond the doors (seen only when the doors are broken in)
	var night := StandardMaterial3D.new()
	night.albedo_color = Color(0.04, 0.05, 0.09)
	night.emission_enabled = true
	night.emission = Color(0.10, 0.12, 0.22)
	night.emission_energy_multiplier = 0.35
	L._box(wf, Vector3(0.1, 6.0, 6.0), Vector3(-3.5, 3.0, PORTAL_AT), night).name = "Street"
	# WestDoor: at the inner face of the opening, +Z into the nave
	var d := Node3D.new()
	d.name = "WestDoor"
	root.add_child(d)
	d.transform = wf.transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.16, 0, PORTAL_AT))
	var anchor := Node3D.new()
	anchor.name = "Anchor"            # child 0: never reparented into the leaf
	d.add_child(anchor)
	# two oak leaves (plank faces, ledges and braces, strap hinges, ring handle) - the falling Leaf
	var oak: Material = L._m(Color(0.36, 0.22, 0.12))
	var oak_dk: Material = L._m(Color(0.22, 0.13, 0.07))
	for side in [-1.0, 1.0]:
		var cx: float = side * half_w * 0.5
		L._box(d, Vector3(half_w - 0.02, door_h - 0.02, 0.07), Vector3(cx, door_h * 0.5, 0.0), oak)
		for k in 4:
			L._box(d, Vector3(0.012, door_h - 0.06, 0.075), Vector3(cx - half_w * 0.375 + k * half_w * 0.25, door_h * 0.5, 0.0), oak_dk)
		for hy in [0.45, door_h - 0.45]:
			L._box(d, Vector3(half_w - 0.1, 0.12, 0.05), Vector3(cx, hy, 0.055), oak_dk)          # ledges
			L._box(d, Vector3(half_w * 0.85, 0.05, 0.02), Vector3(cx + side * 0.04, hy, 0.09), iron)  # strap hinge
		var br: MeshInstance3D = L._box(d, Vector3(0.1, door_h - 1.0, 0.04), Vector3(cx, door_h * 0.5, 0.05), oak_dk)
		br.rotation.z = side * 0.42
		L._cyl(d, 0.06, 0.012, Vector3(side * 0.12, 1.15, 0.1), iron).rotation.x = PI * 0.5  # ring handle
	L._box(d, Vector3(0.06, 0.12, 0.08), Vector3(0, 1.3, 0.06), iron)                     # drop bar keeper
	# a thread of cold moonlight under the door
	var spill := OmniLight3D.new()
	spill.light_color = Color(0.6, 0.7, 1.0)
	spill.light_energy = 0.3
	spill.omni_range = 3.0
	spill.position = Vector3(0, 0.4, 0.6)
	d.add_child(spill)
	return d


## Hide the GLB portal (doors broken in): the street shows through the opening.
static func portal_broken(root: Node) -> void:
	var p := root.find_child("church_portal", true, false)
	if p:
		p.visible = false


## Builds the apse, half-dome, chancel arch wall and the Madonna fresco.
static func east_end(L: Node, root: Node3D, stone: Material, stone_dk: Material, plaster: Material, fresco: Texture2D, dome_tex: Texture2D) -> void:
	var e := Node3D.new()
	e.name = "Apse"
	root.add_child(e)
	var c := APSE_C
	var r := APSE_R
	# curved wall, painted dado below and plaster above
	var dado: Material = L._m(Color(0.46, 0.17, 0.12))
	e.add_child(_ring(c, r, APSE_A0, APSE_A1, 0.0, 1.3, dado, 28))
	e.add_child(_ring(c, r, APSE_A0, APSE_A1, 1.3, APSE_SPRING, plaster, 28))
	e.add_child(_ring(c, r - 0.02, APSE_A0, APSE_A1, 1.26, 1.36, L._m(Color(0.72, 0.52, 0.22)), 28))   # ochre band
	# outer skin (the masonry thickness reads at the cut)
	e.add_child(_ring(c, r + 0.7, APSE_A0, APSE_A1, 0.0, APSE_SPRING + 0.4, stone_dk, 28, true))
	var cap := MeshInstance3D.new()
	var capm := BoxMesh.new()
	capm.size = Vector3(0.7, APSE_SPRING + 0.4, 0.12)
	cap.mesh = capm
	cap.material_override = stone_dk
	cap.position = c + Vector3(cos(APSE_A1) * (r + 0.35), (APSE_SPRING + 0.4) * 0.5, sin(APSE_A1) * (r + 0.35))
	cap.rotation.y = -APSE_A1
	e.add_child(cap)
	# Our Lady painted on the curved wall, centred where the wall faces the camera (no frame)
	if fresco:
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = fresco
		fm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		fm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		fm.emission_enabled = true
		fm.emission_texture = fresco
		fm.emission_energy_multiplier = 0.06
		var f := _ring(c, r - 0.03, deg_to_rad(-78.0), deg_to_rad(-12.0), 1.75, 5.35, fm, 24, false, Vector2(0.14, 0.86))
		f.name = "ApseFresco"
		e.add_child(f)
	# half-dome: lapis with gilt stars
	var dm: Material
	if dome_tex:
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = dome_tex
		sm.uv1_scale = Vector3(3.0, 1.5, 1)
		sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		sm.emission_enabled = true
		sm.emission_texture = dome_tex
		sm.emission_energy_multiplier = 0.1
		dm = sm
	else:
		dm = L._m(Color(0.12, 0.16, 0.36))
	e.add_child(_dome(c + Vector3(0, APSE_SPRING, 0), r, APSE_A0, APSE_A1, dm))
	var outer_dome := _dome(c + Vector3(0, APSE_SPRING, 0), r + 0.7, APSE_A0, APSE_A1, stone_dk, true)
	e.add_child(outer_dome)
	# chancel arch: a wall across the nave at the apse chord with a semicircular opening
	var ax := c.x - 0.45
	var z0 := -4.3
	var z1 := c.z + r * sin(APSE_A1) + 0.4
	var zc := (z0 + z1) * 0.5
	var ar := (z1 - z0) * 0.5 - 0.35    # intrados radius (springs off 0.35 m imposts)
	var spring := APSE_SPRING - 0.4
	# jambs / imposts
	for z in [z0 + 0.175, z1 - 0.175]:
		L._box(e, Vector3(0.9, spring, 0.35), Vector3(ax, spring * 0.5, z), stone, true)
		L._box(e, Vector3(1.0, 0.18, 0.5), Vector3(ax, spring + 0.09, z), stone_dk)
	# voussoir ring (solid, radial joints) and the spandrel wall up to the roof
	e.add_child(_arch_ring(Vector3(ax, spring + 0.18, zc), ar, ar + 0.62, 0.9, 15, stone, stone_dk))
	e.add_child(_spandrel(Vector3(ax, spring + 0.18, zc), ar + 0.6, z0, z1, 11.2, 0.8, plaster))
	# a narrow back-lit window in the apse axis (lets moonlight touch the fresco)
	var win := StandardMaterial3D.new()
	win.albedo_color = Color(0.3, 0.38, 0.6)
	win.emission_enabled = true
	win.emission = Color(0.42, 0.52, 0.8)
	win.emission_energy_multiplier = 0.5
	var wpos := c + Vector3(r - 0.04, 0, 0)
	var w := MeshInstance3D.new()
	var wq := QuadMesh.new()
	wq.size = Vector2(0.32, 1.3)
	w.mesh = wq
	w.material_override = win
	w.position = wpos + Vector3(0, APSE_SPRING - 0.75, 0)
	w.rotation.y = -PI * 0.5
	e.add_child(w)


## Adds a triangle on both sides (winding-proof; the back side gets the flipped normal).
static func _tri(st: SurfaceTool, v: Array, n: Vector3, uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]) -> void:
	for k in [0, 1, 2]:
		st.set_normal(n)
		st.set_uv(uv[k])
		st.add_vertex(v[k])
	for k in [0, 2, 1]:
		st.set_normal(-n)
		st.set_uv(uv[k])
		st.add_vertex(v[k])


static func _commit(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## Vertical cylinder strip around c (plan x/z), angles a0..a1, heights c.y+y0 .. c.y+y1.
## Normal faces the centre (inner wall) unless `outward`.
static func _ring(c: Vector3, r: float, a0: float, a1: float, y0: float, y1: float, mat: Material, seg := 24, outward := false, u_range := Vector2(0, 1)) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var t0 := float(i) / seg
		var t1 := float(i + 1) / seg
		var p0 := lerpf(a0, a1, t0)
		var p1 := lerpf(a0, a1, t1)
		var pm := (p0 + p1) * 0.5
		var n := Vector3(cos(pm), 0, sin(pm)) * (1.0 if outward else -1.0)
		var v00 := Vector3(c.x + cos(p0) * r, c.y + y0, c.z + sin(p0) * r)
		var v10 := Vector3(c.x + cos(p1) * r, c.y + y0, c.z + sin(p1) * r)
		var v01 := Vector3(v00.x, c.y + y1, v00.z)
		var v11 := Vector3(v10.x, c.y + y1, v10.z)
		# texture runs left->right as seen from inside (decreasing angle reads left to right from the camera)
		var u0 := lerpf(u_range.y, u_range.x, t0)
		var u1 := lerpf(u_range.y, u_range.x, t1)
		_tri(st, [v00, v01, v11], n, [Vector2(u0, 1), Vector2(u0, 0), Vector2(u1, 0)])
		_tri(st, [v00, v11, v10], n, [Vector2(u0, 1), Vector2(u1, 0), Vector2(u1, 1)])
	return _commit(st, mat)


## Half-dome over the apse arc (centre c at the springing line).
static func _dome(c: Vector3, r: float, a0: float, a1: float, mat: Material, outward := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 24
	var rings := 10
	var P := func(i: int, j: int) -> Array:
		var p := lerpf(a0, a1, float(i) / seg)
		var th := PI * 0.5 * float(j) / rings
		var dir := Vector3(cos(th) * cos(p), sin(th), cos(th) * sin(p))
		return [c + dir * r, Vector2(float(i) / seg, 1.0 - float(j) / rings), dir]
	for i in seg:
		for j in rings:
			var a: Array = P.call(i, j)
			var b: Array = P.call(i, j + 1)
			var cc: Array = P.call(i + 1, j + 1)
			var d: Array = P.call(i + 1, j)
			var n: Vector3 = (a[2] + cc[2]).normalized() * (1.0 if outward else -1.0)
			_tri(st, [a[0], b[0], cc[0]], n, [a[1], b[1], cc[1]])
			_tri(st, [a[0], cc[0], d[0]], n, [a[1], cc[1], d[1]])
	return _commit(st, mat)


## Voussoir ring in the plane x = c.x: alternating stones, radial joints, soffit and extrados.
static func _arch_ring(c: Vector3, r0: float, r1: float, depth: float, n: int, m_a: Material, m_b: Material) -> Node3D:
	var holder := Node3D.new()
	holder.name = "ChancelArch"
	for side in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n:
			if i % 2 != side:
				continue
			var t0 := PI * float(i) / n + 0.006
			var t1 := PI * float(i + 1) / n - 0.006
			var A := func(t: float, rr: float, x: float) -> Vector3:
				return Vector3(x, c.y + sin(t) * rr, c.z + cos(t) * rr)
			for x in [c.x - depth * 0.5, c.x + depth * 0.5]:
				var nx := Vector3(-1, 0, 0) if x < c.x else Vector3(1, 0, 0)
				_tri(st, [A.call(t0, r0, x), A.call(t0, r1, x), A.call(t1, r1, x)], nx)
				_tri(st, [A.call(t0, r0, x), A.call(t1, r1, x), A.call(t1, r0, x)], nx)
			for rr in [r0, r1]:
				var tm := (t0 + t1) * 0.5
				var nn := Vector3(0, sin(tm), cos(tm)) * (-1.0 if rr == r0 else 1.0)
				var xa := c.x - depth * 0.5
				var xb := c.x + depth * 0.5
				_tri(st, [A.call(t0, rr, xa), A.call(t1, rr, xa), A.call(t1, rr, xb)], nn)
				_tri(st, [A.call(t0, rr, xa), A.call(t1, rr, xb), A.call(t0, rr, xb)], nn)
			# radial joint faces close each block
			for t in [t0, t1]:
				var nj := Vector3(0, cos(t), -sin(t)) * (1.0 if t == t0 else -1.0)
				var xa2 := c.x - depth * 0.5
				var xb2 := c.x + depth * 0.5
				_tri(st, [A.call(t, r0, xa2), A.call(t, r1, xa2), A.call(t, r1, xb2)], nj)
				_tri(st, [A.call(t, r0, xa2), A.call(t, r1, xb2), A.call(t, r0, xb2)], nj)
		holder.add_child(_commit(st, m_a if side == 0 else m_b))
	return holder


## The wall around the arch: rectangle z0..z1, c.y..top, minus the semicircle of radius r.
static func _spandrel(c: Vector3, r: float, z0: float, z1: float, top: float, depth: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ts: Array = []
	for i in 25:
		ts.append(PI * float(i) / 24.0)
	ts.append(atan2(top - c.y, z1 - c.z))   # rectangle corners exactly on a ray: no corner gaps
	ts.append(atan2(top - c.y, z0 - c.z))
	ts.sort()
	for x in [c.x - depth * 0.5, c.x + depth * 0.5]:
		var nx := Vector3(-1, 0, 0) if x < c.x else Vector3(1, 0, 0)
		for i in ts.size() - 1:
			var t0: float = ts[i]
			var t1: float = ts[i + 1]
			if t1 - t0 < 0.0001:
				continue
			var in0 := Vector3(x, c.y + sin(t0) * r, c.z + cos(t0) * r)
			var in1 := Vector3(x, c.y + sin(t1) * r, c.z + cos(t1) * r)
			var o0 := _rect_hit(c, t0, z0, z1, top, x)
			var o1 := _rect_hit(c, t1, z0, z1, top, x)
			_tri(st, [in0, o0, o1], nx)
			_tri(st, [in0, o1, in1], nx)
	return _commit(st, mat)


static func _rect_hit(c: Vector3, t: float, z0: float, z1: float, top: float, x: float) -> Vector3:
	var dz := cos(t)
	var dy := sin(t)
	var k := INF
	if dz > 0.0001:
		k = minf(k, (z1 - c.z) / dz)
	elif dz < -0.0001:
		k = minf(k, (z0 - c.z) / dz)
	if dy > 0.0001:
		k = minf(k, (top - c.y) / dy)
	return Vector3(x, c.y + dy * k, c.z + dz * k)
