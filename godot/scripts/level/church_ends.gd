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

const StyleWorld := preload("res://scripts/world/style_world.gd")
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
const PIAZZA_Y := -2.0     # the piazza lies 2 m below the church's parvis (see _piazza)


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
	for seg in [Vector2(-0.3, a - 0.72), Vector2(b + 0.72, WEST_LEN)]:   # (clear of the jamb orders)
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
	# v0.6c (Jared: "the front doors don't look like proper doors"): a recessed Romanesque portal on
	# the nave face: stepped jamb orders with a nook colonnette and cushion capital each side, a plain
	# lintel, a plain tympanum with a painted cross, and two clean concentric voussoir rings
	var spring := door_h + 0.3
	L._box(wf, Vector3(0.22, 0.3, 2.0 * half_w + 0.44), Vector3(0.11, door_h + 0.15, PORTAL_AT), stone_dk)   # lintel
	for side in [-1.0, 1.0]:
		L._box(wf, Vector3(0.2, spring, 0.22), Vector3(0.1, spring * 0.5, PORTAL_AT + side * (half_w + 0.11)), stone)          # 1st order
		L._box(wf, Vector3(0.1, spring, 0.3), Vector3(0.05, spring * 0.5, PORTAL_AT + side * (half_w + 0.6)), stone)           # 2nd order
		L._cyl(wf, 0.075, spring - 0.42, Vector3(0.16, 0.24 + (spring - 0.42) * 0.5, PORTAL_AT + side * (half_w + 0.33)), stone_dk)   # colonnette
		L._box(wf, Vector3(0.26, 0.2, 0.26), Vector3(0.16, 0.12, PORTAL_AT + side * (half_w + 0.33)), stone_dk)              # base
		L._box(wf, Vector3(0.26, 0.2, 0.26), Vector3(0.16, spring - 0.08, PORTAL_AT + side * (half_w + 0.33)), stone_dk)     # cushion capital
		L._box(wf, Vector3(0.3, 0.07, 0.95), Vector3(0.15, spring + 0.025, PORTAL_AT + side * (half_w + 0.38)), stone)       # impost
	var tym := _half_disc(half_w + 0.22, 24)
	var tymi := MeshInstance3D.new()
	tymi.name = "Tympanum"
	tymi.mesh = tym
	tymi.material_override = stone
	tymi.position = Vector3(0.06, spring, PORTAL_AT)
	wf.add_child(tymi)
	L._box(wf, Vector3(0.02, 0.62, 0.09), Vector3(0.075, spring + 0.56, PORTAL_AT), red)      # painted cross on the tympanum
	L._box(wf, Vector3(0.02, 0.09, 0.42), Vector3(0.075, spring + 0.66, PORTAL_AT), red)
	_portal_ring(wf, PORTAL_AT, spring, half_w + 0.22, half_w + 0.5, 0.0, 0.22, 13, stone_dk, stone)   # inner order
	_portal_ring(wf, PORTAL_AT, spring, half_w + 0.5, half_w + 0.75, 0.0, 0.12, 17, stone, stone_dk)   # outer order
	# moonlit oculus over the portal: stone ring, cool glass with lead cames, a soft cool spot
	var oc_y := spring + half_w + 1.55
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
	# v0.6c: the night piazza beyond the doors (canon: the west front opens on Piazza Roma with the
	# well): cobbles, house fronts with shutters and a lit window or two, the well, sky and moon
	_piazza(L, wf, t)
	# WestDoor: at the inner face of the opening, +Z into the nave
	var d := Node3D.new()
	d.name = "WestDoor"
	root.add_child(d)
	d.transform = wf.transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.16, 0, PORTAL_AT))
	var anchor := Node3D.new()
	anchor.name = "Anchor"            # child 0: never reparented into the leaf
	d.add_child(anchor)
	# two oak leaves of vertical planks on their own hinge pivots (LeafN/LeafS: church_drama swings
	# them open into the nave when the Count's men break the bar): ledges, iron strap hinges with
	# split ends, studs, a ring pull on a round escutcheon
	# v0.6c-2: plain StandardMaterial oak in three close tones (the painted-world "oak" read pale grey
	# and the near-black alternate planks made the leaves look like a cage); planks butt together
	var oak_tones: Array[Material] = []
	for c in [Color(0.42, 0.28, 0.16), Color(0.37, 0.245, 0.14), Color(0.45, 0.31, 0.18)]:
		var om := StandardMaterial3D.new()
		om.albedo_color = c
		om.roughness = 0.88
		oak_tones.append(om)
	var oak: Material = oak_tones[0]
	var oak_dk: Material = L._m(Color(0.3, 0.19, 0.11))
	var studm: Material = L._m(Color(0.16, 0.16, 0.17), 0.5)
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "LeafS" if side > 0.0 else "LeafN"
		hinge.position = Vector3(side * half_w, 0.0, 0.0)
		d.add_child(hinge)
		var w := half_w - 0.015
		var cx: float = -side * w * 0.5
		var n := 5
		for k in n:
			var pz: float = cx - w * 0.5 + w * (k + 0.5) / n
			L._box(hinge, Vector3(w / n - 0.004, door_h - 0.02, 0.07 + 0.006 * (k % 2)), Vector3(pz, door_h * 0.5, 0.0), oak_tones[(k * 2 + int(side > 0.0)) % 3])
		for k in n:   # the street face: the same planks (a flat board read as a slab when the leaf swings round)
			var pz2: float = cx - w * 0.5 + w * (k + 0.5) / n
			L._box(hinge, Vector3(w / n - 0.004, door_h - 0.02, 0.04 + 0.006 * ((k + 1) % 2)), Vector3(pz2, door_h * 0.5, -0.05), oak_tones[(k + 2) % 3])
		for hy in [0.5, door_h - 0.5]:   # the same strap hinges show on the street face
			L._box(hinge, Vector3(w * 0.88, 0.07, 0.02), Vector3(cx + side * w * 0.06, hy, -0.08), iron)
		for ly in [0.35, door_h * 0.5, door_h - 0.35]:   # ledges (battens) across the inner face
			L._box(hinge, Vector3(w - 0.06, 0.14, 0.035), Vector3(cx, ly, 0.05), oak_dk)
		for hy in [0.5, door_h - 0.5]:
			L._box(hinge, Vector3(w * 0.88, 0.07, 0.02), Vector3(cx + side * w * 0.06, hy + 0.2, 0.075), iron)   # strap hinge
			L._box(hinge, Vector3(0.12, 0.15, 0.02), Vector3(side * -0.04, hy + 0.2, 0.075), iron)                 # hinge knuckle plate
			for sy in [-1.0, 1.0]:                                                                         # split (scrolled) end
				var sp: MeshInstance3D = L._box(hinge, Vector3(0.16, 0.04, 0.02), Vector3(-side * (w * 0.88) + side * 0.02, hy + 0.2 + sy * 0.045, 0.075), iron)
				sp.rotation.z = sy * side * 0.5
			for k in 5:
				L._cyl(hinge, 0.016, 0.02, Vector3(-side * (0.1 + k * w * 0.18), hy + 0.2, 0.09), studm).rotation.x = PI * 0.5
		for r in 3:   # nail heads where the planks are clenched through the ledges
			for k in n:
				L._cyl(hinge, 0.013, 0.018, Vector3(cx - w * 0.5 + w * (k + 0.5) / n, [0.35, door_h * 0.5, door_h - 0.35][r], 0.07), studm).rotation.x = PI * 0.5
		var esc: MeshInstance3D = L._cyl(hinge, 0.07, 0.012, Vector3(-side * (w - 0.16), 1.15, 0.075), iron)
		esc.rotation.x = PI * 0.5
		var pull := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.05
		tm.outer_radius = 0.068
		pull.mesh = tm
		pull.material_override = iron
		pull.position = Vector3(-side * (w - 0.16), 1.06, 0.07)
		hinge.add_child(pull)
	# the drop bar across both leaves in its iron keepers (P6: it splits and is flung against the wall)
	var bar: MeshInstance3D = L._box(d, Vector3(2.0 * half_w + 0.5, 0.14, 0.1), Vector3(0, 1.3, 0.12), oak_dk)
	bar.name = "DoorBar"
	for side in [-1.0, 1.0]:
		L._box(d, Vector3(0.06, 0.2, 0.14), Vector3(side * (half_w + 0.15), 1.3, 0.1), iron).name = "BarKeeper"
	# a thread of cold moonlight under the door
	var spill := OmniLight3D.new()
	spill.light_color = Color(0.6, 0.7, 1.0)
	spill.light_energy = 0.3
	spill.omni_range = 3.0
	spill.position = Vector3(0, 0.4, 0.6)
	d.add_child(spill)
	return d


