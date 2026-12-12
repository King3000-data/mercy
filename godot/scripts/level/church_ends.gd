extends RefCounted
## (preloaded as ChurchEnds by church_level.gd)
## The real ends of the church in the side-on cutaway (Jared, v0.6: "where are the front and back
## of the church?"). Replaces the near-black 0.8 x 10 x 10 silhouette boxes.
##
## Both ends are THEATRE-RAKED stage walls (a box set): hinged at the north-wall corners and splayed
## toward the camera, so the side-on gameplay camera sees their inner faces, never their edges.
## West front: 0.9 m stone wall with the Romanesque portal GLB in its outer half, oak leaves in the
## inner reveal (the drama's WestDoor/Leaf), a moonlit oculus over the rear-arch and a lantern.
## East end: the chancel-arch wall raked the same way: a solid voussoir arch opens into a
## semicircular apse with a lapis half-dome; Our Lady (with angels) is painted ON the curved wall.
## Coordinates: x = nave axis (door 0 -> altar 31 -> apse), z = -4.3 north wall, camera at +z.
## The camera clamp (church_level._clamp_church_camera) uses west_end()/east_end_pt(): as long as a
## frame-edge ray meets a raked wall inside its far end, the wall hides everything beyond it.

const SPLAY := 0.72            # rad the west wall is raked toward the camera
const WEST_LEN := 15.0         # along the raked wall, from the north-west corner
const PORTAL_AT := 2.4         # portal centre, metres along the raked wall from the corner
const E_HINGE := Vector3(35.0, 0.18, -4.3)   # north-east corner (sanctuary floor level)
const E_SPLAY := 0.95          # rad the chancel-arch wall is raked toward the camera
const E_LEN := 13.0
const ARCH_Z := 2.7            # arch centre, metres along the raked east wall
const ARCH_R := 1.7            # intrados radius (opening 3.4 m)
const IMPOST := 3.1            # springing height above the sanctuary floor
const APSE_R := 1.82
const WALL_T := 0.9


## World-space far ends (nave faces) of the two raked walls, for the camera clamp.
static func west_end() -> Vector3:
	return Vector3(-sin(SPLAY) * WEST_LEN, 0.0, -4.3 + cos(SPLAY) * WEST_LEN)


static func east_end_pt() -> Vector3:
	return E_HINGE + Vector3(sin(E_SPLAY) * E_LEN, 0.0, cos(E_SPLAY) * E_LEN)


