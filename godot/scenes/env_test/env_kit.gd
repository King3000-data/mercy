extends Node3D
## Environment kit / village test (agent ENVIRONMENT).
## mode=kit      : every GLB in res://assets/environment/kit + vegetation in a grid (import + material check)
## mode=village  : Monteriggioni from res://assets/environment/village_layout.json (+ terrain, vegetation, backdrop)
## Args after `--`: mode=kit|village  shot=<abs png>  light=day|night  burnt=1  cam=<preset>  frames=<n>
## Materials: GLB surfaces are named after texture-pack surfaces; we remap to res://assets/textures/<pack>/<s>/<s>.tres.
## "<s>_burnt" -> the base material with darkened albedo (shared, created once).

const TEX := "res://assets/textures/"
const KIT := "res://assets/environment/kit/"
const VEG := "res://assets/environment/vegetation/"
const LAYOUT := "res://assets/environment/monteriggioni_1300_layout.json"
@export var mode := "kit"
## off when the game supplies its own WorldEnvironment / sun
@export var add_lighting := true
@export var build_collision := true
@export var build_vegetation := true
@export var build_backdrop := true
var args := {}
var frame := 0
var mat_cache := {}
var surf_pack := {}
var missing := {}
var stats := {"meshes": 0, "instances": 0}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	for pack in DirAccess.get_directories_at(TEX):
		for s in DirAccess.get_directories_at(TEX + pack):
			surf_pack[s] = pack
	if args.get("mode", mode) == "village":
		_build_village()
	else:
		_build_kit()
	if add_lighting:
		_lights(args.get("light", "day"))
	if not missing.is_empty():
		push_warning("ENV missing materials: %s" % str(missing.keys()))
	print("ENV_STATS ", stats, " missing=", missing.keys())


# ---------------------------------------------------------------- materials
func get_mat(n: String) -> Material:
	if mat_cache.has(n):
		return mat_cache[n]
	var base := n.trim_suffix("_burnt")
	var m: Material = null
	if surf_pack.has(base):
		var p := "%s%s/%s/%s.tres" % [TEX, surf_pack[base], base, base]
		if ResourceLoader.exists(p):
			m = load(p)
			if n.ends_with("_burnt") and m is BaseMaterial3D:
				m = m.duplicate()
				(m as BaseMaterial3D).albedo_color = Color(0.32, 0.29, 0.27)
	if m == null:
		missing[n] = true
	mat_cache[n] = m
	return m


