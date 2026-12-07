extends Node3D
## LOOKDEV set dressing for the shot: Elias (posed walk), dense meadow grass, March wildflowers,
## extra trees framing the valley. Everything is built in code so env/character files stay untouched.

const SH := "res://shaders/lookdev/"
const VEG := "res://assets/environment/vegetation/"
const ELIAS := "res://assets/characters/elias/elias.glb"

var shot: Node
var env: Node
var rng := RandomNumberGenerator.new()


func build(s: Node, cfg: Dictionary) -> void:
	shot = s
	env = s.get("env")
	rng.seed = 1300
	var ref := env.find_child("HumanRef_1_72m", true, false)
	if ref:
		ref.visible = false
	_elias(cfg)
	_grass(cfg)
	_flowers()
	_trees()
	_groves()
	_ring_trees()
	var verge: Node3D = load("res://scripts/lookdev/lookdev_verge.gd").new()
	add_child(verge)
	verge.call("build", shot)


# ---------------------------------------------------------------- Elias
func _elias(_cfg: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Elias"
	add_child(root)
	var p: Vector3 = shot.get("elias_pos")
	var t: Vector3 = shot.get("lane_t")
	root.position = p
	root.look_at(p + t * float(shot.get("args").get("face", "1")), Vector3.UP, true)   # model faces +Z
	var cm := CharacterModel.new()
	root.add_child(cm)
	cm.setup(ELIAS)
	var ap := Appearance.new()
	root.add_child(ap)
	ap.setup(cm)
	ap.equip("weapon", "staff")
	var clip := String(shot.get("args").get("clip", "Walk"))
	var ph := float(shot.get("args").get("phase", "0.35"))
	if cm.anim and cm.anim.has_animation(clip):
		cm.anim.play(clip)
		cm.anim.seek(cm.anim.get_animation(clip).length * ph, true)
		cm.anim.pause()


# ---------------------------------------------------------------- grass
func _blade_mesh() -> ArrayMesh:
	# one clump: 7 tapered, bent blades (2 tris each), UV.y 0 root .. 1 tip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for b in 7:
		var a := r.randf() * TAU
		var off := Vector3(r.randf_range(-0.07, 0.07), 0, r.randf_range(-0.07, 0.07))
		var h := r.randf_range(0.35, 1.0)
		var w := r.randf_range(0.018, 0.03)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x) * w
		var lean := dir * r.randf_range(0.08, 0.25) * h
		var base := off
		var mid := off + Vector3.UP * h * 0.55 + lean * 0.35
		var tip := off + Vector3.UP * h + lean
		var n := Vector3.UP.lerp(-dir, 0.3).normalized()
		var verts := [base - side, base + side, mid + side * 0.6, mid - side * 0.6, tip]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.55), Vector2(0, 0.55), Vector2(0.5, 1)]
		for tri in [[0, 1, 2], [0, 2, 3], [3, 2, 4]]:
			for i in tri:
				st.set_normal(n)
				st.set_uv(uvs[i])
				st.add_vertex(verts[i])
	return st.commit()


func _in_view(p: Vector3, cam: Camera3D, margin := 0.15) -> bool:
	if cam.is_position_behind(p):
		return false
	var sp := cam.unproject_position(p)
	var vs := Vector2(shot.get("vp").size)
	return sp.x > -vs.x * margin and sp.x < vs.x * (1.0 + margin) and sp.y > -vs.y * margin and sp.y < vs.y * (1.0 + margin)


func _lane_dist(p: Vector3) -> float:
	var lane: Curve3D = shot.get("lane")
	var c := lane.get_closest_point(p)
	return Vector2(c.x - p.x, c.z - p.z).length()


