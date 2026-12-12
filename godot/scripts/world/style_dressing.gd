extends Node3D
## Round 2 painted dressing (original MERCY work, metre-scaled, seeded). Belmont-style layering:
##  - a thick dark foreground lip (kerb stones, grass and shrub silhouettes) on the camera side,
##  - camera-side buildings/trees in the view corridor are cut away (no see-through blobs),
##  - clumped per-species trees (olive / cypress / holm oak) with trunks, grass and spring flowers,
##  - far-side facade life: doorways, windows with shutters, beam ends, putlog holes, eaves,
##    wooden ballatoi, outdoor stairs, laundry, baskets, barrels, woodpiles, lanterns,
##  - a wayside cross near the gate road.
## Does not alter OSM footprints or collision.
const Style = preload("res://scripts/world/style_world.gd")
const CORRIDOR_NEAR := 2.6   # metres toward the camera where cut-away starts
const CORRIDOR_FAR := 14.0
var rail: Rail
var env: Node
var level: Node
var rng := RandomNumberGenerator.new()
var batches := {}
var meshes := {}
var mats := {}
var lights_placed := 0
var stats := {"trees": 0, "facades": 0, "hidden": 0, "lip": 0, "eave_full": 0, "eave_trim": 0, "eave_none": 0}
var _rp := PackedVector2Array()
var r3: RefCounted
## The demo town is the raid night (15-demo-spec): no spring flowers, dry straw-olive grass.
## Set false before build() for a daytime/spring visit.
var burning_night := true
var pt: RefCounted   # Round 3 painted trees (painted_trees.gd)
const TREE_KEYS := ["olive", "oak", "cypress", "almond", "chestnut"]

func build(lvl: Node, layout: Dictionary) -> void:
	name = "PaintedDressing"
	level = lvl
	rail = lvl.rail
	env = lvl.env
	rng.seed = 13000310
	for i in 223:
		var q := rail.pos(float(i))
		_rp.append(Vector2(q.x, q.z))
	_make_materials()
	_make_meshes()
	_cut_corridor()
	_collect_building_boxes()
	_trees(layout)
	_hero_trees()
	r3 = preload("res://scripts/world/style_r3.gd").new(self)
	r3.lip()
	r3.frame_edges()
	r3.vista()
	_verges()
	_facades()
	_vcache.clear()   # only needed while sampling facades; do not keep mesh arrays alive
	_props()
	_wayside_cross(18.0)
	_overhead()
	_flush()
	print("STYLE_DRESSING trees=%d facades=%d hidden=%d lip=%d batches=%d lights=%d eaves full/trim/none=%d/%d/%d r3=%s" % [stats.trees, stats.facades, stats.hidden, stats.lip, batches.size(), lights_placed, stats.eave_full, stats.eave_trim, stats.eave_none, str(r3.stats)])
	print("TREE_BOUNDS buildings=%d rejected=%d" % [int(stats.get("building_boxes", 0)), int(stats.get("tree_rejects", 0))])

# ------------------------------------------------------------------ materials / meshes
func _mat(key: String, label: String, col: Color, family := -1) -> ShaderMaterial:
	var m := Style.material(label)
	m.set_shader_parameter("pigment", col)
	if family >= 0:
		m.set_shader_parameter("family", family)
		Style._drawn(m, family, label)
	mats[key] = m
	return m

func _make_materials() -> void:
	_mat("leaf", "foliage", Color(1, 1, 1))
	_mat("leaf_dark", "foliage", Color(0.42, 0.40, 0.46))
	_mat("bark", "bark", Color("4f463d"), 13)      # Round 3: painted bark (fissures, knots, ink)
	_mat("olive_bark", "bark", Color("6a645a"), 13) # olive: grey, fissured
	for k in ["bark", "olive_bark"]:
		(mats[k] as ShaderMaterial).set_shader_parameter("sway", 1.0)
	_mat("cypress_core", "foliage", Color(0.11, 0.15, 0.10)) # v0.5: lifted
	var mass := preload("res://shaders/style/silhouette_mass.gdshader")
	for k in ["sil_bark", "sil_bark_fade"]:
		var sm := ShaderMaterial.new()
		sm.shader = mass
		sm.set_shader_parameter("pigment", Color(0.11, 0.09, 0.12)) # v0.5: was 0.045 (pure black)
		sm.set_shader_parameter("catch_amt", 0.12)
		sm.set_shader_parameter("edge_fade", 1.0 if k.ends_with("fade") else 0.0)
		mats[k] = sm
	_mat("lip", "lip", Color("6a5646"), 11)
	_mat("lip_bank", "lip_bank", Color("4e4332"), 12) # v0.5: lifted from 2e2a22
	_mat("hole", "hole", Color("3c2c2a"), 10) # v0.5: lifted from 2a1c16
	_mat("wood", "wood", Color("6b5340"))
	_mat("wood_dark", "wood", Color("4a3a2e"))
	# v0.3: door leaves and shutters carry one painted board leaf each (drawn_door.png, mapped per part)
	for dk in [["door", Color("5a4230")], ["shutter", Color("6e5a3e")]]:
		var dm := _mat(dk[0], "wood", dk[1])
		var dt := load("res://assets/environment/drawn/drawn_door.png")
		if dt:
			dm.set_shader_parameter("drawn_paint", dt)
			dm.set_shader_parameter("drawn_on", 1.0)
			dm.set_shader_parameter("drawn_local", 1.0)
			dm.set_shader_parameter("drawn_base_dirt", 0.0)
	_mat("stone", "stone_trim", Color("a89878"), 9)
	_mat("iron", "iron", Color("2f3036"))
	_mat("linen", "plaster_linen", Color("d8cdb4"), 4)
	_mat("linen_red", "plaster_madder", Color("9a3b2c"), 4)
	_mat("linen_blue", "plaster_woad", Color("4b5f86"), 4)
	for k in ["linen", "linen_red", "linen_blue"]:
		(mats[k] as ShaderMaterial).set_shader_parameter("flutter", 1.0)
	_mat("wicker", "wood_wicker", Color("8c6a3e"))
	_mat("coppi", "roof_coppi", Color("8e4c36"), 3)
	_mat("coppi_end", "roof_coppi_end", Color("5a2e22"), 10)
	_mat("reveal", "reveal", Color("2e2420"), 10)
	# TOWN-V06 #4: window openings get a painted recess with a room beyond (some lit, some burning)
	# instead of the flat dark "hole" fill (doorways and putlog holes keep "hole")
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://shaders/env/window_recess.gdshader")
	if not burning_night:
		wm.set_shader_parameter("fire_share", 0.0)
	mats["win"] = wm
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.7, 0.35)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.28)
	glow.emission_energy_multiplier = 1.4
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.95, 0.62, 0.30)   # horn panes lit from inside
	mats["glow"] = glow
	# demo-gaps 2026-12-11 (Jared: "flat flame sprites stuck on wall faces"): the Round-3 flame shader
	# was applied to the lantern's glass box, so every lantern drew a flat flame on the wall. The
	# glass is glass again; a real FireFX lamp flame burns inside it (_lantern).
	var flame := ShaderMaterial.new()
	flame.shader = preload("res://shaders/style/flame.gdshader")
	mats["flame"] = flame

