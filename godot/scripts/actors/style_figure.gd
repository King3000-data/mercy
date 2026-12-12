extends RefCounted
## Round 3 figure styling (Belmont method): a readable painted silhouette for every actor.
##  - ink outline: inverted-hull next pass on the large garment/body surfaces only (cheap),
##  - value design: Elias's cloak and hood go dark so he cuts out of warm stone and pale ground,
##  - posture: a forward lean while running and a lowered guard stance in combat idles,
##  - the manifestation gets its own silhouette: stretched, hunched, horned, clawed, ragged shroud.
const OUTLINE := preload("res://shaders/drawn/drawn_outline.gdshader")   # DRAW-owned, screen-px width
const SKIP := ["eyes", "eyelashes", "eyebrows", "garter", "badge", "paternoster", "stubble", "purse", "cross",
	"teeth", "tongue", "hair", "braid", "plait", "coif_tie", "keepsake"]          # + no ink on hair (BC spec)
## Room palette ink (draw-to-fix-handoff §1): the room's darkest shadow colour x ~0.45.
const INK_CHURCH := Color("#130f18")
const INK_TOWN := Color("#2a2630")   # demo-gaps: was #13161d (near-black, too harsh)

## Ink outline (draw-to-fix-handoff §1, v0.5): an inverted hull in SCREEN pixels (1.2 px at 1080 lines),
## capped at 6 mm world so close-ups never go thick; coloured from the room palette; no ink on hair; on
## skin the hull fades where the surface faces the camera so it never pokes through eye sockets, nostrils
## or mouth. Meshes that carry outline normals in COLOR use them (per-surface material). `width` is kept
## for the old call signature and ignored.
static func outline(root: Node, width := 0.012, colour := INK_TOWN, width_px := 1.2) -> int:
	var base_m := _ink(colour, width_px, false, false)
	var skin_m := _ink(colour, width_px, false, true)
	var n := 0
	for gi in root.find_children("*", "MeshInstance3D", true, false):
		var mi := gi as MeshInstance3D
		if mi.mesh == null:
			continue
		var nm := str(mi.name).to_lower()
		var skip := false
		for s in SKIP:
			if s in nm:
				skip = true
		if skip:
			continue
		for i in mi.mesh.get_surface_count():
			var base := mi.get_surface_override_material(i)
			if base == null:
				base = mi.mesh.surface_get_material(i)
			if base == null or base.next_pass != null:
				continue
			if base is BaseMaterial3D and (base as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var rn := str(base.resource_name).to_lower()
			if rn.begins_with("hair") or "hair" in rn:
				continue
			var skin: bool = rn.begins_with("skin") or "body" in nm or nm.ends_with("base") or "head" in nm or "face" in nm
			var has_col: bool = (mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR) != 0
			if has_col:
				base.next_pass = _ink(colour, width_px, true, skin)
			else:
				base.next_pass = skin_m if skin else base_m
			n += 1
	return n


static func _ink(colour: Color, width_px: float, color_normals: bool, skin: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = OUTLINE
	m.set_shader_parameter("width_px", width_px)
	m.set_shader_parameter("width_world_max", 0.006)
	m.set_shader_parameter("width_world_min", 0.0008)
	m.set_shader_parameter("wobble", 0.2)
	m.set_shader_parameter("ink", colour)
	m.set_shader_parameter("use_color_normals", color_normals)
	if skin:
		m.set_shader_parameter("facing_fade_from", 0.25)
		m.set_shader_parameter("facing_fade_to", 0.55)
	return m

static func dye_elias(root: Node) -> void:
	# Round 3c: deep woad-blue wool cloak and hood (affordable dye in 1300 Tuscany) so the hero's
	# largest mass separates from the warm stone and dusk earth.
	var n := 0
	for gi in root.find_children("*", "MeshInstance3D", true, false):
		var mi := gi as MeshInstance3D
		var nm := str(mi.name).to_lower()
		if not ("cloak" in nm or "hood" in nm or "cape" in nm):
			continue
		var cands: Array = [mi.material_override]
		for i in mi.get_surface_override_material_count():
			cands.append(mi.get_surface_override_material(i))
			if mi.mesh and i < mi.mesh.get_surface_count():
				cands.append(mi.mesh.surface_get_material(i))
		for m in cands:
			var sm := m as ShaderMaterial
			if sm and sm.shader:
				var names: Array = sm.shader.get_shader_uniform_list(true).map(func(u): return u.name)
				for k in ["dye", "albedo_color"]:
					if k in names:
						sm.set_shader_parameter(k, Color(0.22, 0.32, 0.54))
						n += 1
				if "use_albedo_tex" in names:   # flat strong cloak colour (BC read), keep normal/sheen
					sm.set_shader_parameter("use_albedo_tex", false)
			elif m is StandardMaterial3D:
				(m as StandardMaterial3D).albedo_color = Color(0.22, 0.32, 0.54)
				n += 1
	print("STYLE_DYE cloak materials=", n)

## Pitch the figure into its motion: forward lean when running (rad), small crouch in a guard.
static func lean(visual: Node3D, vu: float, facing: float, run_speed: float, guard: bool) -> void:
	if visual == null:
		return
	var target := clampf(absf(vu) / maxf(run_speed, 0.1), 0.0, 1.2) * 0.13
	if guard and absf(vu) < 0.5:
		target = 0.06
	visual.rotation.x = lerpf(visual.rotation.x, target, 0.2)

## Manifestation silhouette: taller and hunched, long arms ending in claws, swept horns,
## a ragged shroud of shadow hanging from the shoulders. Attached to bones, so it animates.
static func demon(visual: CharacterModel, mat: Material) -> void:
	visual.scale = Vector3(1.08, 1.3, 1.08)
	visual.set_meta("hunch", 0.24)   # stooped forward over its claws
	var spine := visual._socket("spine_03", "Spine2")
	var hand_r := visual.hand_r
	var hand_l := visual.hand_l
	if spine:
		var shroud := MeshInstance3D.new()
		shroud.name = "ManifestationShroud"
		shroud.mesh = _shroud()
		shroud.material_override = mat
		spine.add_child(shroud)
		var rest_basis := visual.skel.get_bone_global_rest(spine.bone_idx).basis.orthonormalized().inverse()
		shroud.basis = rest_basis
	var head := visual._socket("head", "Head")
	if head:
		var ember := StandardMaterial3D.new()
		ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ember.albedo_color = Color(1.0, 0.42, 0.12)
		for s in [-1.0, 1.0]:
			var eye := MeshInstance3D.new()
			eye.name = "ManifestationEye"
			var sm := SphereMesh.new()
			sm.radius = 0.022
			sm.height = 0.03
			sm.radial_segments = 8
			sm.rings = 4
			eye.mesh = sm
			eye.material_override = ember
			eye.position = visual.skel.get_bone_global_rest(head.bone_idx).basis.orthonormalized().inverse() * Vector3(s * 0.04, 0.09, 0.1)
			head.add_child(eye)
	for h in [hand_r, hand_l]:
		if h == null:
			continue
		for k in 4:
			var claw := MeshInstance3D.new()
			claw.name = "ManifestationClaw"
			claw.mesh = _spike(0.035, 0.42 + k * 0.04, 0.6)
			claw.material_override = mat
			claw.position = Vector3((k - 1.5) * 0.03, 0.08, 0.02)
			claw.rotation = Vector3(0.25, 0, (k - 1.5) * 0.12)
			h.add_child(claw)

static func _spike(r: float, length: float, curl: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 6
	for j in seg:
		var t0 := float(j) / seg
		var t1 := float(j + 1) / seg
		var c0 := Vector3(0, t0 * length, sin(t0 * 1.6) * curl * length * 0.4)
		var c1 := Vector3(0, t1 * length, sin(t1 * 1.6) * curl * length * 0.4)
		for k in 6:
			var a0 := TAU * k / 6.0
			var a1 := TAU * (k + 1) / 6.0
			var p := [c0 + Vector3(cos(a0), 0, sin(a0)) * r * (1.0 - t0), c0 + Vector3(cos(a1), 0, sin(a1)) * r * (1.0 - t0),
				c1 + Vector3(cos(a1), 0, sin(a1)) * r * (1.0 - t1), c1 + Vector3(cos(a0), 0, sin(a0)) * r * (1.0 - t1)]
			for idx in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(p[idx])
	st.generate_normals()
	return st.commit()

static func _shroud() -> ArrayMesh:
	# a hanging ragged cape: wide at the shoulders, torn into long tongues below the knees
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 6661
	# helper #7 (TOWN-V06 "flat dark-green wing plane at its back"): the old sheet flared 1.05 m
	# out to the sides behind the hunched spine and read edge-on as one flat wing. Now a draped,
	# volumetric mantle: it wraps the shoulders (not only the back), hangs close to the body with
	# deep vertical folds, has a real thickness (outer + inner shell joined at the torn hem), and
	# its tongues trail down and back like smoke, never out sideways.
	var cols := 22
	var rows := 9
	var grid: Array = []
	var inner: Array = []
	var tongues: Array = []
	for i in cols + 1:
		tongues.append(0.85 + 0.5 * r.randf() if i % 2 == 0 else 0.5 + 0.3 * r.randf())
	for i in cols + 1:
		var s := float(i) / cols
		var col: Array = []
		var icol: Array = []
		for j in rows + 1:
			var t := float(j) / rows
			var a := lerpf(-2.2, 2.2, s)                    # round the shoulders to the front edges
			var fold := 0.035 * sin(s * TAU * 4.0) * t      # vertical folds deepen toward the hem
			var rad := lerpf(0.2, 0.36, t) + fold            # hangs close; flares only slightly
			var x := sin(a) * rad * 1.15
			var z := -cos(a) * rad - t * 0.22                # trails behind (smoke drift)
			var yy: float = 0.32 - t * (1.15 * float(tongues[i]) + 0.1)
			col.append(Vector3(x, yy, z))
			icol.append(Vector3(x * 0.9, yy + 0.01, z * 0.9 + 0.02))
		grid.append(col)
		inner.append(icol)
	for i in cols:
		for j in rows:
			for g in [grid, inner]:
				var q := [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(q[idx])
		# the torn hem joins the two shells (thickness at the edge, no razor-thin silhouette)
		var h := [grid[i][rows], grid[i + 1][rows], inner[i + 1][rows], inner[i][rows]]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(h[idx])
	st.generate_normals()
	return st.commit()