func remap_mats(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		stats["meshes"] += 1
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var nm := sm.resource_name if sm else ""
			if nm.ends_with("_impostor"):
				continue
			var m := get_mat(nm)
			if m:
				mi.set_surface_override_material(i, m)
	for c in node.get_children():
		remap_mats(c)


func inst(path: String) -> Node3D:
	var ps: PackedScene = load(path)
	if ps == null:
		push_error("ENV cannot load " + path)
		return Node3D.new()
	var n: Node3D = ps.instantiate()
	remap_mats(n)
	return n


# ---------------------------------------------------------------- kit grid
func _build_kit() -> void:
	var files: Array = []
	var only: String = args.get("only", "")
	for f in DirAccess.get_files_at(KIT):
		if f.ends_with(".glb") and (only == "" or f.begins_with(only)):
			files.append(KIT + f)
	if only == "":
		for f in DirAccess.get_files_at(VEG):
			if f.ends_with("_lod0.glb"):
				files.append(VEG + f)
	files.sort()
	var x := 0.0
	var row_z := 0.0
	var row_w := 0.0
	var row_d := 0.0
	var limit := 70.0
	for p in files:
		var n := inst(p)
		add_child(n)
		var aabb := _aabb(n)
		if x + aabb.size.x > limit:
			x = 0.0
			row_z -= row_d + 8.0
			row_d = 0.0
		n.position = Vector3(x - aabb.position.x, 0, row_z - aabb.end.z)
		x += aabb.size.x + 6.0
		row_d = maxf(row_d, aabb.size.z)
		var lb := Label3D.new()
		lb.text = p.get_file().get_basename()
		lb.font_size = 96
		lb.pixel_size = 0.01
		lb.outline_size = 16
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = n.position + Vector3(aabb.position.x + aabb.size.x * 0.5, aabb.end.y + 1.5, aabb.position.z + aabb.size.z * 0.5)
		add_child(lb)
		stats["instances"] += 1
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	g.mesh = pm
	g.material_override = load(TEX + "ground/cobble_square/cobble_square_triplanar.tres")
	add_child(g)
	var cam := Camera3D.new()
	cam.far = 2000
	add_child(cam)
	var c := Vector3(limit * 0.5, 0, row_z * 0.5 - 10)
	cam.position = c + Vector3(-10, 30 + absf(row_z) * 0.3, 45 + absf(row_z) * 0.2)
	cam.look_at(c)
	cam.current = true
	if only != "":
		var aabb2 := _aabb(get_child(0))
		var cc := aabb2.get_center()
		var r := aabb2.size.length()
		var az := float(args.get("az", "-35")) * PI / 180.0
		cam.position = cc + Vector3(sin(az), 0.45, cos(az)).normalized() * r * float(args.get("dist", "1.1"))
		cam.look_at(cc)


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	if n is MeshInstance3D:
		var a2: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		out = a2 if first else out.merge(a2)
	return out


# ---------------------------------------------------------------- village
func _build_village() -> void:
	var f := FileAccess.open(LAYOUT, FileAccess.READ)
	var lay: Dictionary = JSON.parse_string(f.get_as_text())
	var burnt: bool = args.get("burnt", "0") == "1"
	# terrain from the r32 heightfield (2 m grid, 800 m square) -> ArrayMesh, triplanar materials
	var terr := _terrain(lay["terrain"])
	terr.name = "Terrain"
	add_child(terr)
	if build_collision:
		terr.create_trimesh_collision()   # StaticBody3D + ConcavePolygonShape3D child (layer 1)
	_fields(lay.get("fields", []), lay["terrain"])
	_streets(lay)
	# kit pieces: MultiMesh per piece type would be ideal; a scene per instance is fine at ~190 pieces
	# kit pieces: pieces used > 20 times (walls, terrace walls) -> one MultiMesh per piece (1 draw call each);
	# the rest -> scene instances (they carry SACRED_* marker nodes etc.)
	var groups := {}
	for e in lay["pieces"]:
		var piece: String = e["piece"]
		if burnt and e.has("burnt"):
			piece = e["burnt"]
		var path := KIT + piece + ".glb"
		if not ResourceLoader.exists(path):
			missing[piece] = true
			continue
		if not groups.has(path):
			groups[path] = []
		groups[path].append(e)
	# split large groups into 96 m chunks so visibility ranges / culling work per area
	var chunked := {}
	for path in groups:
		var garr: Array = groups[path]
		if garr.size() <= 20:
			chunked[[path, Vector2i.ZERO]] = garr
			continue
		for e in garr:
			var ck := [path, _chunk_key(e["pos"])]
			if not chunked.has(ck):
				chunked[ck] = []
			chunked[ck].append(e)
	for ckey in chunked:
		var path: String = ckey[0]
		var arr: Array = chunked[ckey]
		var ps: PackedScene = load(path)
		if groups[path].size() > 20:
			var scn: Node = ps.instantiate()
			var src := scn.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
			var mesh: Mesh = src.mesh.duplicate()
			for i in mesh.get_surface_count():
				var sm := mesh.surface_get_material(i)
				var m := get_mat(sm.resource_name if sm else "")
				if m:
					mesh.surface_set_material(i, m)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = arr.size()
			for i in arr.size():
				var p: Array = arr[i]["pos"]
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(arr[i]["yaw"])) * src.transform.basis, Vector3(p[0], p[1], p[2])))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.name = path.get_file().get_basename()
			if path.contains("terrace"):
				mmi.visibility_range_end = 220.0
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
			if build_collision:
				var body := StaticBody3D.new()
				body.name = mmi.name + "_collision"
				var ab := mesh.get_aabb()
				var detailed := path.contains("wall") or path.contains("tower")
				var collision: Shape3D
				if detailed:
					# A whole-mesh box seals the crenellated walk: use the actual solid stone.
					collision = mesh.create_trimesh_shape()
				else:
					var bx := BoxShape3D.new()
					bx.size = ab.size
					collision = bx
				for i in arr.size():
					var cs := CollisionShape3D.new()
					cs.shape = collision
					var tr := mm.get_instance_transform(i)
					cs.transform = tr if detailed else Transform3D(tr.basis, tr * ab.get_center())
					body.add_child(cs)
				add_child(body)
			scn.free()
		else:
			var trimesh: bool = path.contains("church") or path.contains("gate") or path.contains("house")
			for e in arr:
				var n: Node3D = ps.instantiate()
				remap_mats(n)
				var p: Array = e["pos"]
				n.position = Vector3(p[0], p[1], p[2])
				n.rotation.y = float(e["yaw"])
				add_child(n)
				if build_collision and not path.contains("garden"):
					for mi in n.find_children("*", "MeshInstance3D", true, false):
						if trimesh:
							(mi as MeshInstance3D).create_trimesh_collision()   # walkable doorways, gate passage, church interior
						else:
							var body := StaticBody3D.new()
							var cs := CollisionShape3D.new()
							var bx := BoxShape3D.new()
							var ab := (mi as MeshInstance3D).get_aabb()
							bx.size = ab.size
							cs.shape = bx
							cs.position = ab.get_center()
							body.add_child(cs)
							mi.add_child(body)
		stats["instances"] += arr.size()
	# vegetation: MultiMesh per species + LOD (visibility ranges), impostors far
	if build_vegetation:
		_vegetation(lay["vegetation"])
	if build_backdrop:
		_backdrop()
	if not has_node("MainLane") and lay.has("main_lane"):
		var path3d := Path3D.new()
		path3d.name = "MainLane"
		var cv := Curve3D.new()
		for q in lay["main_lane"]["points"]:
			cv.add_point(Vector3(q[0], q[1], q[2]))
		path3d.curve = cv
		add_child(path3d)
	if not args.has("shot") and not args.has("cam"):
		return   # in-game: the game's camera rig takes over
	var cam := Camera3D.new()
	cam.far = 30000
	cam.fov = 55
	add_child(cam)
	var preset: String = args.get("cam", "aerial")
	var presets := {
		"aerial": [Vector3(-260, 140, 200), Vector3(-45, 0, -10)],
		"piazza": [Vector3(-2, 3.2, 26), Vector3(-6, 6, -16)],
		"church": [Vector3(4, 2.0, 2), Vector3(-7, 5, -18)],
		"gate": [Vector3(80, 4, 40), Vector3(47, 6, 16)],
		"road": [Vector3(140, 22, 160), Vector3(30, 10, 0)],
		"west": [Vector3(-60, 18, -40), Vector3(-2000, 40, 800)],
		"side": [Vector3(-10, 6, 18), Vector3(-10, 3, -10)],
	}
	var pr: Array = presets.get(preset, presets["aerial"])
	if preset == "lane" and lay.has("main_lane"):
		pr = _lane_cam(lay["main_lane"]["points"], float(args.get("u", "120")))
		cam.fov = 38.0   # = slice_level.gd gameplay camera (10.5 m to the side, +2.2 m, looks at player + 1.25 m)
	elif preset == "walls" or preset == "walls_s":
		pr = _walls_cam(lay["wall_line"], 300.0 if preset == "walls" else 190.0)
	cam.position = pr[0]
	cam.look_at(pr[1])
	cam.current = true
	if args.get("ref", "1") == "1" and pr.size() > 2:
		_human_ref(pr[2])