## Builds the west front; returns the WestDoor node (drama contract: child 0 is not a mesh,
## mesh children after it become the falling Leaf; local +Z points into the nave).
static func west_front(L: Node, root: Node3D, stone: Material, stone_dk: Material, _wood: Material, iron: Material) -> Node3D:
	var wf := Node3D.new()
	wf.name = "WestFront"
	wf.position = Vector3(0, 0, -4.3)
	wf.rotation.y = -SPLAY            # local +Z runs along the wall toward the camera; local +X = into the nave
	root.add_child(wf)
	var t := WALL_T
	var half_w := 1.0                 # inner door opening: 2.0 x 2.8 under a flat rear-arch lintel
	var door_h := 2.8
	var a := PORTAL_AT - half_w
	var b := PORTAL_AT + half_w
	var top := 11.2
	# wall pieces around the opening (inner half), footed below the floor (no slit under the wall)
	# and run 0.5 m back into the north wall so the corner is closed
	L._box(wf, Vector3(t, top + 0.4, a + 0.5), Vector3(-t * 0.5, (top - 0.4) * 0.5, (a - 0.5) * 0.5), stone, true)
	L._box(wf, Vector3(t, top + 0.4, WEST_LEN - b), Vector3(-t * 0.5, (top - 0.4) * 0.5, (b + WEST_LEN) * 0.5), stone, true)
	L._box(wf, Vector3(t * 0.45, top - door_h, 2.0 * half_w), Vector3(-t * 0.225, (top + door_h) * 0.5, PORTAL_AT), stone)
	# ... and the outer half, cut to the portal's own 2.62 x 3.8 opening
	L._box(wf, Vector3(t * 0.55, top - 3.8, 2.0 * half_w), Vector3(-t * 0.725, (top + 3.8) * 0.5, PORTAL_AT), stone)
	# stone dado and the nave's painted bands carried round from the north wall (not across the door)
	var red: Material = L._m(Color(0.58, 0.16, 0.12))
	var gold: Material = L._gold()
	for seg in [Vector2(-0.3, a - 0.2), Vector2(b + 0.2, WEST_LEN)]:
		var ln: float = seg.y - seg.x
		var mid: float = (seg.x + seg.y) * 0.5
		L._box(wf, Vector3(0.12, 1.1, ln), Vector3(0.06, 0.55, mid), stone_dk)
		L._box(wf, Vector3(0.05, 0.14, ln), Vector3(0.03, 1.18, mid), red)
		L._box(wf, Vector3(0.05, 0.05, ln), Vector3(0.04, 1.28, mid), gold)
	for seg in [Vector2(-0.3, a - 1.6), Vector2(b + 1.6, WEST_LEN)]:   # upper band, clear of the relieving arch
		var ln2: float = seg.y - seg.x
		var mid2: float = (seg.x + seg.y) * 0.5
		L._box(wf, Vector3(0.05, 0.1, ln2), Vector3(0.03, 3.6, mid2), red)
		L._box(wf, Vector3(0.05, 0.04, ln2), Vector3(0.04, 3.68, mid2), L._m(Color(0.72, 0.52, 0.22)))
	# corner pilaster where the west front meets the north wall (the end reads as its own plane)
	L._box(wf, Vector3(0.36, 8.4, 0.7), Vector3(0.18, 4.2, 0.15), stone_dk)
	# rear-arch: a flat stone lintel with relieving voussoirs over it, jamb reveals
	L._box(wf, Vector3(0.5, 0.36, 2.0 * half_w + 0.5), Vector3(0.05, door_h + 0.18, PORTAL_AT), stone_dk)
	for k in 7:
		var ang := PI * (0.12 + 0.76 * k / 6.0)
		var v: MeshInstance3D = L._box(wf, Vector3(0.14, 0.42, 0.32), Vector3(0.02, door_h + 0.36 + sin(ang) * 0.75, PORTAL_AT + cos(ang) * 1.35), stone_dk if k % 2 == 0 else stone)
		v.rotation.x = -(ang - PI * 0.5)
	for side in [-1.0, 1.0]:
		L._box(wf, Vector3(0.16, door_h + 0.36, 0.2), Vector3(0.02, (door_h + 0.36) * 0.5, PORTAL_AT + side * (half_w + 0.1)), stone_dk)
	# moonlit oculus over the portal: stone ring, cool glass with lead cames, a soft cool spot
	var oc_y := 4.55
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.36
	tor.outer_radius = 0.56
	ring.mesh = tor
	ring.material_override = stone_dk
	ring.rotation.z = PI * 0.5
	ring.position = Vector3(0.04, oc_y, PORTAL_AT)
	wf.add_child(ring)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.32, 0.4, 0.62)
	glass.emission_enabled = true
	glass.emission = Color(0.46, 0.56, 0.86)
	glass.emission_energy_multiplier = 0.7
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.4
	dm.bottom_radius = 0.4
	dm.height = 0.04
	disc.mesh = dm
	disc.material_override = glass
	disc.rotation.z = PI * 0.5
	disc.position = Vector3(0.02, oc_y, PORTAL_AT)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.name = "Oculus"
	wf.add_child(disc)
	for k in 4:   # lead cames
		var cm: MeshInstance3D = L._box(wf, Vector3(0.03, 0.8, 0.03), Vector3(0.05, oc_y, PORTAL_AT), iron)
		cm.rotation.x = PI * 0.25 * k
	var moon := SpotLight3D.new()
	moon.name = "OculusMoon"
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 0.8
	moon.spot_range = 9.0
	moon.spot_angle = 18.0
	moon.spot_angle_attenuation = 1.6
	moon.shadow_enabled = false
	moon.position = Vector3(0.3, oc_y, PORTAL_AT)
	moon.rotation = Vector3(0, -PI * 0.5, 0)        # spot looks along local +X (into the nave) ...
	moon.rotate_object_local(Vector3.RIGHT, -0.55)  # ... and down onto the floor
	wf.add_child(moon)
	# the watchman's lantern by the door: wrought-iron wall bracket, the env lamp on a short chain
	var lz := b + 0.75
	L._box(wf, Vector3(0.05, 0.26, 0.18), Vector3(0.03, 2.95, lz), iron)                   # wall plate
	L._box(wf, Vector3(0.55, 0.045, 0.045), Vector3(0.3, 3.05, lz), iron)                  # arm
	var stt: MeshInstance3D = L._box(wf, Vector3(0.4, 0.03, 0.03), Vector3(0.18, 2.88, lz), iron)
	stt.rotation.z = 0.75                                                                    # strut
	var lamp := Node3D.new()
	lamp.name = "DoorLamp"
	lamp.position = Vector3(0.52, 2.35, lz)
	wf.add_child(lamp)
	if EnvProps.hang("church_lamp", lamp, Vector3.ZERO, 3.03 - 2.35) == null:
		L._cyl(lamp, 0.09, 0.22, Vector3(0, 0.11, 0), L._m(Color(0.7, 0.55, 0.32), 0.2, Color(1.0, 0.6, 0.25), 0.9), 0.04)
	var lf := ChurchFlame.make(lamp, Vector3(0, 0.12, 0), "lamp", 0.85, 4.2)
	lf.light.light_color = Color(1.0, 0.62, 0.32)
	L.flames.append(lf)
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
	var oak: Material = L._m(Color(0.42, 0.27, 0.15))
	var oak_dk: Material = L._m(Color(0.26, 0.16, 0.09))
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


