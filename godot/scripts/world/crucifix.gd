extends RefCounted
## Every crucifix in the slice (Jared's rule: each one must be accurate). Godot port of
## game/v3/crucifix.js (Agent CHURCH's spec, docs/church-accuracy.md).
##
## Type: Tuscany c.1300, a carved and painted (polychrome) wooden corpus of the Gothic type Nicola
## Pisano brought into Tuscany (Pisa Baptistery pulpit 1260, Lucca Deposition c.1270) and Giotto
## painted at Santa Maria Novella (c.1290-95): Christus patiens - dead, eyes closed, head fallen onto
## His right shoulder, the body swung in a gentle curve, knees bent, the feet crossed right over left
## on ONE nail (three nails in all), a knotted linen perizoma, the lance wound in His right side, the
## titulus board above the head. NO crown of thorns (absent from 13th-c. Tuscan painted and carved
## crosses: Giunta, Coppo, Cimabue, Giotto). A wayside cross (croce viaria) carries it on a squared
## chestnut cross under a small gabled board roof, set in a stepped stone base.
##
## The figure is the Quaternius UBC male base body (CC0, assets/world/crucifix) posed bone by bone
## once and baked to static geometry; every corpus shares the baked meshes.

const BODY := "res://assets/world/crucifix/male_head.glb"
const HAIRS := ["res://assets/world/crucifix/hair_long.glb", "res://assets/world/crucifix/hair_beard.glb"]

static var _b: Dictionary = {}
static var _m: Dictionary = {}