func _lane_cam(pts: Array, u: float) -> Array:
	var cv := Curve3D.new()
	for q in pts:
		cv.add_point(Vector3(q[0], q[1], q[2]))
	var a := cv.sample_baked(clampf(u - 1.0, 0.0, cv.get_baked_length()))
	var b := cv.sample_baked(clampf(u + 1.0, 0.0, cv.get_baked_length()))
	var p := cv.sample_baked(u)
	var side := (b - a).normalized().cross(Vector3.UP).normalized()
	var ground := height_at(p.x, p.z)
	var focus := Vector3(p.x, ground + 1.25, p.z)
	return [focus + side * 10.5 + Vector3.UP * 2.2, focus, Vector3(p.x, ground, p.z)]


func _walls_cam(wall: Array, bearing: float) -> Array:
	## stand on the wall-walk at the given compass bearing from the centre, look outward (horizon / landmarks)
	var c := Vector3.ZERO
	for q in wall:
		c += Vector3(q[0], 0, q[2])
	c /= wall.size()
	var dir := Vector3(sin(deg_to_rad(bearing)), 0, -cos(deg_to_rad(bearing)))
	var best: Array = wall[0]
	var bd := -1e9
	for q in wall:
		var d := (Vector3(q[0], 0, q[2]) - c).normalized().dot(dir)
		if d > bd:
			bd = d
			best = q
	var out := (Vector3(best[0], 0, best[2]) - c).normalized()
	var walk := Vector3(best[0], 0, best[2]) - out * 1.2   # on the wall-walk (wall centred 0.9 m inside the traced line)
	walk.y = float(best[1]) + 10.0                         # walk = top of the 10 m curtain above its outer foot
	var eye := walk + Vector3.UP * 1.6 - out * 1.6
	return [eye, eye + out * 600.0 + Vector3.UP * -30.0, walk]