func _grass(cfg: Dictionary) -> void:
	var cam: Camera3D = shot.get("cam")
	var mat := ShaderMaterial.new()
	mat.shader = load(SH + "lookdev_grass.gdshader")
	mat.set_shader_parameter("tip_col", cfg["grass_tip"])
	mat.set_shader_parameter("root_col", cfg["grass_root"])
	mat.set_shader_parameter("wind", 0.0)
	var mesh := _blade_mesh()
	mesh.surface_set_material(0, mat)
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	var c0 := cam.global_position
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	# sample a ground fan in front of the camera; denser near
	var target := int(shot.get("args").get("grass", "16000"))
	var tries := 0
	while xf.size() < target and tries < target * 6:
		tries += 1
		var d := pow(rng.randf(), 1.8) * 70.0 + 2.0
		var lat := rng.randf_range(-1.0, 1.0) * (d * 0.45 + 3.0)
		var p := c0 + fwd * d + right * lat
		p.y = float(env.call("height_at", p.x, p.z))
		if not _in_view(p + Vector3.UP * 0.3, cam):
			continue
		var ld := _lane_dist(p)
		if ld < 1.5:
			continue
		var verge := ld < 2.6   # trodden verge: sparse, short tufts spilling onto the road edge
		if verge and rng.randf() > 0.35:
			continue
		# meadow patchiness: thin / bare patches, taller tussocks
		var pn := sin(p.x * 0.43 + 1.7) * cos(p.z * 0.37) + 0.6 * sin(p.x * 1.3 - p.z * 1.1)
		if pn < -0.6 and rng.randf() > 0.3:
			continue
		var s := rng.randf_range(0.10, 0.26) * (1.0 + d / 80.0) * (0.6 if verge else 1.0) * (1.0 + 0.35 * clampf(pn, 0.0, 1.0))
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s, s * 1.3))
		xf.append(Transform3D(b, p - Vector3.UP * 0.03))
		cols.append(Color(rng.randf(), 0, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	print("LOOKDEV grass clumps ", xf.size())


func _flowers() -> void:
	var cam: Camera3D = shot.get("cam")
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	qm.orientation = PlaneMesh.FACE_Y
	var mat := ShaderMaterial.new()
	mat.shader = load(SH + "lookdev_flower.gdshader")
	qm.material = mat
	# March in Tuscany: daisies, primroses, violets, anemones (rare reds), wild leek-white
	var pal := [Color(0.95, 0.94, 0.9, 1), Color(0.95, 0.94, 0.9, 1), Color(0.98, 0.88, 0.45, 0), Color(0.55, 0.38, 0.78, 1),
		Color(0.68, 0.48, 0.85, 1), Color(0.85, 0.2, 0.25, 1), Color(0.96, 0.96, 0.98, 0)]
	var c0 := cam.global_position
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = qm
	var pts: Array = []
	var tries := 0
	while pts.size() < 7000 and tries < 60000:
		tries += 1
		# clustered drifts
		var d := pow(rng.randf(), 2.0) * 35.0 + 2.0
		var lat := rng.randf_range(-1.0, 1.0) * (d * 0.45 + 3.0)
		var p := c0 + fwd * d + right * lat
		var drift := sin(p.x * 0.35) * cos(p.z * 0.41) + sin(p.x * 0.11 + p.z * 0.07)
		if drift < 0.6 and rng.randf() > 0.15:
			continue
		p.y = float(env.call("height_at", p.x, p.z)) + rng.randf_range(0.12, 0.32)
		if not _in_view(p, cam) or _lane_dist(p) < 2.6:
			continue
		pts.append(p)
	mm.instance_count = pts.size()
	for i in pts.size():
		var s := rng.randf_range(0.7, 1.4)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.2))
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * s), pts[i]))
		mm.set_instance_color(i, pal[rng.randi() % pal.size()] if rng.randf() > 0.05 else pal[5])
		mm.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Flowers"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	print("LOOKDEV flowers ", pts.size())


# ---------------------------------------------------------------- trees
func _tree(sp: String, p: Vector3, s: float, yaw := -1.0) -> void:
	var path := VEG + sp + "_lod0.glb"
	if not ResourceLoader.exists(path):
		return
	var n: Node3D = env.call("inst", path)
	n.position = Vector3(p.x, float(env.call("height_at", p.x, p.z)) - 0.15, p.z)
	n.rotation.y = rng.randf() * TAU if yaw < 0.0 else yaw
	n.scale = Vector3.ONE * s
	add_child(n)


func _trees() -> void:
	# extra trees listed as [species, along-lane offset m, off-lane offset m (+ = away from camera), scale]
	var spec: String = shot.get("args").get("trees", "")
	if spec == "":
		return
	var p0: Vector3 = shot.get("elias_pos")
	var t: Vector3 = shot.get("lane_t")
	var sd: Vector3 = shot.get("lane_side")
	for item in spec.split(";", false):
		var f := item.split(":")
		if f.size() < 4:
			continue
		var p := p0 + t * float(f[1]) - sd * float(f[2]) * float(shot.get("args").get("side", "1"))
		_tree(f[0], p, float(f[3]))