## Builds the raked chancel-arch wall, the apse, its half-dome and Our Lady painted on the curved
## wall. Local frame of "Apse": origin at the north-east corner, +Z along the wall toward the
## camera, +X away from the nave (into the apse); the nave face of the wall is x = 0.
static func east_end(L: Node, root: Node3D, stone: Material, stone_dk: Material, plaster: Material, fresco: Texture2D, dome_tex: Texture2D) -> void:
	var e := Node3D.new()
	e.name = "Apse"
	e.position = E_HINGE
	e.rotation.y = E_SPLAY
	root.add_child(e)
	var t := WALL_T
	var top := 11.0
	var z0 := ARCH_Z - ARCH_R
	var z1 := ARCH_Z + ARCH_R
	# the wall: two full-height piers either side of the opening (footed below the floor) and the
	# plastered spandrel over the arch up to the roof
	L._box(e, Vector3(t, top + 0.5, z0 + 0.5), Vector3(t * 0.5, (top - 0.5) * 0.5, (z0 - 0.5) * 0.5), stone, true)
	L._box(e, Vector3(t, top + 0.5, E_LEN - z1), Vector3(t * 0.5, (top - 0.5) * 0.5, (z1 + E_LEN) * 0.5), stone, true)
	e.add_child(_spandrel(Vector3(t * 0.5, IMPOST, ARCH_Z), ARCH_R, z0, z1, top, t, plaster))
	# solid voussoir ring (13 stones, alternating tones, radial joints), slightly proud of both faces
	e.add_child(_arch_ring(Vector3(t * 0.5, IMPOST, ARCH_Z), ARCH_R, ARCH_R + 0.5, t + 0.12, 13, stone, stone_dk))
	# moulded imposts and a plain plinth at each jamb
	for zz in [z0 - 0.15, z1 + 0.15]:
		L._box(e, Vector3(t + 0.24, 0.2, 0.6), Vector3(t * 0.5, IMPOST - 0.1, zz), stone_dk)
		L._box(e, Vector3(t + 0.16, 0.3, 0.5), Vector3(t * 0.5, 0.15, zz + (0.05 if zz < ARCH_Z else -0.05)), stone_dk)
	# dado and painted bands on the nave face (not across the opening)
	var red: Material = L._m(Color(0.58, 0.16, 0.12))
	var gold: Material = L._gold()
	for seg in [Vector2(-0.3, z0 - 0.45), Vector2(z1 + 0.45, E_LEN)]:
		var ln: float = seg.y - seg.x
		var mid: float = (seg.x + seg.y) * 0.5
		L._box(e, Vector3(0.12, 0.92, ln), Vector3(-0.06, 0.46, mid), stone_dk)
		L._box(e, Vector3(0.05, 0.14, ln), Vector3(-0.03, 1.0, mid), red)
		L._box(e, Vector3(0.05, 0.05, ln), Vector3(-0.04, 1.1, mid), gold)
	# corner pilaster at the north-east corner
	L._box(e, Vector3(0.36, 8.4, 0.7), Vector3(-0.18, 4.2, 0.15), stone_dk)
	# --- the apse: curved wall (dado, painted wall), ochre bands, half-dome, masonry skin
	var c := Vector3(t, 0.0, ARCH_Z)
	var r := APSE_R
	var a0 := -PI * 0.5
	var a1 := PI * 0.5
	var ochre: Material = L._m(Color(0.72, 0.52, 0.22))
	e.add_child(_ring(c, r, a0, a1, -0.1, 0.95, L._m(Color(0.56, 0.25, 0.17)), 28))
	e.add_child(_ring(c, r, a0, a1, 0.95, IMPOST, plaster, 28))
	e.add_child(_ring(c, r - 0.02, a0, a1, 0.93, 1.0, ochre, 28))
	e.add_child(_ring(c, r - 0.02, a0, a1, IMPOST - 0.06, IMPOST + 0.02, ochre, 28))
	e.add_child(_ring(c, r + 0.6, a0, a1, -0.3, IMPOST + 0.4, stone_dk, 28, true))
	# Our Lady enthroned with two angels, painted ON the curved wall (fresco, no frame): the lunette
	# runs round 120 degrees of the curve, centred on the gameplay camera's line of sight
	if fresco:
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = fresco
		fm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		fm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		fm.emission_enabled = true
		fm.emission_texture = fresco
		fm.emission_energy_multiplier = 0.12
		var f := _ring(c, r - 0.03, deg_to_rad(-75.0), deg_to_rad(45.0), 1.02, IMPOST - 0.07, fm, 32, false, Vector2(1.0, 0.0))
		f.name = "ApseFresco"
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.add_child(f)
	var dmat: Material
	if dome_tex:
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = dome_tex
		sm.uv1_scale = Vector3(3.0, 1.5, 1)
		sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		sm.emission_enabled = true
		sm.emission_texture = dome_tex
		sm.emission_energy_multiplier = 0.12
		dmat = sm
	else:
		dmat = L._m(Color(0.12, 0.16, 0.36))
	var dome := _dome(c + Vector3(0, IMPOST, 0), r, a0, a1, dmat)
	dome.name = "HalfDome"
	e.add_child(dome)
	e.add_child(_dome(c + Vector3(0, IMPOST, 0), r + 0.6, a0, a1, stone_dk, true))
	# a lamp before Our Lady, hung on a short chain from the half-dome above her halo (never floating,
	# never across her face)
	var lamp := Node3D.new()
	lamp.name = "ApseLamp"
	var lp := Vector3(t + 0.55, IMPOST + 0.12, ARCH_Z - 0.2)
	lamp.position = lp
	e.add_child(lamp)
	var hd := Vector2(lp.x - c.x, lp.z - c.z).length()
	var dome_y := IMPOST + sqrt(maxf(r * r - hd * hd, 0.0)) - 0.02
	if EnvProps.hang("church_lamp", lamp, Vector3.ZERO, dome_y - lp.y) == null:
		L._cyl(lamp, 0.09, 0.22, Vector3(0, 0.11, 0), L._m(Color(0.7, 0.55, 0.32), 0.2, Color(1.0, 0.6, 0.25), 0.9), 0.04)
	var lf := ChurchFlame.make(lamp, Vector3(0, 0.12, 0), "lamp", 1.1, 4.2)
	lf.light.light_color = Color(1.0, 0.64, 0.36)
	L.flames.append(lf)
	# the clergy's stone bench (synthronon) running round the foot of the apse wall: no dark void
	# under Our Lady, and the apse reads as a room, not a niche
	for k in 12:
		var ang := lerpf(a0 + 0.08, a1 - 0.08, (k + 0.5) / 12.0)
		var seat: MeshInstance3D = L._box(e, Vector3(0.42, 0.44, 2.0 * PI * (r - 0.21) / 24.0 + 0.03), c + Vector3(cos(ang) * (r - 0.21), 0.22, sin(ang) * (r - 0.21)), stone)
		seat.rotation.y = -ang
	var glow := OmniLight3D.new()
	glow.name = "ApseFill"
	glow.light_color = Color(1.0, 0.66, 0.4)
	glow.light_energy = 0.35
	glow.omni_range = 3.2
	glow.shadow_enabled = false
	glow.position = c + Vector3(0.2, 0.9, 0)
	e.add_child(glow)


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