func _human_ref(at: Vector3) -> void:
	## 1.72 m human reference (Elias) in every check render
	var mi := MeshInstance3D.new()
	mi.name = "HumanRef_1_72m"
	var cm := CapsuleMesh.new()
	cm.height = 1.72
	cm.radius = 0.22
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.12, 0.08)
	mi.material_override = m
	mi.position = at + Vector3.UP * 0.86
	add_child(mi)


func _terrain(t: Dictionary) -> MeshInstance3D:
	var size: Array = t["size"]
	var n := int(size[0])
	var step := float(t["step_m"])
	var org: Array = t["origin_xy_local"]
	var bytes := FileAccess.get_file_as_bytes(t["dem"])
	var h := bytes.to_float32_array()
	_h = h
	_tn = n
	_tstep = step
	_torg = org
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skip := 2   # 4 m grid in the test scene (~40k tris); runtime can stream full res near the player
	for r in range(0, n - skip, skip):
		for c in range(0, n - skip, skip):
			var quad := [[r, c], [r, c + skip], [r + skip, c + skip], [r + skip, c]]
			var v := []
			for q in quad:
				var x: float = float(org[0]) + float(q[1]) * step
				var y: float = float(org[1]) + float(q[0]) * step
				v.append(Vector3(x, h[q[0] * n + q[1]], -y))
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_uv(Vector2(v[idx].x, v[idx].z) * 0.25)
				st.add_vertex(v[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = get_mat("meadow").duplicate() if get_mat("meadow") else null
	if mi.material_override is BaseMaterial3D:
		var bm := mi.material_override as BaseMaterial3D
		bm.uv1_triplanar = true
		bm.uv1_world_triplanar = true
		bm.uv1_scale = Vector3(0.25, 0.25, 0.25)
	return mi


var _h: PackedFloat32Array
var _tn := 0
var _tstep := 2.0
var _torg := [0.0, 0.0]


func height_at(x: float, z: float) -> float:
	## terrain height at Godot (x, z); bilinear on the 2 m DEM
	var c := (x - float(_torg[0])) / _tstep
	var r := (-z - float(_torg[1])) / _tstep
	var c0 := clampi(int(floor(c)), 0, _tn - 2)
	var r0 := clampi(int(floor(r)), 0, _tn - 2)
	var fc := clampf(c - c0, 0, 1)
	var fr := clampf(r - r0, 0, 1)
	var a := lerpf(_h[r0 * _tn + c0], _h[r0 * _tn + c0 + 1], fc)
	var b := lerpf(_h[(r0 + 1) * _tn + c0], _h[(r0 + 1) * _tn + c0 + 1], fc)
	return lerpf(a, b, fr)


func _fields(list: Array, _t: Dictionary) -> void:
	## cereal strips (green wheat in March) and fallow, draped on the terrain 5 cm above it
	var wheat := get_mat("meadow")
	var fallow := get_mat("dry_ground")
	for fl in list:
		var rc: Array = fl["rect"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 8
		for i in n:
			for j in n:
				var q := []
				for d in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var x := lerpf(float(rc[0]), float(rc[2]), float(i + d[0]) / n)
					var z := lerpf(float(rc[1]), float(rc[3]), float(j + d[1]) / n)
					q.append(Vector3(x, height_at(x, z) + 0.05, z))
				for idx in [0, 1, 2, 0, 2, 3]:
					st.set_uv(Vector2(q[idx].x, q[idx].z))
					st.add_vertex(q[idx])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = wheat if fl["crop"] == "wheat_green" else fallow
		add_child(mi)


const CHUNK := 96.0


func _chunk_key(p: Array) -> Vector2i:
	return Vector2i(int(floor(float(p[0]) / CHUNK)), int(floor(float(p[2]) / CHUNK)))


func _vegetation(list: Array) -> void:
	## MultiMesh per (species, 96 m chunk, LOD): visibility ranges are evaluated per MultiMeshInstance AABB,
	## so chunking is what makes LOD0 -> LOD1 -> impostor switch per area.
	var by := {}
	for v in list:
		var key := [v["sp"], _chunk_key(v["pos"])]
		if not by.has(key):
			by[key] = []
		by[key].append(v)
	var meshes := {}
	for key in by:
		var sp: String = key[0]
		var ranges := {"lod0": [0.0, 45.0], "lod1": [45.0, 110.0], "impostor": [110.0, 2500.0]}
		if sp == "vine" or sp == "broom":
			ranges = {"lod0": [0.0, 30.0], "lod1": [30.0, 70.0], "impostor": [70.0, 400.0]}
		var arr: Array = by[key]
		for lod in ranges:
			var mk: String = sp + "_" + lod
			if not meshes.has(mk):
				meshes[mk] = _veg_mesh(sp, lod)
			var mesh: Mesh = meshes[mk]
			if mesh == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = arr.size()
			for i in arr.size():
				var p: Array = arr[i]["pos"]
				var sc := float(arr[i]["s"])
				var bs := Basis(Vector3.UP, float(arr[i]["yaw"])).scaled(Vector3(sc, sc, sc))
				mm.set_instance_transform(i, Transform3D(bs, Vector3(p[0], p[1], p[2])))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.visibility_range_begin = ranges[lod][0]
			mmi.visibility_range_end = ranges[lod][1]
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == "lod0" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
			stats["instances"] += arr.size()


func _veg_mesh(sp: String, lod: String) -> Mesh:
	var path := VEG + "%s_%s.glb" % [sp, lod]
	if not ResourceLoader.exists(path):
		return null
	var scn: Node = (load(path) as PackedScene).instantiate()
	var mis := scn.find_children("*", "MeshInstance3D", true, false)
	if mis.is_empty():
		scn.free()
		return null
	var mesh: Mesh = (mis[0] as MeshInstance3D).mesh.duplicate()
	if lod == "impostor":
		var im := StandardMaterial3D.new()
		im.albedo_texture = load(VEG + sp + "_impostor.png")
		im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		im.alpha_scissor_threshold = 0.4
		im.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, im)
	else:
		for i in mesh.get_surface_count():
			var sm := mesh.surface_get_material(i)
			var m := get_mat(sm.resource_name if sm else "")
			if m:
				mesh.surface_set_material(i, m)
	scn.free()
	return mesh


func _streets(lay: Dictionary) -> void:
	## beaten-earth main street (Via Primo Maggio) as a 5.2 m ribbon draped on the terrain, plus the piazza
	if not lay.has("main_lane"):
		return
	var pts: Array = lay["main_lane"]["points"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 2.6
	var acc := 0.0
	for i in pts.size() - 1:
		var a := Vector3(float(pts[i][0]), 0, float(pts[i][2]))
		var b := Vector3(float(pts[i + 1][0]), 0, float(pts[i + 1][2]))
		var side := (b - a).normalized().cross(Vector3.UP) * hw
		var q := [a - side, a + side, b + side, b - side]
		var vv := []
		for k in 4:
			var v: Vector3 = q[k]
			vv.append(Vector3(v.x, height_at(v.x, v.z) + 0.06, v.z))
		var l := a.distance_to(b)
		var uvs := [Vector2(0, acc), Vector2(2 * hw, acc), Vector2(2 * hw, acc + l), Vector2(0, acc + l)]
		for idx in [0, 3, 2, 0, 2, 1]:
			st.set_uv(uvs[idx])
			st.add_vertex(vv[idx])
		acc += l
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Street_ViaPrimoMaggio"
	mi.mesh = st.commit()
	mi.material_override = get_mat("earth_road")
	add_child(mi)
	# piazza: 32 x 24 m patch of stone setts in front of the church, around the well
	var pz := MeshInstance3D.new()
	pz.name = "Piazza"
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(-12, 0, 6)
	var n := 12
	for i in n:
		for j in n:
			var qq := []
			for d in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x: float = c.x - 16 + 32.0 * float(i + d[0]) / n
				var z: float = c.z - 12 + 24.0 * float(j + d[1]) / n
				qq.append(Vector3(x, height_at(x, z) + 0.07, z))
			for idx in [0, 1, 2, 0, 2, 3]:
				var vq: Vector3 = qq[idx]
				st2.set_uv(Vector2(vq.x, vq.z))   # metres; the material applies 1/tile_m
				st2.add_vertex(vq)
	st2.generate_normals()
	pz.mesh = st2.commit()
	pz.material_override = get_mat("cobble_road")
	add_child(pz)


func _backdrop() -> void:
	var bp := "res://assets/environment/backdrop/"
	if ResourceLoader.exists(bp + "horizon_ring.glb"):
		var r: Node3D = (load(bp + "horizon_ring.glb") as PackedScene).instantiate()
		var hmat := ShaderMaterial.new()
		hmat.shader = load("res://shaders/env/horizon_terrain.gdshader")
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = hmat
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
	if not FileAccess.file_exists(bp + "backdrop.json"):
		return
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(bp + "backdrop.json"))
	for lm in j["landmarks"]:
		if not lm["visible_from_walls"] is bool or not lm["visible_from_walls"]:
			continue
		if not ResourceLoader.exists(lm["glb"]):
			continue
		var n := inst(lm["glb"])
		var p: Array = lm["pos_godot"]
		n.position = Vector3(p[0], p[1], p[2])
		add_child(n)


# ---------------------------------------------------------------- light
func _lights(kind: String) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	sky.sky_material = psm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.fog_enabled = true
	e.fog_aerial_perspective = 0.0
	e.fog_light_color = Color(0.62, 0.66, 0.74)
	e.fog_density = 0.00003
	e.fog_sky_affect = 0.3
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	if kind == "night":
		psm.sky_top_color = Color(0.03, 0.04, 0.09)
		psm.sky_horizon_color = Color(0.22, 0.11, 0.06)
		psm.ground_horizon_color = Color(0.12, 0.07, 0.04)
		psm.ground_bottom_color = Color(0.02, 0.02, 0.02)
		e.ambient_light_energy = 1.4
		sun.light_color = Color(0.6, 0.7, 1.0)
		sun.light_energy = 0.45
		sun.rotation_degrees = Vector3(-38, 150, 0)
		if args.get("burnt", "0") == "1":
			for p in [Vector3(-6, 3, -4), Vector3(-30, 3, 8), Vector3(10, 3, -30), Vector3(-60, 3, -20)]:
				var f := OmniLight3D.new()
				f.light_color = Color(1.0, 0.5, 0.2)
				f.light_energy = 16.0
				f.omni_range = 30.0
				f.position = p
				add_child(f)
	else:
		psm.sky_top_color = Color(0.34, 0.48, 0.72)
		psm.sky_horizon_color = Color(0.70, 0.72, 0.74)
		sun.light_color = Color(1.0, 0.95, 0.86)
		sun.light_energy = 1.4
		sun.rotation_degrees = Vector3(-35, -40, 0)
	env.environment = e
	add_child(env)
	add_child(sun)


func _process(_d: float) -> void:
	frame += 1
	if args.has("shot") and frame == int(args.get("frames", "15")):
		get_viewport().get_texture().get_image().save_png(args["shot"])
		print("ENV_SHOT_SAVED ", args["shot"], " fps=", Engine.get_frames_per_second(), " draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_tree().quit()