func _make_meshes() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	meshes["box"] = box
	meshes["wedge"] = _wedge_mesh(0.68)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 8
	cyl.rings = 1
	meshes["cyl"] = cyl
	# Round 3: painted-card trees (swept trunks, jagged banded leaf clumps); *_far = LOD
	pt = preload("res://scripts/world/painted_trees.gd").new(self)
	for v in 3:
		for sp in ["olive", "holm_oak", "cypress", "almond"]:
			meshes["%s%d" % [sp, v]] = pt.tree_mesh(sp, v)
			meshes["%s%d_far" % [sp, v]] = pt.tree_mesh(sp, v, true)
	for v in 2:
		meshes["hero_oak%d" % v] = pt.tree_mesh("hero_oak", v)
		meshes["chestnut%d" % v] = pt.tree_mesh("chestnut", v)
		meshes["chestnut%d_far" % v] = pt.tree_mesh("chestnut", v, true)
	meshes["shrub"] = _tree_mesh("shrub", 0)
	meshes["shrub_dark"] = _tree_mesh("shrub_dark", 1)
	meshes["grass"] = _grass_mesh(Color(0.20, 0.18, 0.09), Color(0.52, 0.47, 0.24), mats.leaf) if burning_night \
		else _grass_mesh(Color(0.14, 0.19, 0.09), Color(0.38, 0.46, 0.20), mats.leaf)
	meshes["grass_dark"] = _grass_mesh(Color(0.14, 0.12, 0.15), Color(0.26, 0.22, 0.20), mats.leaf)
	meshes["flowers"] = _flower_mesh()
	# v0.4: hand-painted foliage sprites (AI-generated, edited) replace the procedural card trees
	# where a painting exists; hero oaks and bare chestnuts stay procedural.
	var ps := preload("res://scripts/world/painted_sprites.gd")
	for v in 3:
		for sp in ps.TREES:
			var m: ArrayMesh = ps.sprite(sp, v)
			if m != null:
				meshes["%s%d" % [sp, v]] = m
				meshes["%s%d_far" % [sp, v]] = m
	for k in ps.SMALL:
		var m2: ArrayMesh = ps.sprite(ps.SMALL[k], 0)
		if m2 != null:
			meshes[k] = m2
	ps.clear_cache()
## Append a displaced low-poly blob to SurfaceTool with vertex colour shading.
func _blob(st: SurfaceTool, c: Vector3, r: Vector3, col_lo: Color, col_hi: Color, h0: float, h1: float, center: Vector3, seed_i: int) -> void:
	var rings := 5
	var segs := 9
	var pts := []
	for i in rings + 1:
		var row := []
		var th := PI * float(i) / rings
		for j in segs:
			var ph := TAU * float(j) / segs + float(seed_i) * 0.7
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var bump := 0.82 + 0.36 * fposmod(sin(float(seed_i * 31 + i * 7 + j * 13)) * 43758.5453, 1.0)
			row.append(d * r * bump)
		pts.append(row)
	for i in rings:
		for j in segs:
			var q := [pts[i][j], pts[i][(j + 1) % segs], pts[i + 1][(j + 1) % segs], pts[i + 1][j]]
			for idx in [0, 1, 2, 0, 2, 3]:
				var lp: Vector3 = q[idx]
				var wp := c + lp
				var t := clampf((wp.y - h0) / maxf(h1 - h0, 0.01), 0.0, 1.0)
				var outward := clampf((wp - center).normalized().dot(lp.normalized()) * 0.5 + 0.5, 0.0, 1.0)
				var col := col_lo.lerp(col_hi, clampf(t * 0.65 + outward * 0.45, 0.0, 1.0))
				st.set_color(col)
				st.set_normal(((wp - center).normalized() * 0.6 + lp.normalized() * 0.4).normalized())
				st.add_vertex(wp)

func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.y) > 0.9 else Vector3.UP).normalized()
	var up := side.cross(axis)
	var n := 6
	for j in n:
		var a0 := TAU * j / n
		var a1 := TAU * (j + 1) / n
		var d0 := side * cos(a0) + up * sin(a0)
		var d1 := side * cos(a1) + up * sin(a1)
		var q := [a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb]
		var nn := [d0, d1, d1, d0]
		for idx in [0, 2, 1, 0, 3, 2]:
			st.set_color(Color.WHITE)
			st.set_normal(nn[idx])
			st.add_vertex(q[idx])

func _tree_mesh(kind: String, variant: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind) + variant * 977
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo: Color
	var hi: Color
	if kind == "olive":
		lo = Color(0.17, 0.21, 0.18); hi = Color(0.40, 0.45, 0.37)   # silver-green, never white
		# twisted, split trunk
		var base := Vector3.ZERO
		for k in 2 + variant % 2:
			var lean := Vector3(r.randf_range(-0.8, 0.8), 0, r.randf_range(-0.8, 0.8))
			var mid := base + Vector3(lean.x * 0.5, 1.0, lean.z * 0.5)
			var top := base + Vector3(lean.x, 2.1 + r.randf() * 0.5, lean.z)
			_limb(wood, base, mid, 0.26, 0.17)
			_limb(wood, mid, top, 0.17, 0.09)
		var center := Vector3(0, 2.8, 0)
		for b in 15:
			var lobe := Vector3(r.randf_range(-2.3, 2.3), r.randf_range(-0.5, 0.9), r.randf_range(-1.6, 1.6))
			_blob(leaves, center + lobe, Vector3(1, 0.62, 1) * r.randf_range(0.55, 0.95), lo, hi, 1.8, 3.9, center, b + variant * 40)
	elif kind == "holm_oak":
		lo = Color(0.10, 0.15, 0.10); hi = Color(0.24, 0.32, 0.18)   # dark holm-oak green (v0.5 lifted)
		_limb(wood, Vector3.ZERO, Vector3(0.1, 2.2, 0), 0.32, 0.22)
		_limb(wood, Vector3(0.1, 1.9, 0), Vector3(1.1, 3.0, 0.3), 0.15, 0.08)
		_limb(wood, Vector3(0.1, 2.0, 0), Vector3(-0.9, 3.2, -0.4), 0.15, 0.08)
		var center := Vector3(0, 4.0, 0)
		var h := 1.0 + variant * 0.15
		for b in 22:
			var dir := Vector3(r.randf_range(-1, 1), r.randf_range(-0.6, 1), r.randf_range(-1, 1)).normalized()
			_blob(leaves, center + dir * Vector3(2.3, 1.7 * h, 2.1) * r.randf_range(0.4, 1.0), Vector3.ONE * r.randf_range(0.75, 1.15), lo, hi, 2.4, 6.2, center, b + variant * 50)
	elif kind == "cypress":
		# smooth flame silhouette: a lathed body whose radius swells in painted foliage clumps,
		# widest a third of the way up and drawn to a soft point (no faceted cones)
		lo = Color(0.10, 0.14, 0.09); hi = Color(0.22, 0.30, 0.15) # v0.5: lifted
		_limb(wood, Vector3.ZERO, Vector3(0, 1.0, 0), 0.2, 0.16)
		var height := 9.0 + variant * 1.4
		var rmax := 0.68 + variant * 0.06
		var bend := r.randf_range(-0.2, 0.2)
		var rings := 30
		var segs := 14
		var ph := r.randf() * TAU
		var grid: Array = []
		for i in rings + 1:
			var t := float(i) / rings
			var prof := sqrt(t / 0.3) if t < 0.3 else pow((1.0 - t) / 0.7, 0.85)
			var row: Array = []
			for j in segs:
				var a := TAU * float(j) / segs
				var clump := 0.86 + 0.2 * absf(sin(t * height * 1.15 + a * 2.0 + ph)) + 0.06 * sin(a * 3.0 + t * 20.0)
				var rad := rmax * prof * clump
				var cpos := Vector3(sin(t * 2.6) * bend, 0.6 + t * height, 0)
				var dir := Vector3(cos(a), 0, sin(a))
				var nrm := (dir + Vector3.UP * (0.25 if t > 0.3 else -0.1)).normalized()
				var shade := clampf(0.35 + 0.45 * (clump - 0.86) / 0.26 + 0.25 * t, 0.0, 1.0)
				row.append([cpos + dir * rad, nrm, lo.lerp(hi, shade)])
			grid.append(row)
		for i in rings:
			for j in segs:
				var q := [grid[i][j], grid[i + 1][j], grid[i + 1][(j + 1) % segs], grid[i][j], grid[i + 1][(j + 1) % segs], grid[i][(j + 1) % segs]]
				for v in q:
					leaves.set_color(v[2])
					leaves.set_normal(v[1])
					leaves.add_vertex(v[0])
	else:
		lo = Color(0.10, 0.14, 0.10) if kind == "shrub" else Color(0.06, 0.06, 0.07)
		hi = Color(0.33, 0.40, 0.24) if kind == "shrub" else Color(0.16, 0.15, 0.16)
		var center := Vector3(0, 0.45, 0)
		for b in 9:
			var lobe := Vector3(r.randf_range(-0.6, 0.6), r.randf_range(0.0, 0.35), r.randf_range(-0.45, 0.45))
			_blob(leaves, center + lobe, Vector3.ONE * r.randf_range(0.35, 0.55), lo, hi, 0.0, 1.0, center, b + variant * 70)
	var mesh := ArrayMesh.new()
	leaves.commit(mesh)
	mesh.surface_set_material(0, mats.leaf)
	if kind in ["olive", "holm_oak", "cypress"]:
		wood.commit(mesh)
		mesh.surface_set_material(1, mats.olive_bark if kind == "olive" else mats.bark)
	return mesh