## v0.6c: a half-disc (tympanum) in the local Y-Z plane facing +X, radius r, flat edge on y = 0.
static func _half_disc(r: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.RIGHT)
	for i in seg:
		var a0 := PI * i / seg
		var a1 := PI * (i + 1) / seg
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(Vector3.ZERO)
		st.set_uv(Vector2(0.5 + 0.5 * cos(a1), 1.0 - sin(a1)))
		st.add_vertex(Vector3(0, sin(a1) * r, cos(a1) * r))
		st.set_uv(Vector2(0.5 + 0.5 * cos(a0), 1.0 - sin(a0)))
		st.add_vertex(Vector3(0, sin(a0) * r, cos(a0) * r))
	return st.commit()


## v0.6c: a semicircular ring of `n` wedge voussoirs (radial joints, alternating tones) in the
## local Y-Z plane about (y = spring, z = cz), from x = x0 to x0 + depth (proud of the wall face).
static func _portal_ring(parent: Node3D, cz: float, spring: float, r_in: float, r_out: float, x0: float, depth: float, n: int, m_a: Material, m_b: Material) -> void:
	var gap := 0.006
	for i in n:
		var a0 := PI * i / n + gap
		var a1 := PI * (i + 1) / n - gap
		var p := PackedVector3Array()
		for ar: Vector2 in [Vector2(a0, r_in), Vector2(a1, r_in), Vector2(a1, r_out), Vector2(a0, r_out)]:
			p.append(Vector3(0, spring + sin(ar.x) * ar.y, cz + cos(ar.x) * ar.y))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var f := Vector3(x0 + depth, 0, 0)
		var bk := Vector3(x0, 0, 0)
		var quads := [
			[p[0] + f, p[1] + f, p[2] + f, p[3] + f],          # face (toward the nave)
			[p[3] + bk, p[2] + bk, p[1] + bk, p[0] + bk],      # back
			[p[1] + bk, p[1] + f, p[0] + f, p[0] + bk],        # intrados
			[p[3] + bk, p[3] + f, p[2] + f, p[2] + bk],        # extrados
			[p[0] + bk, p[0] + f, p[3] + f, p[3] + bk],        # joint
			[p[2] + bk, p[2] + f, p[1] + f, p[1] + bk],        # joint
		]
		for q in quads:
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for j in tri:
					var qv: Vector3 = q[j]
					st.set_uv(Vector2(qv.z, qv.y) * 0.5)
					st.add_vertex(qv)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "Voussoir"
		mi.mesh = st.commit()
		mi.material_override = m_a if i % 2 == 0 else m_b
		parent.add_child(mi)


