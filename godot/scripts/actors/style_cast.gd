extends RefCounted
## Period kit on the existing CC0 human base; no UAL mannequin geometry.
static func dress(visual: CharacterModel, kind: String, variant := 0) -> void:
	var look := EliasLook.new()
	look.character = visual.model
	look.armour = EliasLook.Armour.MAIL if kind in ["corrado", "captain"] else EliasLook.Armour.GAMBESON
	look.over = EliasLook.Over.CLOAK if kind == "larva" else EliasLook.Over.SURCOAT   # v0.2c: long sleeveless surcoat
	look.coif = kind != "larva"
	look.hood = false
	look.boots = true
	look.morality = -0.25
	look.blood_override = 0.0
	look.sword_belt = kind in ["corrado", "captain"]
	visual.add_child(look)
	look._show(["paternoster", "badge", "cross", "surcoat_cross", "satchel", "satchel_strap"], false)
	# v0.5: kit colours come from the cloth shader's dye (not a flat overlay tint, which flattened
	# Corrado to a pale silhouette). Corrado: oxblood surcoat over grey mail (character bible).
	var dyes := {
		"corrado": {"surcoat": Color("8e2b22"), "mail": Color("a4a8b0"), "coif": Color("a4a8b0"), "gambeson": Color("5a4636"), "boots": Color("4a3226"), "belt": Color("3e2a1e")},
		# helper #6: the Count's silent riders - unmarked charcoal surcoat, blackened mail. The dye is
		# a linear multiply (source_color): sRGB below ~0x70 crushes to black at night, so keep these
		# mid values - they read as dark cloth/iron after the multiply.
		"captain": {"surcoat": Color("8a8898"), "tunic": Color("7a7280"), "cloak": Color("6e6a78"), "mail": Color("c4c8d0"), "coif": Color("c4c8d0"), "gambeson": Color("8a7e76"), "boots": Color("6a5a50"), "belt": Color("5a4638")},
		"spearman": {"surcoat": Color("8a3a2c"), "gambeson": Color("8c7556"), "boots": Color("4a3226")},
		"crossbow": {"surcoat": Color("6e6248"), "gambeson": Color("7e6a4e"), "boots": Color("4a3226")},
	}
	# church v0.6c: villagers no longer share one pale grey kit. Per-figure undyed/woad/madder/weld/
	# russet cloth (common village dyes c.1300), picked by `variant` (stable per figure name).
	if kind == "villager":
		var pal := [
			{"surcoat": Color("a8643e"), "gambeson": Color("b09a78"), "coif": Color("d8ccb0"), "boots": Color("6a4a36")},   # russet
			{"surcoat": Color("6e809e"), "gambeson": Color("a89878"), "coif": Color("d0c8b4"), "boots": Color("5a4434")},   # woad blue
			{"surcoat": Color("7e8656"), "gambeson": Color("9a8a6a"), "coif": Color("c8bc9c"), "boots": Color("5e4836")},   # weld + woad green
			{"surcoat": Color("9a7a58"), "gambeson": Color("8c7a62"), "coif": Color("e0d4bc"), "boots": Color("4e3a2c")},   # undyed brown wool
			{"surcoat": Color("9e4c3c"), "gambeson": Color("b0a080"), "coif": Color("d4c8ac"), "boots": Color("5a4030")},   # madder red
			{"surcoat": Color("b08c4c"), "gambeson": Color("8a7a64"), "coif": Color("cfc3a6"), "boots": Color("624634")},   # weld ochre
		]
		dyes["villager"] = pal[absi(variant) % pal.size()]
	if dyes.has(kind):
		for n in look._meshes:
			var mi2 = look._meshes[n]
			if not (mi2 is MeshInstance3D):
				continue
			var d: Color = Color.WHITE
			var found := false
			for key in dyes[kind]:
				if str(n).begins_with(key):
					d = dyes[kind][key]
					found = true
					break
			if not found:
				continue
			for si in mi2.get_surface_override_material_count():
				var sm2 := mi2.get_surface_override_material(si) as ShaderMaterial
				if sm2 and sm2.shader and "dye" in str(sm2.shader.code):
					sm2.set_shader_parameter("dye", d)
	# mail meshes (mail, mail_skirt, *_surcoated, coif) get the painted ring lattice
	for n in look._meshes:
		if (str(n).begins_with("mail") or str(n) == "coif") and look._meshes[n] is MeshInstance3D:
			var mi: MeshInstance3D = look._meshes[n]
			for si in mi.get_surface_override_material_count():
				var sm := mi.get_surface_override_material(si) as ShaderMaterial
				if sm and sm.shader and "mail_rings" in str(sm.shader.code):
					sm.set_shader_parameter("mail_rings", 1.0)
	var head := visual._socket("head", "Head")
	if head == null:return
	var rest := Node3D.new()
	head.add_child(rest)
	# Imported humanoid rest bases can carry scale: never invert that scale onto a prop.
	rest.basis = visual.skel.get_bone_global_rest(head.bone_idx).basis.orthonormalized().inverse()
	rest.position = Vector3(0,0.16,0)
	rest.scale = Vector3.ONE*0.78
	var mat := preload("res://scripts/world/style_world.gd").material("iron")
	mat.set_shader_parameter("pigment",Color("454957"))
	if kind == "larva":
		for side in [-1.0,1.0]:
			var horn := MeshInstance3D.new()
			horn.name = "ManifestationHorn"
			horn.mesh = _horn(side)
			horn.material_override = mat
			rest.add_child(horn)
	elif kind == "captain":
		# helper #6: the mask - a closed flat-topped great helm (c.1290s), lathed, with a cross-
		# shaped breathing/sight front (dark slit band + vertical nasal strip), blackened iron.
		var helm := MeshInstance3D.new()
		helm.name = "GreatHelm"
		if _helm_mesh == null:
			_helm_mesh = great_helm()
		helm.mesh = _helm_mesh
		var hm := preload("res://scripts/world/style_world.gd").material("iron")
		# helper #7 (Jared: "reads as a hood"): a near-black drum lost its edges at night and merged
		# with the dark coif; it is now grey blackened iron with bright riveted reinforcing bands
		# (brow band above the sight, a band below it, the rolled lower rim) so the flat top, the
		# hard drum edge and the slit read as forged metal at gameplay size.
		hm.set_shader_parameter("pigment", Color("5a5f6a"))
		helm.material_override = hm
		# covers crown to chin (rest sits at the brow, 0.78-scaled): drop and stretch the drum
		helm.position.y = -0.25
		helm.scale = Vector3(1.08, 1.3, 1.08)
		rest.add_child(helm)
		var bands := MeshInstance3D.new()
		bands.name = "HelmBands"
		bands.mesh = _helm_bands()
		var bm := preload("res://scripts/world/style_world.gd").material("iron")
		bm.set_shader_parameter("pigment", Color("8e939c"))
		bands.material_override = bm
		bands.position.y = -0.25
		bands.scale = Vector3(1.08, 1.3, 1.08)
		rest.add_child(bands)
		var slit := MeshInstance3D.new()
		slit.name = "HelmSlit"
		slit.mesh = _helm_slit()
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.02, 0.015, 0.015)
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		slit.material_override = sm
		slit.position.y = -0.25
		slit.scale = Vector3(1.08, 1.3, 1.08)
		rest.add_child(slit)
	else:
		if kind == "villager":
			return   # v0.6c: shepherds and townsmen go bare-headed in a linen coif (no iron hat), own dye kept
		# v0.2c cappello di ferro: lathed, slightly pointed rounded crown with a raised comb ridge,
		# a riveted brow band, and a BROAD brim sloping down and out at ~18 deg (not a pith helmet:
		# crown and brim meet at a hard angle, brim is flat-sectioned and wider than the shoulders' half).
		var hat := MeshInstance3D.new()
		hat.name = "KettleHat"
		if _hat_mesh == null:
			_hat_mesh = kettle_hat()   # built once per run, shared (immutable geometry)
		hat.mesh = _hat_mesh
		hat.material_override = mat
		hat.position.y = -0.005
		rest.add_child(hat)
		for m in look._cloth_mats:
			if "gambeson" in m.resource_name:
				m.set_shader_parameter("dye",Color("843b38") if kind != "crossbow" else Color("646c66"))