func _grass_mesh(base_col: Color, tip_col: Color, m: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = base_col.to_rgba32()
	for j in r.randi_range(22, 40):
		var a := r.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.18)
		var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.08, 0.34)
		var h := r.randf_range(0.12, 0.5) * (1.0 - root.length() * 2.0)
		var w := Vector3(-sin(a), 0, cos(a)) * 0.035
		var mid := root + lean * 0.4 + Vector3.UP * h * 0.6
		var tip := root + lean + Vector3.UP * h
		var tint := r.randf_range(0.8, 1.15)
		for tri in [[root - w, root + w, mid + w * 0.6], [root - w, mid + w * 0.6, mid - w * 0.6], [mid - w * 0.6, mid + w * 0.6, tip]]:
			for p in tri:
				# Round 3c: ink-dark roots melt into the ground; lit tips vary per blade
				var k := clampf(p.y / maxf(h, 0.01), 0.0, 1.0)
				st.set_color((base_col * 0.35).lerp(base_col, smoothstep(0.0, 0.35, k)).lerp(tip_col * tint, smoothstep(0.4, 1.0, k)))
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh

func _flower_mesh() -> ArrayMesh:
	# March meadow: daisies, yellow, violet anemones and a few red anemones on short stems.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 1300
	var cols := [Color(0.96, 0.94, 0.86), Color(0.98, 0.82, 0.24), Color(0.60, 0.42, 0.82), Color(0.86, 0.22, 0.16), Color(0.96, 0.94, 0.86)]
	for k in 11:
		var p := Vector3(r.randf_range(-0.3, 0.3), r.randf_range(0.10, 0.26), r.randf_range(-0.3, 0.3))
		var col: Color = cols[k % cols.size()]
		var rad := r.randf_range(0.035, 0.06)
		for j in 5:
			var a0 := TAU * j / 5.0
			var a1 := a0 + TAU / 10.0
			var a2 := a0 + TAU / 5.0
			for q in [p, p + Vector3(cos(a0), 0.25, sin(a0)) * rad * 0.5, p + Vector3(cos(a1), 0.15, sin(a1)) * rad, p, p + Vector3(cos(a1), 0.15, sin(a1)) * rad, p + Vector3(cos(a2), 0.25, sin(a2)) * rad * 0.5]:
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.add_vertex(q)
		var stem := Vector3(0.006, 0, 0)
		for q in [Vector3(p.x, 0, p.z) - stem, Vector3(p.x, 0, p.z) + stem, p + stem, Vector3(p.x, 0, p.z) - stem, p + stem, p - stem]:
			st.set_color(Color(0.25, 0.35, 0.15))
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	var mesh := st.commit()
	var m := Style.material("foliage_flowers")
	m.set_shader_parameter("pigment", Color(1, 1, 1))
	mesh.surface_set_material(0, m)
	return mesh

# ------------------------------------------------------------------ batching
func _put(key: String, p: Vector3, scale: Vector3, yaw: float, span := 32.0, basis_override = null) -> void:
	# env-assets pass (Jared: "spring flowers on a burning night"): the raid night has no flowers;
	# grass uses the dry late-summer palette (see burning_night).
	if burning_night and key == "flowers":
		return
	var chunk := Vector2i(floori(p.x / span), floori(p.z / span))
	var id := key + str(chunk)
	# v0.3 perf: trees farther than SHADOW_TREE_DIST from the lane go into separate batches that do
	# not cast shadows (their shadows land on vista ground nobody reads; the leaf cards' discard made
	# the shadow pass one of the biggest GPU costs on the target iGPU).
	if _is_tree_key(key) and _rail_dist(p) > SHADOW_TREE_DIST:
		id += "|nsh"
	if not batches.has(id):
		batches[id] = {"key": key, "transforms": [], "noshadow": id.ends_with("|nsh")}
	var b: Basis = basis_override if basis_override != null else Basis(Vector3.UP, yaw).scaled(scale)
	batches[id].transforms.append(Transform3D(b, p))

const SHADOW_TREE_DIST := 13.0

func _is_tree_key(k: String) -> bool:
	return TREE_KEYS.any(func(s): return k.begins_with(s) or k.begins_with("holm_" + s) or k.begins_with("hero_" + s))

func _rail_dist(p: Vector3) -> float:
	var pp := Vector2(p.x, p.z)
	var d := INF
	for i in range(0, _rp.size(), 2):
		d = minf(d, pp.distance_squared_to(_rp[i]))
	return sqrt(d)

## A box with its own material, batched by material key (scale = size).
## Unit voussoir: a trapezoid prism (inner face narrower by `ratio`), centred, y = radial, z = depth.
## Adjacent wedges meet along radial joints, so an arch ring reads as one continuous band of stone
## instead of a staircase of square boxes (release-v02c slice_02 doorway).
static func _wedge_mesh(ratio: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hi := 0.5
	var lo := 0.5 * ratio
	var v := [
		Vector3(-lo, -0.5, 0.5), Vector3(lo, -0.5, 0.5), Vector3(hi, 0.5, 0.5), Vector3(-hi, 0.5, 0.5),
		Vector3(-lo, -0.5, -0.5), Vector3(lo, -0.5, -0.5), Vector3(hi, 0.5, -0.5), Vector3(-hi, 0.5, -0.5)]
	var faces := [[0, 1, 2, 3], [5, 4, 7, 6], [3, 2, 6, 7], [4, 5, 1, 0], [1, 5, 6, 2], [4, 0, 3, 7]]
	for fc in faces:
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(v[fc[idx]].x + 0.5, v[fc[idx]].y + 0.5))
			st.add_vertex(v[fc[idx]])
	st.generate_normals()
	return st.commit()

func _part(mat_key: String, p: Vector3, size: Vector3, basis: Basis, mesh_key := "box") -> void:
	var key := mesh_key + "|" + mat_key
	if not meshes.has(key):
		var m: Mesh = meshes[mesh_key].duplicate()
		m.surface_set_material(0, mats[mat_key])
		meshes[key] = m
	_put(key, p, Vector3.ONE, 0.0, 24.0, basis * Basis.from_scale(size))