## v0.6c: the night piazza seen through the west doors (wf-local: -X is outside, +Z along the front).
static func _piazza(L: Node, wf: Node3D, t: float) -> void:
	var pz := Node3D.new()
	pz.name = "PiazzaOutside"
	wf.add_child(pz)
	var cob: Material = StyleWorld.material("piazza_cobble")
	var plas: Material = StyleWorld.material("plaster_house")
	var plas2: ShaderMaterial = StyleWorld.material("plaster_house_ochre")
	plas2.set_shader_parameter("pigment", Color("b39a74"))
	var roof: Material = StyleWorld.material("roof_coppi")
	var wood: Material = StyleWorld.material("wood_shutter")
	var stone: Material = StyleWorld.material("travertine_dressed")
	var flm: ShaderMaterial = StyleWorld.material("church_piazza_floor")   # same as the nave floor (church_level)
	flm.set_shader_parameter("pigment", Color("a07e60"))
	L._box(pz, Vector3(t + 9.0, 0.4, 26.0), Vector3((9.0 - t) * 0.5, -0.2, 9.0), flm, true)   # nave floor wedge inside the raked front
	# v0.6d-2: the church stands on a raised sagrato; three broad steps go DOWN 2 m to the piazza.
	# The gameplay eye is about level with the door head, so only a square lying below the parvis
	# leaves the night sky (and the moon) showing over the far roofs through the door slot.
	L._box(pz, Vector3(3.0, 0.2, 60.0), Vector3(-t - 1.5, -0.094, PORTAL_AT), cob, true)      # the parvis (sagrato)
	for k in 3:
		var top := -0.5 * (k + 1)
		L._box(pz, Vector3(0.5, top + 2.15, 60.0), Vector3(-t - 3.25 - 0.5 * k, (top - 2.15) * 0.5, PORTAL_AT), stone)
	L._box(pz, Vector3(40.0, 0.2, 80.0), Vector3(-t - 4.5 - 20.0, PIAZZA_Y - 0.1, PORTAL_AT), cob, true)   # the piazza
	L._box(pz, Vector3(1.4, 0.16, 3.2), Vector3(-t - 0.7, 0.08, PORTAL_AT), stone, true)      # the church step
	# v0.6d (coordinator: through the open doors the outside read as dark stone / void): the vista is
	# composed ALONG THE SIGHTLINE from the gameplay camera through the door (cam ~(3.98, 1.12, 9.15)
	# world at u 2.5), so the slot always frames, near to far: lit cobbles, the well, a row of house
	# fronts with one warm lit window, and over their roofline the night sky with the moon placed
	# inside the slot. slot_y(r, f) = the world height seen at fraction f of the 2.8 m door opening,
	# r metres beyond the door.
	var cam_l: Vector3 = wf.transform.affine_inverse() * Vector3(3.98, 1.12, 9.15)
	var door_l := Vector3(-t * 0.5, 0.0, PORTAL_AT)
	var dir := door_l - cam_l
	dir.y = 0.0
	var dh := maxf(dir.length(), 2.0)
	dir = dir.normalized()
	if dir.x > -0.35:   # never let the vista run along the wall
		dir = Vector3(-0.35, 0.0, signf(dir.z) * sqrt(1.0 - 0.35 * 0.35))
	var side := dir.cross(Vector3.UP).normalized()
	var eye_y := 1.12
	var slot_y := func(r: float, f: float) -> float:
		return eye_y + (f * 2.8 - eye_y) * (dh + r) / dh
	var at := func(r: float, lat: float, y: float) -> Vector3:
		return door_l + dir * r + side * lat + Vector3.UP * y
	# box basis: local +X back toward the church, +Z across the view
	var bx := -dir
	var bf := Basis(bx, Vector3.UP, bx.cross(Vector3.UP))
	var ob := func(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
		var mi: MeshInstance3D = L._box(pz, size, pos, mat)
		mi.basis = bf
		return mi
	# house fronts across the square: 20 m away, low, so their roofline sits at about 60% of the
	# slot and the night sky shows above (c7_d1: at 10 m the fronts filled the slot and read as a wall)
	var hr := 18.0
	var lit_m: Material = L._m(Color(0.98, 0.66, 0.32), 1.0, Color(1.0, 0.58, 0.24), 1.1)
	var dark_m: Material = L._m(Color(0.05, 0.045, 0.05))
	var lit_pos := Vector3.ZERO
	var fronts := [[-9.0, 5.0, 3.9, plas2], [-3.7, 5.2, 3.5, plas], [1.6, 5.0, 4.1, plas2], [6.8, 5.2, 3.6, plas], [12.0, 5.0, 4.0, plas2]]
	for h in fronts:
		var lat: float = h[0]
		var hw: float = h[1]
		var hh: float = h[2]
		var mat: Material = h[3]
		ob.call(Vector3(1.0, hh, hw), at.call(hr, lat, PIAZZA_Y + hh * 0.5), mat).name = "PiazzaHouse"
		var eave: MeshInstance3D = ob.call(Vector3(1.9, 0.14, hw + 0.3), at.call(hr - 0.2, lat, PIAZZA_Y + hh + 0.3), roof)
		eave.basis = bf * Basis(Vector3.FORWARD, 0.32)
		ob.call(Vector3(0.12, 2.1, 1.1), at.call(hr - 0.52, lat - hw * 0.22, PIAZZA_Y + 1.05), wood)    # door
		ob.call(Vector3(0.16, 0.18, 1.4), at.call(hr - 0.55, lat - hw * 0.22, PIAZZA_Y + 2.2), stone)   # lintel
		var wy := PIAZZA_Y + minf(hh - 1.1, 2.3)
		for wzk in [-0.2, 0.24]:
			var wl_lat: float = lat + wzk * hw
			var lit: bool = absf(lat - 1.6) < 0.1 and wzk < 0.0
			var win: MeshInstance3D = ob.call(Vector3(0.1, 1.0, 0.6), at.call(hr - 0.5, wl_lat, wy), lit_m if lit else dark_m)
			if lit:
				win.name = "PiazzaLitWindow"
				lit_pos = at.call(hr - 0.5, wl_lat, wy)
			for s in [-1.0, 1.0]:   # shutters folded back
				ob.call(Vector3(0.06, 1.0, 0.3), at.call(hr - 0.56, wl_lat + s * 0.46, wy), wood)
			ob.call(Vector3(0.2, 0.08, 0.8), at.call(hr - 0.55, wl_lat, wy - 0.55), stone)   # sill
	# the well (vera da pozzo) on the square, in the middle distance of the slot
	var wl: Vector3 = at.call(8.0, 0.4, PIAZZA_Y)
	L._cyl(pz, 0.75, 0.85, wl + Vector3(0, 0.425, 0), stone).name = "PiazzaWell"
	L._cyl(pz, 0.55, 0.05, wl + Vector3(0, 0.86, 0), L._m(Color(0.02, 0.02, 0.03)))
	var irn: Material = L._m(Color(0.15, 0.15, 0.16), 0.6)
	for s in [-1.0, 1.0]:
		L._box(pz, Vector3(0.06, 1.5, 0.06), wl + side * s * 0.62 + Vector3(0, 1.6, 0), irn)
	ob.call(Vector3(0.06, 0.06, 1.3), wl + Vector3(0, 2.35, 0), irn)
	var pul: MeshInstance3D = L._cyl(pz, 0.12, 0.06, wl + Vector3(0, 2.2, 0), L._m(Color(0.3, 0.2, 0.12)))
	pul.basis = bf * Basis(Vector3.RIGHT, PI * 0.5)
	# sky card behind the roofs: night blue, paler toward the horizon, stars, and the moon in the slot
	var sr := 34.0
	for band in [[PIAZZA_Y, 6.0, Color(0.13, 0.17, 0.32)], [6.0, 11.0, Color(0.08, 0.11, 0.23)], [11.0, 40.0, Color(0.04, 0.06, 0.15)]]:
		var skm := StandardMaterial3D.new()
		skm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skm.albedo_color = band[2]
		var y0: float = band[0]
		var y1: float = band[1]
		ob.call(Vector3(0.1, y1 - y0, 90.0), at.call(sr, 0.0, (y0 + y1) * 0.5), skm).name = "NightSky"
	var moonm := StandardMaterial3D.new()
	moonm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moonm.albedo_color = Color(0.93, 0.94, 0.98)
	var moon_y := 4.6   # clear of the roofline (~2 m at 18 m), well under the door-head sightline from eye 1.1 m
	var moon_lat := 0.3 * (dh + sr) / dh
	var mn: MeshInstance3D = L._cyl(pz, 1.5, 0.05, at.call(sr - 0.2, moon_lat, moon_y), moonm)
	mn.name = "PiazzaMoonDisc"
	mn.basis = bf * Basis(Vector3.FORWARD, PI * 0.5)
	var halm := StandardMaterial3D.new()
	halm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halm.albedo_color = Color(0.55, 0.62, 0.85, 0.22)
	var hal: MeshInstance3D = L._cyl(pz, 3.4, 0.02, at.call(sr - 0.15, moon_lat, moon_y), halm)
	hal.basis = mn.basis
	var starm := StandardMaterial3D.new()
	starm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	starm.albedo_color = Color(0.7, 0.75, 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1295
	for k in 90:
		ob.call(Vector3(0.06, 0.12, 0.12), at.call(sr - 0.1, rng.randf_range(-40.0, 40.0), rng.randf_range(2.2, 34.0)), starm)
	# moonlight over the square (cool, from high behind the church), and a warm spill from the lit window
	var ml := SpotLight3D.new()
	ml.name = "PiazzaMoon"
	ml.light_color = Color(0.55, 0.65, 1.0)
	ml.light_energy = 2.2
	ml.spot_range = 45.0
	ml.spot_angle = 45.0
	ml.shadow_enabled = false
	var mlp: Vector3 = at.call(-1.0, 1.0, 16.0)
	ml.transform = Transform3D(Basis.looking_at(at.call(13.0, 0.0, PIAZZA_Y) - mlp, Vector3.UP), mlp)
	pz.add_child(ml)
	var wlit := OmniLight3D.new()
	wlit.name = "PiazzaWindowLight"
	wlit.light_color = Color(1.0, 0.6, 0.3)
	wlit.light_energy = 1.4
	wlit.omni_range = 6.0
	wlit.shadow_enabled = false
	wlit.position = (lit_pos - dir * 1.2) if lit_pos != Vector3.ZERO else at.call(hr - 1.2, 0.0, PIAZZA_Y + 2.0)
	pz.add_child(wlit)
	# cool moon fill on the stretch of square, well and house fronts the slot actually frames
	var mfill := OmniLight3D.new()
	mfill.name = "PiazzaMoonFill"
	mfill.light_color = Color(0.5, 0.6, 0.95)
	mfill.light_energy = 1.5
	mfill.omni_range = 14.0
	mfill.shadow_enabled = false
	mfill.position = at.call(9.0, 0.0, PIAZZA_Y + 4.5)
	pz.add_child(mfill)
	var ffill := OmniLight3D.new()   # cool moonlight on the far house fronts
	ffill.name = "PiazzaFrontsFill"
	ffill.light_color = Color(0.5, 0.6, 0.95)
	ffill.light_energy = 1.1
	ffill.omni_range = 12.0
	ffill.shadow_enabled = false
	ffill.position = at.call(hr - 6.0, 0.0, PIAZZA_Y + 5.0)
	pz.add_child(ffill)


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
	for seg in [Vector2(-0.3, z0 - 0.45), Vector2(z1 + 0.45, SACRISTY_AT - 0.72), Vector2(SACRISTY_AT + 0.72, E_LEN)]:   # (not across the sacristy door)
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
	# Our Lady enthroned with two angels, painted in the CONCH (half-dome) over the altar, as in the
	# Italian apses (v0.6b: on the curved wall the altar's dossal hid her). The lunette painting is
	# projected onto the quarter-sphere from the gameplay eye, so from the nave it reads flat and
	# undistorted, its arched border following the conch; outside the lunette the starry dome shows.
	if fresco:
		var f := _conch_fresco(c, r - 0.03, fresco)
		f.name = "ApseFresco"
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.add_child(f)
	# the curved wall below the conch, behind the altar: a painted hanging (velum) over the dado
	e.add_child(_ring(c, r - 0.025, deg_to_rad(-80.0), deg_to_rad(80.0), 1.0, 2.35, L._m(Color(0.40, 0.13, 0.10)), 28))
	e.add_child(_ring(c, r - 0.03, deg_to_rad(-80.0), deg_to_rad(80.0), 2.3, 2.38, ochre, 28))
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
	# no lamp hangs in the apse any more (its chain would cross Our Lady in the conch): the altar's
	# candles and a soft, shadowless warm uplight from the mensa light her (night vigil, not orange)
	var up := OmniLight3D.new()
	up.name = "ConchGlow"
	up.light_color = Color(1.0, 0.70, 0.45)
	up.light_energy = 0.55
	up.omni_range = 3.4
	up.omni_attenuation = 1.4
	up.shadow_enabled = false
	up.position = Vector3(t + 0.2, 2.6, ARCH_Z)
	e.add_child(up)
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
	# --- the altar's footpace: two low stone steps in the mouth of the arch (the altar itself,
	# its dossal and candles are placed by church_level through altar_xform())
	L._box(e, Vector3(2.25, 0.12, 2.9), Vector3(-0.125, 0.06, ARCH_Z), stone_dk, true)
	L._box(e, Vector3(1.85, 0.12, 2.6), Vector3(0.075, 0.18, ARCH_Z), stone, true)
	# upper painted band carried along both piers (clear of the voussoirs)
	for seg in [Vector2(-0.3, z0 - 0.75), Vector2(z1 + 0.75, E_LEN)]:
		var ln3: float = seg.y - seg.x
		var mid3: float = (seg.x + seg.y) * 0.5
		L._box(e, Vector3(0.05, 0.1, ln3), Vector3(-0.03, 3.6, mid3), red)
		L._box(e, Vector3(0.05, 0.04, ln3), Vector3(-0.04, 3.68, mid3), ochre)
	_sacristy_door(L, e, stone, stone_dk, red, gold)


## The sacristy door in the near pier of the chancel-arch wall (Anselm's way to the sacristy): stone
## jambs and lintel proud of the wall so the oak leaf sits in a real reveal, iron strap hinges and a
## ring, a painted consecration cross above, and a candle on a wall bracket lighting it.
const SACRISTY_AT := 5.75   # metres along the raked east wall
static func _sacristy_door(L: Node, e: Node3D, stone: Material, stone_dk: Material, red: Material, gold: Material) -> void:
	var s := SACRISTY_AT
	var w := 1.0
	var h := 2.15
	var oak := StandardMaterial3D.new()
	oak.albedo_color = Color(0.38, 0.25, 0.15)
	oak.roughness = 0.9
	var oak_dk := StandardMaterial3D.new()
	oak_dk.albedo_color = Color(0.31, 0.2, 0.12)
	oak_dk.roughness = 0.9
	var iron: Material = L._m(Color(0.16, 0.15, 0.16), 0.55)
	# dark reveal behind the leaf, then the planks (alternating tone, slight relief)
	L._box(e, Vector3(0.03, h, w), Vector3(-0.015, h * 0.5 + 0.12, s), L._m(Color(0.05, 0.04, 0.035)))
	# the leaf hangs on its west jamb (pivot node SacristyLeaf: church_drama swings it open inward
	# when Anselm goes through); planks alternate tone with a slight relief
	var hz := s - w * 0.5
	var leaf := Node3D.new()
	leaf.name = "SacristyLeaf"
	leaf.position = Vector3(-0.02, 0.0, hz)
	e.add_child(leaf)
	var n := 5
	for k in n:
		var pz := w * (k + 0.5) / n
		L._box(leaf, Vector3(0.05, h - 0.04, w / n - 0.012), Vector3(-0.025, h * 0.5 + 0.12, pz), oak if k % 2 == 0 else oak_dk)
	for hy in [0.55, 1.75]:   # strap hinges with split ends, on the hinge (west) side
		L._box(leaf, Vector3(0.02, 0.07, w * 0.82), Vector3(-0.06, 0.12 + hy, w * 0.57), iron)
		L._cyl(leaf, 0.03, 0.09, Vector3(-0.06, 0.12 + hy, w * 0.03), iron)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.045
	tm.outer_radius = 0.065
	ring.mesh = tm
	ring.material_override = iron
	ring.rotation.z = PI * 0.5
	ring.position = Vector3(-0.07, 1.08, w * 0.86)
	leaf.add_child(ring)
	# stone frame: jambs, lintel and a sill step, proud of the wall face
	for side in [-1.0, 1.0]:
		L._box(e, Vector3(0.16, h + 0.12, 0.2), Vector3(-0.08, (h + 0.12) * 0.5, s + side * (w * 0.5 + 0.1)), stone_dk)
	L._box(e, Vector3(0.18, 0.26, w + 0.6), Vector3(-0.09, h + 0.12 + 0.13, s), stone_dk)
	L._box(e, Vector3(0.36, 0.03, w + 0.3), Vector3(-0.18, 0.015, s), stone, true)   # worn sill, flush enough to walk over
	# consecration cross: a red roundel with a gilt cross, painted on the wall over the door
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.2
	dm.bottom_radius = 0.2
	dm.height = 0.012
	disc.mesh = dm
	disc.material_override = red
	disc.rotation.z = PI * 0.5
	disc.position = Vector3(-0.01, h + 0.85, s)
	e.add_child(disc)
	L._box(e, Vector3(0.012, 0.28, 0.06), Vector3(-0.02, h + 0.85, s), gold)
	L._box(e, Vector3(0.012, 0.06, 0.28), Vector3(-0.02, h + 0.85, s), gold)
	# wrought-iron wall bracket with one candle, on the camera side of the door
	var bz := s + w * 0.5 + 0.75
	L._box(e, Vector3(0.04, 0.22, 0.12), Vector3(-0.02, 2.05, bz), iron)        # wall plate
	L._box(e, Vector3(0.3, 0.03, 0.03), Vector3(-0.17, 2.02, bz), iron)         # arm
	L._cyl(e, 0.07, 0.02, Vector3(-0.32, 2.04, bz), iron)                       # drip pan
	L._cyl(e, 0.022, 0.2, Vector3(-0.32, 2.15, bz), L._m(Color(0.92, 0.86, 0.70)))   # beeswax candle
	var fl := ChurchFlame.make(e, Vector3(-0.32, 2.27, bz), "candle", 0.85, 4.0)
	L.flames.append(fl)


## (u, lat) of a spot on the sacristy door's axis, `out` metres out from the wall face into the
## church (negative = through the door, inside the sacristy). The rail is the world x axis.
static func sacristy_ul(out: float) -> Vector2:
	var wall := Transform3D(Basis(Vector3.UP, E_SPLAY), E_HINGE)
	var p: Vector3 = wall * Vector3(-out, 0.0, SACRISTY_AT)
	return Vector2(p.x, p.z)


## World transform of the altar: centred in the mouth of the chancel arch on its two-step footpace,
## its front (+Z local) facing down the arch axis into the nave.
static func altar_xform() -> Transform3D:
	var wall := Transform3D(Basis(Vector3.UP, E_SPLAY), E_HINGE)
	var at: Vector3 = wall * Vector3(0.3, 0.24, ARCH_Z)
	return Transform3D(Basis(Vector3.UP, E_SPLAY - PI * 0.5), at)


## The conch painting: the quarter-sphere over the apse, UV-mapped by projecting from the gameplay
## eye onto a plane facing it, so the lunette reads undistorted; fragments outside it are discarded.
const CONCH_EYE := Vector3(35.3, 1.3, 9.15)   # the camera with Elias at the east bound (u_max)
static func _conch_fresco(c: Vector3, r: float, tex: Texture2D) -> MeshInstance3D:
	var wall := Transform3D(Basis(Vector3.UP, E_SPLAY), E_HINGE)
	var cc := c + Vector3(0, IMPOST, 0)
	var q: Vector3 = wall * cc
	var nrm := Vector3(q.x - CONCH_EYE.x, 0.0, q.z - CONCH_EYE.z).normalized()
	var right := nrm.cross(Vector3.UP).normalized() * -1.0
	if right.x < 0.0:
		right = -right
	var hgt := 2.0 * ARCH_R * float(tex.get_height()) / float(tex.get_width())
	var wid := 2.0 * ARCH_R   # as wide as the arch opening: the angels are never cut by the jambs
	var proj := func(v: Vector3) -> Vector3:
		var ray: Vector3 = wall * v - CONCH_EYE
		return CONCH_EYE + ray * ((q - CONCH_EYE).dot(nrm) / maxf(ray.dot(nrm), 0.001))
	# the painting's foot sits on the springing where the eye sees it lowest (the back of the conch),
	# so no strip of bare dome shows under it; above the lunette the starry conch carries on
	var foot := INF
	for i in 41:
		var pp := lerpf(-PI * 0.5, PI * 0.5, i / 40.0)
		foot = minf(foot, (proj.call(cc + Vector3(cos(pp), 0, sin(pp)) * r) as Vector3).y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	var rings := 16
	var P := func(i: int, j: int) -> Array:
		var p := lerpf(-PI * 0.5, PI * 0.5, float(i) / seg)
		var th := PI * 0.5 * float(j) / rings
		var dir := Vector3(cos(th) * cos(p), sin(th), cos(th) * sin(p))
		var v := cc + dir * r
		var hit: Vector3 = proj.call(v)
		var uv := Vector2((hit - q).dot(right) / wid + 0.5, 1.0 - (hit.y - foot + 0.01) / hgt)
		return [v, uv, dir]
	for i in seg:
		for j in rings:
			var a: Array = P.call(i, j)
			var b: Array = P.call(i, j + 1)
			var cq: Array = P.call(i + 1, j + 1)
			var d: Array = P.call(i + 1, j)
			var nn: Vector3 = -(a[2] + cq[2]).normalized()
			_tri(st, [a[0], b[0], cq[0]], nn, [a[1], b[1], cq[1]])
			_tri(st, [a[0], cq[0], d[0]], nn, [a[1], cq[1], d[1]])
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	if (UV.x < 0.0 || UV.x > 1.0 || UV.y < 0.0 || UV.y > 1.0) { discard; }
	vec3 col = texture(tex, UV).rgb;
	ALBEDO = col;
	EMISSION = col * 0.12;
	ROUGHNESS = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", tex)
	return _commit(st, m)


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