static var _hat_mesh: ArrayMesh
static var _helm_mesh: ArrayMesh


## helper #6: closed great helm (barrel helm of the 1290s): a slightly tapering drum with a
## low-domed top plate and a rolled lower edge. Head-socket space (0.78 scaled), +Z = face.
static func great_helm() -> ArrayMesh:
	var prof: Array[Vector2] = [
		Vector2(0.0, 0.285), Vector2(0.06, 0.282), Vector2(0.11, 0.272), Vector2(0.138, 0.258),
		Vector2(0.146, 0.24), Vector2(0.148, 0.15), Vector2(0.150, 0.06), Vector2(0.154, 0.012),
		Vector2(0.158, 0.0), Vector2(0.15, -0.006)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 28
	for j in prof.size() - 1:
		for k in seg:
			var a0 := TAU * k / seg
			var a1 := TAU * (k + 1) / seg
			var quad: Array[Vector3] = []
			for q in [[j, a0], [j, a1], [j + 1, a1], [j + 1, a0]]:
				var p: Vector2 = prof[q[0]]
				var ang: float = q[1]
				# slightly oval (deeper front-to-back), and a faint ridge down the face (+Z)
				var r := p.x * (1.0 + 0.04 * cos(ang) * cos(ang)) + 0.006 * pow(maxf(sin(ang), 0.0), 30.0)
				quad.append(Vector3(cos(ang) * r * 0.97, p.y, sin(ang) * r * 1.06))
			for idx in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(quad[idx])
	st.generate_normals()
	return st.commit()


## The sight slit and the breaths' vertical strip as thin dark arcs just proud of the face.
static func _helm_slit() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arc := func(a0: float, a1: float, y0: float, y1: float) -> void:
		var n := 10
		for k in n:
			var b0 := lerpf(a0, a1, float(k) / n)
			var b1 := lerpf(a0, a1, float(k + 1) / n)
			var r := 0.1565
			var q := [Vector3(cos(b0) * r * 0.97, y0, sin(b0) * r * 1.06), Vector3(cos(b1) * r * 0.97, y0, sin(b1) * r * 1.06),
				Vector3(cos(b1) * r * 0.97, y1, sin(b1) * r * 1.06), Vector3(cos(b0) * r * 0.97, y1, sin(b0) * r * 1.06)]
			for idx in [0, 2, 1, 0, 3, 2, 0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[idx])
	var c := PI * 0.5
	arc.call(c - 0.85, c + 0.85, 0.165, 0.182)    # sight slit across the eyes
	arc.call(c - 0.07, c + 0.07, 0.05, 0.165)     # vertical strip down the face
	st.generate_normals()
	return st.commit()

## helper #7: raised reinforcing bands of the great helm (closed rings proud of the drum, with a
## square section so they catch light): brow band above the sight, a band under it, the lower rim,
## and the vertical front strap (cross-shaped face of a c.1290 helm) with rivet bumps.
static func _helm_bands() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(a0: float, a1: float, y0: float, y1: float, r0: float, r1: float) -> void:
		var n := maxi(2, int((a1 - a0) / TAU * 40.0))
		for k in n:
			var b0 := lerpf(a0, a1, float(k) / n)
			var b1 := lerpf(a0, a1, float(k + 1) / n)
			var pt := func(b: float, y: float, r: float) -> Vector3:
				return Vector3(cos(b) * r * 0.97, y, sin(b) * r * 1.06)
			var o0: Vector3 = pt.call(b0, y0, r1)
			var o1: Vector3 = pt.call(b1, y0, r1)
			var o2: Vector3 = pt.call(b1, y1, r1)
			var o3: Vector3 = pt.call(b0, y1, r1)
			var t0: Vector3 = pt.call(b0, y1, r0)
			var t1: Vector3 = pt.call(b1, y1, r0)
			var u0: Vector3 = pt.call(b0, y0, r0)
			var u1: Vector3 = pt.call(b1, y0, r0)
			for q in [[o0, o1, o2, o3], [o3, o2, t1, t0], [u1, u0, o0, o1]]:
				for idx in [0, 2, 1, 0, 3, 2, 0, 1, 2, 0, 2, 3]:
					st.add_vertex(q[idx])
	var c := PI * 0.5
	ring.call(0.0, TAU, 0.186, 0.204, 0.146, 0.162)       # brow band (above the sight slit)
	ring.call(0.0, TAU, 0.143, 0.161, 0.148, 0.163)       # band below the slit
	ring.call(0.0, TAU, 0.0, 0.022, 0.152, 0.168)         # rolled lower rim
	ring.call(c - 0.1, c + 0.1, 0.204, 0.25, 0.145, 0.161)    # strap up to the crown (the dark breath strip below stays open)
	for k in 9:   # rivet heads along the brow band
		var b := c - 1.3 + 2.6 * k / 8.0
		ring.call(b - 0.035, b + 0.035, 0.189, 0.201, 0.16, 0.172)
	st.generate_normals()
	return st.commit()


static func _horn(side: float) -> ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 8:
		var t0:=float(j)/8.0;var t1:=float(j+1)/8.0
		var centers: Array[Vector3]=[]
		for t in [t0,t1]:centers.append(Vector3(side*(0.1+sin(t*2.1)*0.3),0.1+t*0.62,-0.05-t*t*0.3))
		for k in 8:
			var vs: Array[Vector3]=[]
			for q in [[0,k],[0,k+1],[1,k+1],[1,k]]:
				var t:=t0 if q[0]==0 else t1
				var angle:=float(q[1])*TAU/8.0
				vs.append(centers[q[0]]+Vector3(cos(angle),0,sin(angle))*0.085*(1.0-t))
			for idx in [0,1,2,0,2,3]:st.add_vertex(vs[idx])
	st.generate_normals();return st.commit()


## Profile (radius, height) revolved around Y; metres in head-socket space (0.78 scaled).
static func kettle_hat() -> ArrayMesh:
	var prof: Array[Vector2] = []
	# crown: from brow band up to a blunt point (gothic-arch section)
	for i in 9:
		var t := float(i) / 8.0
		var a := t * PI * 0.5
		prof.append(Vector2(0.142 * cos(a) * (1.0 - 0.12 * t), 0.02 + 0.17 * sin(a) + 0.03 * t * t))
	prof.reverse()   # apex first
	var crown := prof.duplicate()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 28
	var lathe := func(pts: Array, comb: bool) -> void:
		for j in pts.size() - 1:
			for k in seg:
				var a0 := TAU * k / seg
				var a1 := TAU * (k + 1) / seg
				var quad: Array[Vector3] = []
				for q in [[j, a0], [j, a1], [j + 1, a1], [j + 1, a0]]:
					var p: Vector2 = pts[q[0]]
					var ang: float = q[1]
					var r := p.x
					var h := p.y
					if comb:
						# raised comb ridge front-to-back over the crown
						var ridge := pow(absf(sin(ang)), 24.0)
						h += 0.012 * ridge * smoothstep(0.03, 0.14, p.y)
					quad.append(Vector3(cos(ang) * r, h, sin(ang) * r))
				for idx in [0, 2, 1, 0, 3, 2]:
					st.add_vertex(quad[idx])
	lathe.call(crown, true)
	# riveted brow band (slightly proud of the crown)
	lathe.call([Vector2(0.147, 0.045), Vector2(0.149, 0.02), Vector2(0.142, 0.018)], false)
	# broad brim: top and underside, sloping down 18 deg, rolled edge
	var dz := tan(deg_to_rad(18.0))
	var r_out := 0.275
	var top_b := [Vector2(0.142, 0.02), Vector2(r_out, 0.02 - (r_out - 0.142) * dz), Vector2(r_out + 0.006, 0.012 - (r_out - 0.142) * dz)]
	lathe.call(top_b, false)
	var under := [Vector2(r_out + 0.006, 0.012 - (r_out - 0.142) * dz), Vector2(r_out, 0.004 - (r_out - 0.142) * dz), Vector2(0.142, 0.008)]
	lathe.call(under, false)
	# rivets on the band
	for k in 12:
		var ang := TAU * k / 12.0
		var c := Vector3(cos(ang) * 0.151, 0.032, sin(ang) * 0.151)
		var sm := SphereMesh.new()
		sm.radius = 0.006; sm.height = 0.012; sm.radial_segments = 6; sm.rings = 3
		var arr := sm.get_mesh_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in ids:
			st.add_vertex(verts[i] + c)
	st.generate_normals()
	return st.commit()