func _flush() -> void:
	for id in batches:
		var b: Dictionary = batches[id]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[b.key]
		var k: String = b.key
		var xf: Array = b.transforms
		# TOWN-V06 perf: grass batches are shuffled (fixed seed) so Settings can thin them evenly with
		# visible_instance_count per preset (group density_grass; the foreground lip grass alone
		# measured 3.7 ms GPU on the Iris Xe at u66)
		var thin := k.contains("grass")
		if thin:
			var rs := RandomNumberGenerator.new()
			rs.seed = hash(id)
			for i in range(xf.size() - 1, 0, -1):
				var j := rs.randi_range(0, i)
				var tmp = xf[i]
				xf[i] = xf[j]
				xf[j] = tmp
		mm.instance_count = xf.size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, xf[i])
		var n := MultiMeshInstance3D.new()
		n.name = k.replace("|", "_")
		n.multimesh = mm
		if thin:
			n.add_to_group("density_grass")
			n.set_meta("full_count", mm.instance_count)
			mm.visible_instance_count = Settings.thin_count(mm.instance_count)
		n.set_meta("key", k)
		if k.contains("lip"):
			n.name = "lip_" + n.name
		var is_tree := TREE_KEYS.any(func(s): return k.begins_with(s) or k.begins_with("holm_" + s) or k.begins_with("hero_" + s))
		n.visibility_range_end = 170.0 if is_tree else 70.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_tree and not b.get("noshadow", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if is_tree:
			n.extra_cull_margin = 3.0   # clump cards are re-oriented in the vertex shader
		add_child(n)
		# LOD: half-density clumps beyond 55 m (same transforms)
		if is_tree and meshes.has(k + "_far"):
			n.visibility_range_end = 58.0
			n.visibility_range_end_margin = 3.0
			n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			var f := MultiMeshInstance3D.new()
			var fm := MultiMesh.new()
			fm.transform_format = MultiMesh.TRANSFORM_3D
			fm.mesh = meshes[k + "_far"]
			fm.instance_count = mm.instance_count
			for i in mm.instance_count:
				fm.set_instance_transform(i, mm.get_instance_transform(i))
			f.multimesh = fm
			f.name = n.name + "_far"
			f.visibility_range_begin = 58.0
			f.visibility_range_begin_margin = 3.0
			f.visibility_range_end = 170.0
			f.extra_cull_margin = 3.0
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(f)

# ------------------------------------------------------------------ helpers
func _nearest(p: Vector3) -> float:
	var pp := Vector2(p.x, p.z)
	var best := 0
	var dist := INF
	for i in _rp.size():
		var d := pp.distance_squared_to(_rp[i])
		if d < dist:
			dist = d
			best = i
	var fine := float(best)
	for k in 9:
		var uu := clampf(best - 1.0 + k * 0.25, 0.0, 222.0)
		var q := rail.pos(uu)
		var d := pp.distance_squared_to(Vector2(q.x, q.z))
		if d < dist:
			dist = d
			fine = uu
	return fine

func _lateral(p: Vector3) -> Vector2:
	var u := _nearest(p)
	var rp := rail.pos(u)
	var off := Vector3(p.x - rp.x, 0, p.z - rp.z)
	return Vector2(u, off.dot(rail.side(u)))

func _ground(p: Vector3) -> float:
	return env.height_at(p.x, p.z)

# ------------------------------------------------------------------ corridor cut-away
func _cut_corridor() -> void:
	# Camera-side buildings that would stand between the lens and the lane are cut away entirely
	# (Belmont-style cutaway). Their collision stays; nothing is see-through.
	for n in env.get_children():
		if not n is Node3D or n == self:
			continue
		var path := str(n.scene_file_path).to_lower()
		if not (path.contains("house") or path.contains("farmhouse") or path.contains("mason")):
			continue
		var box := _world_box(n)
		if box.size == Vector3.ZERO:
			continue
		var hit := false
		for k in 9:
			var c := box.position + Vector3(box.size.x * (k % 3) / 2.0, 0, box.size.z * (k / 3) / 2.0)
			var lu := _lateral(c)
			if lu.y > CORRIDOR_NEAR and lu.y < CORRIDOR_FAR and lu.x > 0.5 and lu.x < 221.0:
				hit = true
				break
		if hit:
			n.visible = false
			n.set_meta("style_cutaway", true)
			stats.hidden += 1

func _world_box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

# ------------------------------------------------------------------ trees
## TOWN-V06 (Jared: "trees intersect houses"): every tree is checked against the footprint of every
## building (house / farmhouse / mason / tower / church kit pieces), grown by the tree's canopy
## radius. Pure function so tests/test_tree_bounds.gd can check it without the level.
const BUILDING_KEYS := ["house", "farmhouse", "mason", "tower", "church", "chapel", "gate"]
const CANOPY_R := 2.4      # canopy radius in metres at tree scale 1.0
var building_boxes: Array = []   # Array[AABB], world space

func _collect_building_boxes() -> void:
	building_boxes.clear()
	for n in env.get_children():
		if not n is Node3D or n == self:
			continue
		var path := str(n.scene_file_path).to_lower()
		var hit := false
		for k in BUILDING_KEYS:
			if path.get_file().contains(k):
				hit = true
				break
		if not hit:
			continue
		var box := _world_box(n)
		if box.size != Vector3.ZERO:
			building_boxes.append(box)
	stats["building_boxes"] = building_boxes.size()

static func tree_hits_building(p: Vector3, canopy_r: float, boxes: Array) -> bool:
	for b in boxes:
		var box: AABB = b
		# only buildings that stand above the tree's base can intersect its canopy / trunk
		if box.end.y < p.y + 1.0 or box.position.y > p.y + 12.0:
			continue
		var dx := maxf(maxf(box.position.x - p.x, 0.0), p.x - box.end.x)
		var dz := maxf(maxf(box.position.z - p.z, 0.0), p.z - box.end.z)
		if dx * dx + dz * dz < canopy_r * canopy_r:
			return true
	return false

func _tree_clear(p: Vector3, s: float) -> bool:
	if tree_hits_building(p, CANOPY_R * s, building_boxes):
		stats["tree_rejects"] = int(stats.get("tree_rejects", 0)) + 1
		return false
	return true

func _trees(layout: Dictionary) -> void:
	var cands: Array = []
	for v in layout.vegetation:
		if v.sp not in ["olive", "cypress", "holm_oak"]:
			continue
		var p := Vector3(v.pos[0], v.pos[1], v.pos[2])
		var lu := _lateral(p)
		var d := absf(lu.y)
		if lu.y > -3.5 and lu.y < CORRIDOR_FAR + 4.0:
			continue   # never between camera and lane: no faded canopies over the street
		if d > 140.0:
			continue
		v["d"] = d
		cands.append(v)
	cands.sort_custom(func(a, b): return a.d < b.d)
	for v in cands:
		if stats.trees >= 230:
			break
		var p := Vector3(v.pos[0], v.pos[1], v.pos[2])
		p.y = _ground(p)
		if not _tree_clear(p, float(v.s)):
			continue
		_tree(p, str(v.sp), float(v.s))
	for piece in layout.pieces:
		if piece.piece == "monteriggioni_garden":
			var gp := Vector3(piece.pos[0], piece.pos[1], piece.pos[2])
			if _lateral(gp).y < -3.0 and _tree_clear(Vector3(gp.x, _ground(gp), gp.z), 0.9):
				_tree(gp, "olive", 0.9)

## Round 3: one big characterful hero tree per outdoor area, just behind the lane so its trunk,
## limbs and clumps dominate and frame the shot (BC method). u = rail distance.
## v0.3: kept >= 4 m (along the rail) from the wayside crucifixes at u 8 / 134 / 187 so no trunk
## or limb crosses them (lead review: the slice_01 cross clipped the oak trunk).
const HERO_TREES := [[13.0, -5.4], [31.0, -6.0], [97.0, -6.5], [146.0, -5.8], [192.5, -6.2]]
func _hero_trees() -> void:
	for i in HERO_TREES.size():
		var h: Array = HERO_TREES[i]
		var p := rail.pos(float(h[0]), float(h[1]))
		p.y = _ground(p) - 0.15
		# TOWN-V06: a hero canopy is ~2x a field tree; step it along the rail until it clears houses
		var tries := 0
		while tree_hits_building(p, CANOPY_R * 1.6, building_boxes) and tries < 6:
			tries += 1
			p = rail.pos(float(h[0]) + (1.5 * tries if tries % 2 == 1 else -1.5 * tries), float(h[1]))
			p.y = _ground(p) - 0.15
		if tries >= 6:
			stats["tree_rejects"] = int(stats.get("tree_rejects", 0)) + 1
			continue
		_put("hero_oak%d" % (i % 2), p, Vector3.ONE * rng.randf_range(0.95, 1.08), rng.randf_range(-0.4, 0.4) + PI * 0.5, 48.0)
		stats.trees += 1

func _tree(p: Vector3, species: String, s: float) -> void:
	var v := rng.randi() % 3
	# March 1300: some orchard olives are almonds in white blossom; some far holm oaks are
	# chestnuts still bare (fine twig silhouettes)
	var roll := rng.randf()
	if species == "olive" and roll < 0.14:
		species = "almond"
	elif species == "holm_oak" and roll < 0.12:
		species = "chestnut"
		v = v % 2
	var sc := s * rng.randf_range(0.85, 1.15)
	p.y = _ground(p)
	_put("%s%d" % [species, v], p, Vector3.ONE * sc, rng.randf() * TAU, 48.0)
	stats.trees += 1
	# base: grass clumps and spring flowers
	for k in 5:
		var q := p + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
		q.y = _ground(q)
		_put("grass", q, Vector3.ONE * rng.randf_range(0.7, 1.3), rng.randf() * TAU)
		if k % 2 == 0:
			_put("flowers", q + Vector3(0.2, 0, 0.1), Vector3.ONE * rng.randf_range(0.8, 1.3), rng.randf() * TAU)

# ------------------------------------------------------------------ foreground lip
func _lip() -> void:
	var u := 0.0
	while u < 222.0:
		var step := rng.randf_range(0.7, 1.15)
		var lat := 3.5 + rng.randf_range(-0.08, 0.1)
		var top := rail.ground(u) + 0.14 + rng.randf_range(-0.03, 0.05)
		var depth := 4.0
		var t := rail.tangent(u)
		var b := Basis.looking_at(t, Vector3.UP).rotated(Vector3.UP, rng.randf_range(-0.04, 0.04))
		# kerb stone on the lane edge, and a dark bank falling toward the lens beneath it
		var p := rail.pos(u + step * 0.5, lat)
		_part("lip", Vector3(p.x, top - depth * 0.5, p.z), Vector3(0.7, depth, step - 0.04), b)
		var bank := rail.pos(u + step * 0.5, lat + 3.2)
		_part("lip_bank", Vector3(bank.x, top - 0.12 - depth * 0.5, bank.z), Vector3(5.6, depth, step + 0.1), b)
		stats.lip += 1
		# grass silhouettes on top of the lip
		for k in 2:
			var g := rail.pos(u + rng.randf() * step, lat + rng.randf_range(-0.35, 0.3))
			g.y = top - 0.02
			_put("lip_grass_dark", g, Vector3(1, rng.randf_range(0.45, 0.85), 1), rng.randf() * TAU, 8.0)
		if rng.randf() < 0.14:
			var sp := rail.pos(u, lat + 0.15)
			sp.y = top - 0.05
			_put("lip_shrub_dark", sp, Vector3(rng.randf_range(0.7, 1.1), rng.randf_range(0.42, 0.62), rng.randf_range(0.7, 1.0)), rng.randf() * TAU, 8.0)
		u += step
	meshes["lip_grass_dark"] = meshes["grass_dark"]
	meshes["lip_shrub_dark"] = meshes["shrub_dark"]

func _verges() -> void:
	# far verge at the foot of the facades and the near verge just inside the lip
	for i in 1500:
		var u := rng.randf_range(0, 222)
		var near_verge := i % 3 == 0
		var lat := rng.randf_range(-5.5, -2.7) if not near_verge else rng.randf_range(2.75, 3.2)
		var p := rail.pos(u, lat)
		p.y = maxf(_ground(p), rail.ground(u) - 0.3)
		# v0.3: the near verge stays below the sight line to Elias's feet (blades <= 0.5 m * 0.62 = 0.31 m)
		_put("grass", p, Vector3.ONE * (rng.randf_range(0.4, 0.62) if near_verge else rng.randf_range(0.5, 1.1)), rng.randf() * TAU)
		if i % 4 == 0:
			_put("flowers", p, Vector3.ONE * rng.randf_range(0.7, 1.2), rng.randf() * TAU)

# ------------------------------------------------------------------ facades
func _facades() -> void:
	for n in env.get_children():
		if not n is Node3D or not n.visible:
			continue
		var path := str(n.scene_file_path).to_lower()
		if not (path.contains("house") or path.contains("farmhouse")):
			continue
		var box := _world_box(n)
		if box.size == Vector3.ZERO:
			continue
		var lu := _lateral(box.get_center())
		if lu.y > -1.5 or lu.y < -52.0 or lu.x < 1.0 or lu.x > 221.0:
			continue
		_dress_house(n as Node3D, lu.x)

func _dress_house(n: Node3D, u: float) -> void:
	# v0.3: a dressed house keeps its eave, beam ends and openings (batched in PaintedDressing, which
	# never fades), so the house itself must never fade either, or the dressing floats in mid-air
	# (lead review: the "floating dark slab" at the top of slice_05/06). Dressed houses stand on the
	# far side of the lane and cannot really occlude it; OccluderFade skips them.
	n.set_meta("style_dressed", true)
	# local AABB of the whole instance in its own frame
	var inv := n.global_transform.affine_inverse()
	var lb := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = inv * (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		lb = b if first else lb.merge(b)
		first = false
	var to_cam := rail.side(u)
	var gb := n.global_transform.basis.orthonormalized()
	var faces := [[Vector3.RIGHT, Vector3.BACK], [Vector3.LEFT, Vector3.FORWARD], [Vector3.BACK, Vector3.LEFT], [Vector3.FORWARD, Vector3.RIGHT]]
	var best: Array = faces[0]
	var bd := -2.0
	for f in faces:
		var d: float = (gb * (f[0] as Vector3)).dot(to_cam)
		if d > bd:
			bd = d
			best = f
	if bd < 0.45:
		return
	var nrm_l: Vector3 = best[0]
	var along_l: Vector3 = best[1]
	var half := lb.size * 0.5
	var c := lb.get_center()
	var face_c := c + nrm_l * absf(nrm_l.dot(half))
	var width := absf(along_l.dot(lb.size))
	var nrm: Vector3 = (gb * nrm_l).normalized()
	var along: Vector3 = (gb * along_l).normalized()
	var origin: Vector3 = n.global_transform * Vector3(face_c.x, lb.position.y, face_c.z)
	var ground := _ground(origin)
	origin.y = ground
	var height := lb.end.y + n.global_position.y - ground
	var eave := height - 0.22 * minf(lb.size.x, lb.size.z)
	var fb := Basis(along, Vector3.UP, nrm)   # x along facade, z out of the facade
	var h := hash(str(n.get_path()))
	var r := RandomNumberGenerator.new()
	r.seed = h
	stats.facades += 1
	var at := func(x: float, y: float, z: float) -> Vector3:
		return origin + along * x + Vector3.UP * y + nrm * z
	var floors := clampi(int((eave - 0.4) / 3.1), 1, 4)
	# v0.3 (lead review): the eave only runs where a wall actually reaches eave height at the front.
	# The AABB of a house with a lower wing / gate / tower used to give one long sporto hanging over
	# the low part and the sky (slice_06). Span = parts whose top reaches the eave and whose front
	# face is within 1 m of the facade plane; none -> no eave.
	var eave_l := lb.end.y - 0.22 * minf(lb.size.x, lb.size.z)
	var ex0 := INF
	var ex1 := -INF
	# houses are single merged meshes: per 0.5 m bin along the facade, the top of the FRONT WALL, i.e.
	# the highest outward-facing, near-vertical triangle lying within 0.6 m of the facade plane that
	# covers the bin. The eave only runs over bins whose wall reaches eave height (no recessed fronts,
	# no roof slopes, no lower wings).
	const BIN := 0.5
	var nb := int(ceil(width / BIN)) + 1
	var top := PackedFloat32Array()
	top.resize(nb)
	top.fill(-INF)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf: Transform3D = inv * m.global_transform
		var tv := _mesh_tris(m.mesh)
		var i := 0
		while i + 2 < tv.size():
			var a: Vector3 = xf * tv[i]
			var b2: Vector3 = xf * tv[i + 1]
			var c2: Vector3 = xf * tv[i + 2]
			i += 3
			var nn := (b2 - a).cross(c2 - a)
			if nn.length_squared() < 1e-8:
				continue
			nn = nn.normalized()
			if absf(nn.dot(nrm_l)) < 0.85:
				continue   # not a wall facing the camera side
			var dmin := minf((a - face_c).dot(nrm_l), minf((b2 - face_c).dot(nrm_l), (c2 - face_c).dot(nrm_l)))
			if dmin < -0.6:
				continue
			var s0 := minf((a - face_c).dot(along_l), minf((b2 - face_c).dot(along_l), (c2 - face_c).dot(along_l))) + width * 0.5
			var s1 := maxf((a - face_c).dot(along_l), maxf((b2 - face_c).dot(along_l), (c2 - face_c).dot(along_l))) + width * 0.5
			var ty := maxf(a.y, maxf(b2.y, c2.y))
			for k in range(maxi(int(floor(s0 / BIN + 0.25)), 0), mini(int(ceil(s1 / BIN - 0.25)), nb)):
				if ty > top[k]:
					top[k] = ty
	var runs: Array = []
	var k0 := -1
	for k in nb + 1:
		var tall := k < nb and top[k] >= eave_l - 0.3
		if tall and k0 < 0:
			k0 = k
		elif not tall and k0 >= 0:
			runs.append([maxf(k0 * BIN - width * 0.5, -width * 0.5), minf(k * BIN - width * 0.5, width * 0.5)])
			k0 = -1
	var covered := 0.0
	if OS.has_environment("MERCY_EAVE_DEBUG"):
		print("EAVE ", n.name, " u=%.1f w=%.1f eave_l=%.2f lb=%s runs=%s" % [u, width, eave_l, lb, runs])
	for rn in runs:
		if rn[1] - rn[0] > 0.8:
			_sporto(at, fb, rn[0], rn[1], eave, r)
			covered += rn[1] - rn[0]
			ex0 = minf(ex0, rn[0])
			ex1 = maxf(ex1, rn[1])
	if covered > width - 0.3:
		stats.eave_full += 1
	elif covered > 0.0:
		stats.eave_trim += 1
	else:
		stats.eave_none += 1
	_facade_body(at, fb, width, eave, floors, r, u, ex0, ex1)


## Triangle corner positions of a mesh (all surfaces, 3 per triangle), cached per resource while
## the facades are sampled for eave spans.
static var _vcache := {}
static func _mesh_tris(m: Mesh) -> PackedVector3Array:
	var id := m.get_rid().get_id()
	if _vcache.has(id):
		return _vcache[id]
	var out := PackedVector3Array()
	for s in m.get_surface_count():
		if m.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_INDEX] != null and (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
			for i in a[Mesh.ARRAY_INDEX]:
				out.append(v[i])
		else:
			out.append_array(v)
	_vcache[id] = out
	return out


func _sporto(at: Callable, fb: Basis, x0: float, x1: float, eave: float, r: RandomNumberGenerator) -> void:
	var width := x1 - x0
	var xc := (x0 + x1) * 0.5
	# Round 3 eaves (sporto): a deep roof edge, 0.95 m out, with tile bedding, a row of coppi ends
	# (alternating channel and cover tiles), rafter ends under it and its cast shadow on the wall.
	var ov := 0.95
	var tilt := r.randf_range(-0.012, 0.012)                  # slight sag: nothing is laser straight
	var efb := fb.rotated(fb.z, tilt)
	_part("wood_dark", at.call(xc, eave - 0.06, ov * 0.5), Vector3(width + 1.2, 0.07, ov), efb)       # planking
	_part("coppi", at.call(xc, eave + 0.04, ov * 0.5 + 0.02), Vector3(width + 1.25, 0.12, ov + 0.06), efb.rotated(efb.x, 0.05))
	var x := x0 - 0.55
	var alt := 0
	while x < x1 + 0.55:
		var cover := alt % 2 == 1
		_part("coppi_end", at.call(x, eave + (0.10 if cover else 0.04), ov + 0.04), Vector3(0.17 if cover else 0.2, 0.1, 0.13) , efb.rotated(efb.x, PI * 0.5), "cyl")
		x += 0.12
		alt += 1
	x = x0 + 0.25
	while x < x1:
		_part("wood_dark", at.call(x, eave - 0.17, ov * 0.45), Vector3(0.13, 0.15, ov * 0.95), fb.rotated(fb.x, 0.06))
		x += r.randf_range(0.5, 0.62)


func _facade_body(at: Callable, fb: Basis, width: float, eave: float, floors: int, r: RandomNumberGenerator, u: float, ex0 := -INF, ex1 := INF) -> void:
	# above the ground floor only the part of the facade that rises to the eave carries openings
	var on_wall := func(px: float, py: float) -> bool:
		return py < 3.0 or (px > ex0 + 0.3 and px < ex1 - 0.3)
	var x := 0.0
	# floor lines: beam ends (and putlog holes in the masonry)
	for f in range(1, floors):
		var fy := 0.4 + f * 3.1
		x = -width * 0.5 + 0.45 + r.randf() * 0.3
		while x < width * 0.5 - 0.3:
			if on_wall.call(x, fy):
				_part("wood_dark", at.call(x, fy, 0.12), Vector3(0.20, 0.22, 0.26), fb)
			x += r.randf_range(0.85, 1.1)
	for k in 6 + r.randi() % 8:
		var px := r.randf_range(-width * 0.45, width * 0.45)
		var py := r.randf_range(1.2, eave - 0.6)
		if on_wall.call(px, py):
			_part("hole", at.call(px, py, 0.015), Vector3(0.14, 0.12, 0.04), fb)
	# windows: per-house rhythm (count, size, arched vs square, shutters)
	var per_floor := 1 + r.randi() % 3
	var arched := r.randf() < 0.5
	var win_w := r.randf_range(0.42, 0.66)
	for f in range(1, floors + 1):
		var wy := 0.4 + f * 3.1 - 1.9
		if wy + 1.2 > eave - 0.3:
			break
		for k in per_floor:
			var wx := (float(k) + 0.5) / per_floor * width - width * 0.5 + r.randf_range(-0.25, 0.25)
			if on_wall.call(wx, wy + 1.0):
				_window(at, fb, wx, wy, win_w, arched, r)
	# ground floor: doorway (arched, stone voussoirs) and maybe a shop opening (bottega)
	var dx := r.randf_range(-width * 0.25, width * 0.25)
	_doorway(at, fb, dx, r)
	# ballatoio (timber gallery) or outdoor stair, never both
	var roll := r.randf()
	if roll < 0.38 and floors >= 2 and width > 4.0 and ex1 - ex0 > width - 0.6:
		_ballatoio(at, fb, width, 0.4 + 3.1, r)
	elif roll < 0.5 and width > 7.5:
		_outdoor_stair(at, fb, width, r)
	# life at the base
	for k in 1 + r.randi() % 3:
		var bx := r.randf_range(-width * 0.45, width * 0.45)
		if absf(bx - dx) < 1.0:
			continue
		var kind := r.randi() % 4
		if kind == 0:
			_barrel(at.call(bx, 0, 0.55))
		elif kind == 1:
			_woodpile(at, fb, bx, r)
		elif kind == 2:
			_basket(at.call(bx, 0, 0.45), r)
		else:
			_barrel(at.call(bx, 0, 0.55))
			_basket(at.call(bx + 0.7, 0, 0.5), r)
	if r.randf() < 0.55:
		_lantern(at.call(dx + 1.0, 2.6, 0.32), fb)

func _window(at: Callable, fb: Basis, x: float, y: float, w: float, arched: bool, r: RandomNumberGenerator) -> void:
	var h := w * 1.5
	_part("win", at.call(x, y + h * 0.5, 0.02), Vector3(w, h, 0.05), fb)
	# deep reveal: 0.2 m stone jambs stand proud of the wall, so the opening reads as a cut
	for s in [-1.0, 1.0]:
		_part("stone", at.call(x + s * (w * 0.5 + 0.07), y + h * 0.5, 0.1), Vector3(0.14, h + 0.05, 0.2), fb)
		_part("reveal", at.call(x + s * (w * 0.5 - 0.02), y + h * 0.5, 0.06), Vector3(0.04, h, 0.12), fb)
	_part("stone", at.call(x, y - 0.05, 0.12), Vector3(w + 0.3, 0.10, 0.26), fb)   # sill
	if arched:
		var wr := w * 0.5 + 0.08
		for k in 7:
			var a := PI * (float(k) + 0.5) / 7.0
			var chord := 2.0 * (wr + 0.08) * sin(PI / 14.0) - 0.01
			_part("stone", at.call(x + cos(a) * wr, y + h + sin(a) * wr, 0.1), Vector3(chord, 0.16, 0.2), fb.rotated(fb.z, a - PI * 0.5), "wedge")
	else:
		_part("wood_dark", at.call(x, y + h + 0.06, 0.05), Vector3(w + 0.3, 0.14, 0.1), fb)   # lintel
	if r.randf() < 0.6:   # one or two shutters open against the wall
		var sx := w * 0.5 + w * 0.26
		_part("shutter", at.call(x - sx, y + h * 0.5, 0.06), Vector3(w * 0.5, h, 0.05), fb)
		if r.randf() < 0.6:
			_part("shutter", at.call(x + sx, y + h * 0.5, 0.06), Vector3(w * 0.5, h, 0.05), fb.rotated(fb.y, PI))

func _doorway(at: Callable, fb: Basis, x: float, r: RandomNumberGenerator) -> void:
	var w := r.randf_range(1.1, 1.6)
	var h := r.randf_range(2.0, 2.4)
	_part("hole", at.call(x, h * 0.5, 0.02), Vector3(w, h, 0.05), fb)
	_part("door", at.call(x - w * 0.25, h * 0.45, 0.03), Vector3(w * 0.48, h * 0.9, 0.05), fb)  # leaf ajar
	# round arch of wedge voussoirs (radial joints) with a taller keystone, deep jambs
	# v0.3: true circular ring of trapezoid wedges, all the same radial depth (keystone only slightly
	# proud), flush with the jamb face; the old alternating-length boxes on an ellipse read as stepped
	# dark stacks floating off the wall.
	var n_v := 11
	var len := 0.32
	var rad := w * 0.5 + len * 0.5
	for k in n_v:
		var a := PI * (float(k) + 0.5) / n_v
		var key := k == n_v / 2
		var l := len + (0.05 if key else 0.0)
		var chord := 2.0 * (rad + l * 0.5) * sin(PI / n_v * 0.5) - 0.012
		_part("stone", at.call(x + cos(a) * (rad + (l - len) * 0.5), h + sin(a) * (rad + (l - len) * 0.5), 0.1), Vector3(chord, l, 0.22), fb.rotated(fb.z, a - PI * 0.5), "wedge")
	for s in [-1, 1]:
		_part("stone", at.call(x + s * (w * 0.5 + 0.13), h * 0.5, 0.1), Vector3(0.26, h, 0.22), fb)
		_part("reveal", at.call(x + s * (w * 0.5 - 0.02), h * 0.5, 0.06), Vector3(0.04, h, 0.12), fb)
	_part("stone", at.call(x, 0.08, 0.45), Vector3(w + 0.5, 0.16, 0.7), fb)   # threshold step

func _ballatoio(at: Callable, fb: Basis, width: float, y: float, r: RandomNumberGenerator) -> void:
	var len := width * r.randf_range(0.5, 0.75)
	var cx := r.randf_range(-width * 0.5 + len * 0.5, width * 0.5 - len * 0.5)
	var depth := 0.95
	_part("wood", at.call(cx, y, depth * 0.5), Vector3(len, 0.10, depth), fb)   # floor
	var x := cx - len * 0.5 + 0.1
	while x <= cx + len * 0.5:
		# brackets (sorgozzoni) under, posts and rail above
		_part("wood_dark", at.call(x, y - 0.45, 0.35), Vector3(0.12, 0.12, 0.95), fb.rotated(fb.x, -0.75))
		_part("wood_dark", at.call(x, y + 0.5, depth - 0.05), Vector3(0.09, 1.0, 0.09), fb)
		x += 1.2
	_part("wood_dark", at.call(cx, y + 1.0, depth - 0.05), Vector3(len, 0.09, 0.09), fb)
	_part("wood", at.call(cx, y + 0.55, depth - 0.04), Vector3(len, 0.05, 0.03), fb)
	# roof on posts over the gallery
	_part("wood_dark", at.call(cx, y + 2.55, depth * 0.55), Vector3(len + 0.3, 0.08, depth + 0.3), fb.rotated(fb.x, 0.22))
	# laundry over the rail: undyed linen, madder, woad
	var cloth := ["linen", "linen_red", "linen", "linen_blue"]
	x = cx - len * 0.4
	for k in 2 + r.randi() % 3:
		if x > cx + len * 0.45:
			break
		var cw := r.randf_range(0.45, 0.9)
		_part(cloth[(k + r.randi()) % cloth.size()], at.call(x + cw * 0.5, y + 0.6, depth + 0.02), Vector3(cw, r.randf_range(0.6, 0.9), 0.02), fb)
		x += cw + r.randf_range(0.1, 0.4)

func _outdoor_stair(at: Callable, fb: Basis, width: float, r: RandomNumberGenerator) -> void:
	var dir := 1.0 if r.randf() < 0.5 else -1.0
	var x0 := -dir * (width * 0.5 - 0.4)
	var steps := 11
	for k in steps:
		var x := x0 + dir * (k * 0.3 + 0.15)
		var top := 0.28 * (k + 1)
		_part("stone", at.call(x, top * 0.5, 0.55), Vector3(0.32, top, 1.0), fb)
	var land_x := x0 + dir * (steps * 0.3 + 0.55)
	_part("stone", at.call(land_x, 0.28 * steps * 0.5, 0.55), Vector3(0.9, 0.28 * steps, 1.0), fb)
	# upper door off the landing
	_part("hole", at.call(land_x, 0.28 * steps + 1.0, 0.02), Vector3(0.85, 2.0, 0.05), fb)
	_part("wood_dark", at.call(land_x, 0.28 * steps + 2.05, 0.06), Vector3(1.1, 0.14, 0.1), fb)

func _barrel(p: Vector3) -> void:
	p.y = _ground(p)
	_part("wood", p + Vector3.UP * 0.42, Vector3(0.62, 0.84, 0.62), Basis(), "cyl")
	for hy in [0.15, 0.69]:
		_part("iron", p + Vector3.UP * hy, Vector3(0.66, 0.05, 0.66), Basis(), "cyl")

func _basket(p: Vector3, r: RandomNumberGenerator) -> void:
	p.y = maxf(p.y, _ground(p))
	var s := r.randf_range(0.45, 0.6)
	_part("wicker", p + Vector3.UP * s * 0.35, Vector3(s, s * 0.7, s), Basis(), "cyl")

func _woodpile(at: Callable, fb: Basis, x: float, r: RandomNumberGenerator) -> void:
	var len := r.randf_range(1.2, 2.0)
	var log_basis := fb * Basis(Vector3(0, 0, 1), PI * 0.5)
	for row in 3:
		for k in 4 - row:
			var p: Vector3 = at.call(x, 0.0, 0.25 + (k + row * 0.5) * 0.23)
			p.y = _ground(p) + 0.11 + row * 0.2
			_part("wood", p, Vector3(0.22, len, 0.22), log_basis, "cyl")

func _lantern(p: Vector3, fb: Basis) -> void:
	# iron wall bracket with a horn-paned lantern
	_part("iron", p + fb.z * -0.16 + Vector3.UP * 0.32, Vector3(0.04, 0.04, 0.36), fb)
	_part("iron", p + Vector3.UP * 0.18, Vector3(0.22, 0.04, 0.22), fb)
	_part("glow", p, Vector3(0.16, 0.26, 0.16), fb)
	_part("iron", p - Vector3.UP * 0.15, Vector3(0.2, 0.04, 0.2), fb)
	if lights_placed < 14:
		var l := OmniLight3D.new()
		l.add_to_group("flicker")
		l.light_color = Color(1.0, 0.62, 0.30)
		l.light_energy = 1.6
		l.omni_range = 5.5
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 40.0
		l.distance_fade_length = 10.0
		l.position = p + fb.z * 0.3
		add_child(l)
		lights_placed += 1
	var lf := FireFX.make("lamp", false, false)   # small real flame behind the horn panes
	lf.position = p - Vector3.UP * 0.1
	add_child(lf)

# ------------------------------------------------------------------ props on the far verge
func _props() -> void:
	# carts and woodpiles on the far verge (never between lens and lane)
	# helper #5: only on the approach road. In town (u 82/143/202) the box-and-disc cart read as a
	# dark slab at the tower base (u141 review); the town has the modelled TOWN_PROPS instead.
	for u in [25.0]:
		_cart(u)
	# dry-stone field wall (muretto a secco) along the far side of the approach road
	var u := 0.5
	while u < 36.0:
		var a := rail.pos(u, -5.6)
		var b := rail.pos(u + 1.2, -5.6)
		a.y = _ground(a)
		b.y = _ground(b)
		var bas := Basis.looking_at((b - a).normalized() if a.distance_to(b) > 0.01 else rail.tangent(u), Vector3.UP)
		_part("stone", (a + b) * 0.5 + Vector3.UP * 0.42, Vector3(0.6, 0.9 + rng.randf_range(-0.1, 0.1), 1.24), bas)
		if rng.randf() < 0.5:
			_put("grass", a + Vector3.UP * 0.85, Vector3.ONE * 0.8, rng.randf() * TAU)
		u += 1.2

func _cart(u: float) -> void:
	# two-wheeled farm cart (carro), shafts resting on the ground
	var p := rail.pos(u, -4.0)
	p.y = _ground(p)
	var t := rail.tangent(u)
	var b := Basis.looking_at(t, Vector3.UP)
	var at := func(x: float, y: float, z: float) -> Vector3:
		return p + b.x * x + Vector3.UP * y - b.z * z
	_part("wood", at.call(0, 0.78, 0), Vector3(1.3, 0.10, 1.9), b)
	for s in [-0.66, 0.66]:
		_part("wood", at.call(s, 1.02, 0), Vector3(0.06, 0.42, 1.9), b)
		var wheel_b := b * Basis(Vector3(0, 0, 1), PI * 0.5)
		_part("wood_dark", at.call(s * 1.12, 0.6, 0), Vector3(1.2, 0.10, 1.2), wheel_b, "cyl")
		_part("wood", at.call(s * 1.17, 0.6, 0), Vector3(0.3, 0.12, 0.3), wheel_b, "cyl")
	for s in [-0.4, 0.4]:
		_part("wood_dark", at.call(s, 0.4, 1.75), Vector3(0.08, 0.08, 2.0), b.rotated(b.x, -0.36))
	_basket(at.call(0.3, 0.83, -0.4), rng)
	_basket(at.call(-0.3, 0.83, 0.3), rng)

# ------------------------------------------------------------------ top-edge framing
## Outside the walls: holm-oak boughs overhang the top edge of the frame (BC enclosure). In town
## there is no overhead framing (v0.3: it read as floating slabs when the camera pulled back).
func _overhead() -> void:
	# v0.3 (lead review): no overhead framing in town. The near-side eave/sporto read as a dark slab
	# floating at the top of the frame whenever the camera pulled back (slice_05), and the laundry
	# lines in its gaps had no wall at one end. Outside the walls the holm-oak boughs stay.
	var u := 1.0
	while u < 40.0:
		var run := rng.randf_range(6.0, 13.0)
		_bough_run(u, minf(u + run * 0.6, 40.0))
		u += run * 0.6 + rng.randf_range(5.0, 9.0)

func _bough_run(u0: float, u1: float) -> void:
	var u := u0
	while u < u1:
		var p := rail.pos(u, rng.randf_range(4.8, 6.2))
		# v0.2c (critique #2): boughs sit higher, smaller and sparser so they fringe only the top
		# ~10 % of the frame; at 2.75-3.05 m and 1.4 m spacing they read as a black lid over half the sky.
		p.y = rail.ground(u) + rng.randf_range(3.45, 3.75)
		_put("lip_canopy", p, Vector3.ONE * rng.randf_range(0.65, 0.95), rng.randf() * TAU, 8.0)
		u += rng.randf_range(3.0, 4.5)
	meshes["lip_canopy"] = pt.bough_mesh()

func _wayside_cross(u: float) -> void:
	# v0.3: the plain timber cross that stood here is gone. Every cross in the slice is now an accurate
	# wayside crucifix (scripts/world/crucifix.gd, at the shrines; the Via Francigena one is at u 8).
	# The cypress group that marked it stays as roadside planting.
	var p := rail.pos(u, -4.2)
	p.y = _ground(p)
	var b := Basis.looking_at(-rail.side(u), Vector3.UP)
	for k in 3:
		_tree(p + b.x * (2.4 if k == 0 else -2.4) + b.z * 1.5 * k, "cypress", 0.7)