# ------------------------------------------------------------------ pose (world axes: x = His left, y = up, z = toward the viewer)
## Transform of n relative to the imported scene's root (the bake runs before the level is in the tree,
## so global transforms are not available; the scene root sits at the origin).
static func _rel(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n is Node3D and n.has_meta("crucifix_root") == false:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Skeleton-space global pose computed from the local poses (Skeleton3D's cached global poses are not
## refreshed while the node is outside the scene tree, which is when the level builds).
static func _gp(sk: Skeleton3D, i: int) -> Transform3D:
	var t := Transform3D.IDENTITY
	while i >= 0:
		t = sk.get_bone_pose(i) * t
		i = sk.get_bone_parent(i)
	return t


static func _rot(sk: Skeleton3D, bone: String, ax: Vector3, deg: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var sb := _rel(sk).basis.orthonormalized()
	var a := (sb.inverse() * ax).normalized()
	var g := _gp(sk, i).basis.orthonormalized()
	var p := sk.get_bone_parent(i)
	var pg := _gp(sk, p).basis.orthonormalized() if p >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pg.inverse() * (Basis(a, deg_to_rad(deg)) * g)).get_rotation_quaternion())


static func _wp(sk: Skeleton3D, bone: String) -> Vector3:
	var i := sk.find_bone(bone)
	return _rel(sk) * _gp(sk, i).origin if i >= 0 else Vector3.ZERO


static func _pose(sk: Skeleton3D) -> void:
	var X := Vector3.RIGHT
	var Y := Vector3.UP
	var Z := Vector3.BACK
	# the hips swing out to His right, the chest comes back over the centre (Cimabue's/Giotto's curve, gentler)
	_rot(sk, "pelvis", Z, -11); _rot(sk, "spine_01", Z, 8); _rot(sk, "spine_02", Z, 7); _rot(sk, "spine_03", Z, 4)
	_rot(sk, "spine_01", X, 5); _rot(sk, "spine_02", X, 3)
	# the weight hangs from the nails: arms rise a little from the shoulders, slack at the elbow
	_rot(sk, "clavicle_l", Z, 5); _rot(sk, "clavicle_r", Z, -5); _rot(sk, "upperarm_l", Z, 4); _rot(sk, "upperarm_r", Z, -4)
	_rot(sk, "lowerarm_l", Z, -3); _rot(sk, "lowerarm_r", Z, 3)
	# palms to the front, open on the nail; the fingers fall in a little
	for s in ["l", "r"]:
		_rot(sk, "lowerarm_" + s, X, -45); _rot(sk, "hand_" + s, X, -45)
		for f in ["index", "middle", "ring", "pinky"]:
			for k in ["_02_", "_03_"]:
				_rot(sk, f + k + s, Y, -22 if s == "l" else 22)
		_rot(sk, "thumb_01_" + s, Y, -10 if s == "l" else 10)
	# the beam is level: raise or lower the upper arms until both palms sit at the same height
	for it in 6:
		var hl := _wp(sk, "hand_l"); var hr := _wp(sk, "hand_r")
		var sl := _wp(sk, "upperarm_l"); var sr := _wp(sk, "upperarm_r")
		var tgt := (hl.y + hr.y) * 0.5
		_rot(sk, "upperarm_l", Z, rad_to_deg(asin(clampf((tgt - hl.y) / (hl.x - sl.x), -0.5, 0.5))))
		_rot(sk, "upperarm_r", Z, -rad_to_deg(asin(clampf((tgt - hr.y) / (sr.x - hr.x), -0.5, 0.5))))
	# the head falls forward onto the right shoulder
	_rot(sk, "neck_01", Z, 16); _rot(sk, "neck_01", X, 18); _rot(sk, "Head", Z, 12); _rot(sk, "Head", X, 16); _rot(sk, "Head", Y, -10)
	# knees bent forward, the right leg crossed over the left, feet pointed down, right foot laid on the left
	_rot(sk, "thigh_l", X, -20); _rot(sk, "thigh_r", X, -28); _rot(sk, "calf_l", X, 34); _rot(sk, "calf_r", X, 40)
	for it in 8:
		var fl := _wp(sk, "foot_l"); var fr := _wp(sk, "foot_r")
		var mid := _wp(sk, "spine_03").x * 0.5 + _wp(sk, "pelvis").x * 0.5
		var tl := mid - 0.02; var tr := mid + 0.02
		var thl := _wp(sk, "thigh_l"); var thr := _wp(sk, "thigh_r")
		_rot(sk, "thigh_l", Z, rad_to_deg(atan2(tl - fl.x, thl.y - fl.y)) * 0.8)
		_rot(sk, "thigh_r", Z, rad_to_deg(atan2(tr - fr.x, thr.y - fr.y)) * 0.8)
		var dz := (fl.z + 0.07) - fr.z
		_rot(sk, "thigh_r", X, -dz * 60.0)
		var dy := fl.y - fr.y - 0.04
		_rot(sk, "calf_r", X, dy * 40.0)
	_rot(sk, "foot_l", X, 60); _rot(sk, "foot_r", X, 52); _rot(sk, "foot_l", Y, 14); _rot(sk, "foot_r", Y, -12)


# ------------------------------------------------------------------ bake
static func _take(path: String, host: Node) -> Node3D:
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	n.top_level = true
	host.add_child(n)
	n.transform = Transform3D.IDENTITY
	n.set_meta("crucifix_root", true)
	for ap in n.find_children("*", "AnimationPlayer", true, false):
		(ap as AnimationPlayer).stop()
	return n


static func _skel(n: Node) -> Skeleton3D:
	var s := n.find_children("*", "Skeleton3D", true, false)
	return s[0] if s.size() > 0 else null


## Skinned mesh -> scene-root-space triangle arrays appended to (pos, nor, idx). Linear-blend skinning
## on the CPU (MeshInstance3D.bake_mesh_from_current_skeleton_pose needs the node in the tree).
static func _bake_into(mi: MeshInstance3D, pos: PackedVector3Array, nor: PackedVector3Array, idx: PackedInt32Array, rig: Skeleton3D = null) -> void:
	var am := mi.mesh as ArrayMesh
	if am == null:
		return
	var own := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var sk := rig if rig else own
	var skin := mi.skin
	var pal: Array[Transform3D] = []   # skin bind index -> rig-space bone pose * inverse bind
	if sk and skin:
		for b in skin.get_bind_count():
			var nm := str(skin.get_bind_name(b))
			if nm == "" and own and skin.get_bind_bone(b) >= 0:
				nm = own.get_bone_name(skin.get_bind_bone(b))
			var bi := sk.find_bone(nm) if nm != "" else skin.get_bind_bone(b)
			pal.append((_gp(sk, bi) if bi >= 0 else Transform3D.IDENTITY) * skin.get_bind_pose(b))
	var xf := _rel(sk) if sk and skin else _rel(mi)
	for s in am.get_surface_count():
		var a := am.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var bones = a[Mesh.ARRAY_BONES]
		var wts = a[Mesh.ARRAY_WEIGHTS]
		var skinned: bool = not pal.is_empty() and bones != null and wts != null and bones.size() > 0
		if OS.has_environment("MERCY_CRUCIFIX_DEBUG"):
			print("CRUCIFIX_BAKE ", mi.name, " rig=", sk.name if sk else "-", " own=", mi.get_node_or_null(mi.skeleton), " surf=", s, " verts=", v.size(), " skin=", skin != null, " sk=", sk != null, " pal=", pal.size(), " bones=", (bones.size() if bones != null else -1), " skinned=", skinned)
		var per := 4
		if skinned and bones.size() >= v.size() * 8 and (am.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS):
			per = 8
		var o := pos.size()
		for k in v.size():
			var p := v[k]
			var n := nn[k] if k < nn.size() else Vector3.UP
			if skinned:
				var sp := Vector3.ZERO
				var sn := Vector3.ZERO
				for j in per:
					var w: float = wts[k * per + j]
					if w <= 0.0:
						continue
					var t: Transform3D = pal[clampi(int(bones[k * per + j]), 0, pal.size() - 1)]
					sp += (t * p) * w
					sn += (t.basis * n) * w
				p = sp
				n = sn
			pos.append(xf * p)
			nor.append((xf.basis * n).normalized())
		if ii.is_empty():
			for k in v.size():
				idx.append(o + k)
		else:
			for k in ii:
				idx.append(o + k)


static func _mesh(pos: PackedVector3Array, nor: PackedVector3Array, idx: PackedInt32Array, shift: Vector3) -> ArrayMesh:
	var p2 := PackedVector3Array()
	p2.resize(pos.size())
	for k in pos.size():
		p2[k] = pos[k] - shift
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p2
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func bake(host: Node) -> Dictionary:
	if not _b.is_empty():
		return _b
	var body := _take(BODY, host)
	if body == null:
		return {}
	var sk := _skel(body)
	if sk == null:
		body.queue_free()
		return {}
	_pose(sk)
	var hairs: Array = []
	for h in HAIRS:
		var hn := _take(h, host)
		if hn == null:
			continue
		hairs.append(hn)
	var bp := PackedVector3Array(); var bn := PackedVector3Array(); var bi := PackedInt32Array()
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		_bake_into(mi, bp, bn, bi, sk)   # the eyes become the closed lids of the carving
	var hp := PackedVector3Array(); var hnn := PackedVector3Array(); var hi := PackedInt32Array()
	for hn in hairs:
		for mi in hn.find_children("*", "MeshInstance3D", true, false):
			_bake_into(mi, hp, hnn, hi, sk)   # bound to the body rig by bone name, as in the web build
	var W := {}
	for nm in ["pelvis", "calf_l", "calf_r", "hand_l", "hand_r", "middle_01_l", "middle_01_r", "foot_l", "foot_r", "ball_r", "spine_03"]:
		W[nm] = _wp(sk, nm)
	var cloth := _perizoma(bp, W)
	# nails at the palms (between hand bone and middle knuckle) and through both feet
	var nail_l: Vector3 = W.hand_l.lerp(W.middle_01_l, 0.55)
	var nail_r: Vector3 = W.hand_r.lerp(W.middle_01_r, 0.55)
	var nail_f: Vector3 = W.foot_l.lerp(W.foot_r, 0.5).lerp(W.ball_r, 0.35)
	var o := (nail_l + nail_r) * 0.5   # origin = midpoint between the palms, on the beam
	o.z -= 0.03
	var top := -INF; var foot := INF; var back := INF
	for v in bp:
		top = maxf(top, v.y); foot = minf(foot, v.y); back = minf(back, v.z)
	var side: Vector3 = W.spine_03 - o   # the lance wound: His right side, below the breast
	side += Vector3(-0.1, -0.04, 0.1)
	_b = {"body": _mesh(bp, bn, bi, o), "hair": _mesh(hp, hnn, hi, o), "cloth": cloth_mesh(cloth, o),
		"top": top - o.y, "foot": foot - o.y, "back": back - o.z, "span": nail_l.x - nail_r.x,
		"nail_l": nail_l - o, "nail_r": nail_r - o, "nail_f": nail_f - o, "side": side}
	body.queue_free()
	for hn in hairs:
		hn.queue_free()
	return _b


## The perizoma: linen shrink-wrapped over the posed hips (sampled from the body itself), knotted on His
## right hip, hem falling unevenly to above the knees, the long end of the knot down the right thigh.
static func _perizoma(P: PackedVector3Array, W: Dictionary) -> Dictionary:
	var pel: Vector3 = W.pelvis
	var y0 := pel.y + 0.045
	var y1 := maxf(W.calf_l.y, W.calf_r.y) + 0.07
	const RS := 48
	const HS := 16
	var near := PackedVector3Array()   # pre-filter: only hip-band vertices
	for v in P:
		if v.y < y0 + 0.06 and v.y > y1 - 0.06 and absf(v.x - pel.x) <= 0.3:
			near.append(v)
	var bins: Array = []
	for j in HS + 1:
		var y := y0 + (y1 - y0) * j / HS
		var cx := 0.0; var cz := 0.0; var c := 0
		for v in near:
			if absf(v.y - y) <= 0.03:
				cx += v.x; cz += v.z; c += 1
		cx = cx / c if c else pel.x
		cz = cz / c if c else pel.z
		var r := PackedFloat32Array()
		r.resize(RS)
		r.fill(0.06)
		for v in near:
			if absf(v.y - y) > 0.045:
				continue
			var px := v.x - cx; var pz := v.z - cz
			var k := posmod(roundi(atan2(pz, px) / TAU * RS), RS)
			var d := Vector2(px, pz).length()
			for kk in [k, (k + 1) % RS, (k + RS - 1) % RS]:
				if d > r[kk]:
					r[kk] = d
		bins.append({"y": y, "cx": cx, "cz": cz, "r": r})
	var pos := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in HS + 1:
		var B: Dictionary = bins[j]
		var v := float(j) / HS
		for i in RS + 1:
			var a := float(i) / RS * TAU
			var side := cos(a)   # +1 = His left, -1 = His right (the knot side)
			var fold := 1.0 + (0.035 + 0.07 * v) * sin(a * 7.0 + v * 2.0) + 0.03 * sin(a * 13.0)
			var rr: float = (B.r[i % RS] + 0.016 + 0.03 * v * v) * fold
			var top := (0.03 * side - 0.012 * maxf(0.0, sin(a))) * (1.0 - v)
			var hem := v * v * ((-0.09 if side < 0 else 0.02) * absf(side) - 0.025 * sin(a * 5.0) - 0.006 * sin(a * 11.0))
			pos.append(Vector3(B.cx + cos(a) * rr, B.y + top + hem, B.cz + sin(a) * rr))
	for j in HS:
		for i in RS:
			var a := j * (RS + 1) + i
			var b := a + RS + 1
			idx.append_array([a, b, a + 1, b, b + 1, a + 1])
	# the knot's hanging end on the right hip, falling flat against the thigh and widening as it drops
	var base := pos.size()
	var b1: Dictionary = bins[1]
	var kx: float = b1.cx - b1.r[RS / 2] + 0.01
	var kz: float = b1.cz + b1.r[RS * 3 / 4] * 0.2 + 0.03
	const L := 9
	var ln := (y0 - y1) + 0.2
	for j in L + 1:
		var v := float(j) / L
		var y := y0 - 0.01 - v * ln
		var w := 0.025 + 0.055 * v
		var x := kx - 0.012 - 0.02 * sin(v * 2.4)
		var z := kz + 0.02 * sin(v * 4.0)
		pos.append_array([Vector3(x + w * 0.55, y - 0.02 * v, z + w * 0.6), Vector3(x - 0.012, y, z + 0.012), Vector3(x - w * 0.3, y - 0.03 * v, z - w * 0.7)])
	for j in L:
		for k in 2:
			var a := base + j * 3 + k
			var b := a + 3
			idx.append_array([a, b, a + 1, b, b + 1, a + 1])
	return {"pos": pos, "idx": idx}


static func cloth_mesh(c: Dictionary, shift: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in c.pos:
		st.add_vertex(v - shift)
	for i in c.idx:
		st.add_index(i)
	st.generate_normals()
	return st.commit()


# ------------------------------------------------------------------ materials (shared, cel-banded like the world)
static func _mat(key: String) -> StandardMaterial3D:
	if _m.has(key):
		return _m[key]
	var m := StandardMaterial3D.new()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	match key:
		"flesh": m.albedo_color = Color(0.78, 0.64, 0.48)   # polychrome: pale ochre flesh
		"hair": m.albedo_color = Color(0.17, 0.11, 0.07)    # dark umber
		"cloth":
			m.albedo_color = Color(0.9, 0.86, 0.78)         # white linen
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"blood": m.albedo_color = Color(0.42, 0.05, 0.04)
		"iron": m.albedo_color = Color(0.12, 0.11, 0.1)
		"wood": m.albedo_color = Color(0.4, 0.27, 0.17)     # squared chestnut
		"roof": m.albedo_color = Color(0.3, 0.22, 0.15)     # weathered boards
		"stone": m.albedo_color = Color(0.6, 0.56, 0.48)
		"titulus": m.albedo_color = Color(0.47, 0.39, 0.27)   # v0.6c: weathered wooden board, dark painted letters (no neon)
	_m[key] = m
	return m


static func _box(root: Node3D, size: Vector3, at: Vector3, mat: String, rz := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(mat)
	mi.position = at
	mi.rotation.z = rz
	root.add_child(mi)
	return mi


## The figure alone, head-to-feet height h; origin on the nail line between the palms; faces local +Z.
static func corpus(host: Node, h := 0.9) -> Node3D:
	var g := Node3D.new()
	g.name = "Corpus"
	var b := bake(host)
	if b.is_empty():
		return g
	var k: float = h / (b.top - b.foot)
	g.set_meta("k", k)
	for part in [["body", "flesh"], ["hair", "hair"], ["cloth", "cloth"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = b[part[0]]
		mi.material_override = _mat(part[1])
		mi.scale = Vector3.ONE * k
		g.add_child(mi)
	var nail := CylinderMesh.new()
	nail.top_radius = 0.012; nail.bottom_radius = 0.012; nail.height = 0.06; nail.radial_segments = 6; nail.rings = 1
	var drop := SphereMesh.new()
	drop.radius = 0.018; drop.height = 0.036; drop.radial_segments = 6; drop.rings = 4
	for p in [b.nail_l, b.nail_r, b.nail_f]:   # three nails, a little painted blood below each
		var n := MeshInstance3D.new()
		n.mesh = nail
		n.material_override = _mat("iron")
		n.rotation.x = PI * 0.5
		n.position = p * k + Vector3(0, 0, 0.02 * k)
		n.scale = Vector3.ONE * k
		g.add_child(n)
		var d := MeshInstance3D.new()
		d.mesh = drop
		d.material_override = _mat("blood")
		d.position = n.position - Vector3(0, 0.03 * k, 0)
		d.scale = Vector3(0.8, 2.2, 0.6) * k
		g.add_child(d)
	var s := MeshInstance3D.new()   # the lance wound
	s.mesh = drop
	s.material_override = _mat("blood")
	s.position = b.side * k
	s.scale = Vector3(0.32, 1.5, 0.3) * k
	s.rotation.z = -0.35
	g.add_child(s)
	return g


## Croce viaria: corpus on a squared chestnut cross, titulus above (I.N.R.I.), small gabled board roof,
## stepped stone base. Faces local +Z. H = total height.
static func wayside(host: Node, H := 3.4, roof := true) -> Node3D:
	var g := Node3D.new()
	g.name = "WaysideCrucifix"
	var b := bake(host)
	var beam_y := H * 0.74
	var post := 0.14
	var fig_h := H * 0.34
	_box(g, Vector3(post, H - 0.44, post * 0.9), Vector3(0, 0.44 + (H - 0.44) * 0.5, 0), "wood")
	var span: float = b.span * fig_h / (b.top - b.foot) if not b.is_empty() else 0.8
	_box(g, Vector3(span + 0.34, post * 0.85, post * 0.9), Vector3(0, beam_y, 0), "wood")
	_box(g, Vector3(1.0, 0.22, 1.0), Vector3(0, 0.11, 0), "stone")
	_box(g, Vector3(0.66, 0.22, 0.66), Vector3(0, 0.33, 0), "stone")
	var tz := post * 0.45 + 0.015
	_box(g, Vector3(0.34, 0.13, 0.025), Vector3(0, beam_y + fig_h * 0.42, tz), "titulus")
	var lb := Label3D.new()
	lb.text = "I·N·R·I"
	lb.font_size = 48
	lb.pixel_size = 0.0016
	lb.modulate = Color(0.16, 0.1, 0.07)
	lb.outline_size = 0
	lb.shaded = true
	lb.double_sided = false
	lb.position = Vector3(0, beam_y + fig_h * 0.42, tz + 0.014)
	g.add_child(lb)
	if not b.is_empty():
		var c := corpus(host, fig_h)
		var k: float = c.get_meta("k", 1.0)
		c.position = Vector3(0, beam_y, post * 0.45 + 0.01 - b.back * k * 0.9)
		g.add_child(c)
	if roof:   # two boards meeting at a ridge over the post head, eaves forward of the corpus against rain
		var rw := span * 0.5 + 0.34
		var pitch := 0.52
		var ry := H + 0.03 - sin(pitch) * rw
		for s in [-1.0, 1.0]:
			_box(g, Vector3(rw, 0.04, 0.62), Vector3(s * cos(pitch) * rw * 0.5, ry + sin(pitch) * rw * 0.5, 0.14), "roof", -s * pitch)
		_box(g, Vector3(0.06, 0.06, 0.64), Vector3(0, ry + sin(pitch) * rw + 0.01, 0.14), "wood")
		for s in [-1.0, 1.0]:
			_box(g, Vector3(0.05, 0.05, 0.5), Vector3(s * rw * 0.9 * cos(pitch), ry + 0.02, 0.1), "wood")
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return g