# ---------------------------------------------------------------- mid-distance groves (valley depth)
func _groves() -> void:
	var n_total := int(shot.get("args").get("groves", "500"))
	if n_total <= 0:
		return
	var cam: Camera3D = shot.get("cam")
	var c0 := cam.global_position
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	# species weights: olive groves dominate the slopes, oak/chestnut woods on far ridges, cypress accents
	var species := [["olive", 0.50, 0.85, 1.1], ["holm_oak", 0.22, 0.85, 1.15], ["cypress", 0.12, 0.85, 1.2],
		["downy_oak", 0.06, 0.9, 1.1], ["juniper", 0.06, 0.8, 1.1], ["strawberry_tree", 0.04, 0.8, 1.0]]
	var ey: float = (shot.get("elias_pos") as Vector3).y
	var buckets := {}
	for sp in species:
		buckets[sp[0]] = []
		buckets[sp[0] + "|far"] = []
	var tries := 0
	var placed := 0
	while placed < n_total and tries < n_total * 30:
		tries += 1
		var d := lerpf(60.0, 420.0, pow(rng.randf(), 0.7))
		var lat := rng.randf_range(-1.0, 1.0) * (d * 0.5 + 5.0)
		var p := c0 + fwd * d + right * lat
		if absf(p.x) > 395.0 or absf(p.z) > 395.0:
			continue
		if Vector2(p.x + 20.0, p.z + 10.0).length() < 125.0:   # inside / hugging the walls: keep clear
			continue
		var g := sin(p.x * 0.031 + 1.3) * cos(p.z * 0.027) + 0.6 * sin(p.x * 0.09 - p.z * 0.07)
		if g < 0.25 and rng.randf() > 0.12:
			continue
		p.y = float(env.call("height_at", p.x, p.z))
		if p.y > ey - 4.0 - d * 0.04:   # only the valley below the road: never wall the view off
			continue
		if not _in_view(p + Vector3.UP * 3.0, cam, 0.05):
			continue
		if _lane_dist(p) < 5.0:
			continue
		var r := rng.randf()
		var acc := 0.0
		for sp in species:
			acc += sp[1]
			if r <= acc:
				buckets[sp[0] + ("|far" if d > 170.0 else "")].append([p, rng.randf_range(sp[2], sp[3])])
				break
		placed += 1
	for sp in buckets:
		var list: Array = buckets[sp]
		if list.is_empty():
			continue
		var parts := String(sp).split("|")
		var mesh: Mesh = env.call("_veg_mesh", parts[0], "impostor" if parts.size() > 1 else "lod1")
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * float(list[i][1]))
			mm.set_instance_transform(i, Transform3D(b, (list[i][0] as Vector3) - Vector3.UP * 0.2))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Grove_" + String(sp).replace("|", "_")
		mmi.multimesh = mm
		add_child(mmi)
	print("LOOKDEV groves ", placed)


# ---------------------------------------------------------------- far trees on the horizon ring (impostors)
func _ring_trees() -> void:
	var n_target := int(shot.get("args").get("ringtrees", "5500"))
	if n_target <= 0:
		return
	var cam: Camera3D = shot.get("cam")
	var tris: Array = []   # [a, b, c, area]
	var total := 0.0
	for mi in shot.get("horizon_meshes"):
		var m := (mi as MeshInstance3D).mesh
		var xf := (mi as MeshInstance3D).global_transform
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var count := idx.size() if idx.size() > 0 else vs.size()
			for t in range(0, count, 3):
				var a := xf * vs[idx[t] if idx.size() > 0 else t]
				var b := xf * vs[idx[t + 1] if idx.size() > 0 else t + 1]
				var c := xf * vs[idx[t + 2] if idx.size() > 0 else t + 2]
				var ctr := (a + b + c) / 3.0
				var d := ctr.distance_to(cam.global_position)
				if d > 6000.0 or not _in_view(ctr + Vector3.UP * 20.0, cam, 0.3):
					continue
				var area := (b - a).cross(c - a).length() * 0.5
				# density falls with distance (screen-space budget)
				var w := area / pow(maxf(d, 300.0) / 300.0, 1.6)
				tris.append([a, b, c, w])
				total += w
	if tris.is_empty():
		print("LOOKDEV ring trees: no triangles in view")
		return
	var sp_list := ["holm_oak", "olive", "cypress", "downy_oak"]
	var sp_w := [0.45, 0.3, 0.15, 0.1]
	var buckets := {}
	for sp in sp_list:
		buckets[sp] = []
	for tr in tris:
		var n := int(round(float(tr[3]) / total * n_target))
		for k in n:
			var r1 := rng.randf()
			var r2 := rng.randf()
			if r1 + r2 > 1.0:
				r1 = 1.0 - r1
				r2 = 1.0 - r2
			var a: Vector3 = tr[0]
			var p: Vector3 = a + ((tr[1] as Vector3) - a) * r1 + ((tr[2] as Vector3) - a) * r2
			# clustered: woods, hedgerow lines, scattered farm trees
			var g := sin(p.x * 0.011) * cos(p.z * 0.013) + 0.7 * sin(p.x * 0.031 + p.z * 0.027)
			if g < 0.1 and rng.randf() > 0.25:
				continue
			var r := rng.randf()
			var acc := 0.0
			for i in sp_list.size():
				acc += sp_w[i]
				if r <= acc:
					buckets[sp_list[i]].append(p)
					break
	var placed := 0
	for sp in buckets:
		var list: Array = buckets[sp]
		if list.is_empty():
			continue
		var mesh: Mesh = env.call("_veg_mesh", sp, "impostor")
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			var s := rng.randf_range(1.0, 1.5)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), (list[i] as Vector3) - Vector3.UP * 0.5))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "RingTrees_" + sp
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		placed += list.size()
	print("LOOKDEV ring trees ", placed, " from tris ", tris.size())
