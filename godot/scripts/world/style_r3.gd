extends RefCounted
## Round 3 (v0.2c) style pieces, driven from style_dressing.gd:
##  - lip(): one continuous organic foreground silhouette along the rail (irregular kerb stones,
##    low dry-stone wall tops, roots, banked earth, dark grass tufts) in deep shadow values,
##    built as smooth strip meshes that follow the lane's height profile (no stepped boxes).
##  - frame_edges(): dark foreground pillars / trunks close to the lens that frame the left and
##    right of the picture and dissolve while they cross the middle (never hide the actors).
##  - vista(): layered ridgelines (5 depth layers, each lighter and hazier) replacing the
##    single horizon dome, with contour fields, hedges, cypress lines, woods and distant towns.
const MASS = preload("res://shaders/style/silhouette_mass.gdshader")
const VISTA = preload("res://shaders/style/vista_layer.gdshader")
const LIP_STEP := 0.2

var d: Node3D          # the PaintedDressing node (rail, env, _put, meshes, mats)
var rail: Rail
var rng := RandomNumberGenerator.new()
var stats := {"lip_chunks": 0, "frame": 0, "vista_layers": 0, "towers": 0}

func _init(dressing: Node3D) -> void:
	d = dressing
	rail = dressing.rail
	rng.seed = 1300031003

func mass_mat(col: Color, catch_amt := 0.35, edge_fade := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MASS
	m.set_shader_parameter("pigment", col)
	m.set_shader_parameter("catch_amt", catch_amt)
	m.set_shader_parameter("edge_fade", edge_fade)
	return m

# ------------------------------------------------------------------ continuous foreground lip
func _profile() -> PackedFloat32Array:
	# Height above the lane for every LIP_STEP sample: kerb-stone humps, dry-stone wall runs.
	var out := PackedFloat32Array()
	var n := int(222.0 / LIP_STEP) + 2
	out.resize(n)
	var i := 0
	while i < n:
		var wall := rng.randf() < 0.3
		var run := int(rng.randf_range(4.0, 10.0) / LIP_STEP)
		var k := 0
		while k < run and i < n:
			var w := int((rng.randf_range(0.2, 0.42) if wall else rng.randf_range(0.35, 0.85)) / LIP_STEP) + 1
			var hs := rng.randf_range(0.03, 0.07) if wall else rng.randf_range(0.10, 0.25)
			var base := rng.randf_range(0.26, 0.31) if wall else 0.08
			for j in w:
				if i >= n:
					break
				var t := (float(j) + 0.5) / float(w)
				out[i] = base + hs * sqrt(maxf(sin(t * PI), 0.0))
				i += 1
				k += 1
	# soften: a 3-tap blur keeps stones rounded and the run transitions continuous
	var sm := out.duplicate()
	for q in range(1, n - 1):
		sm[q] = out[q - 1] * 0.25 + out[q] * 0.5 + out[q + 1] * 0.25
	return sm

func lip() -> void:
	# v0.3 (lead review): the lip used to fill the bottom 25-30% of the frame as a near-black slab and
	# its grass hid Elias's legs. The crest now stands 1.4 m nearer the lens (so the same stone
	# heights project lower: crest <= ~12% of frame height, see LIP_* checks in test_style_camera),
	# a painted verge rises to it from the lane edge, and the pigment carries some value.
	var prof := _profile()
	var mat := mass_mat(Color(0.2, 0.165, 0.13), 0.55)
	var chunk := 24.0
	var u0 := 0.0
	while u0 < 222.0:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows: Array = []
		var u := u0
		while u <= minf(u0 + chunk, 222.0) + 0.001:
			var i := int(round(u / LIP_STEP))
			var top: float = prof[clampi(i, 0, prof.size() - 1)]
			var g := rail.ground(u)
			var j1 := sin(u * 2.3) * 0.05 + sin(u * 5.1) * 0.03
			var j2 := sin(u * 1.7 + 1.0) * 0.08
			# cross-section, lane side -> lens side: (lateral, height above lane, colour, catch)
			var sec := [
				[3.22, -0.04, 0.85, 0.0],
				[4.00, top * 0.35 - 0.04, 0.95, 0.7],
				[4.90 + j1 * 0.5, top * 0.7, 1.0, 0.9],
				[5.40 + j1, top - 0.05, 1.0, 1.0],
				[5.70 + j2, top, 1.0, 1.0],
				[6.05 + j1, top - 0.10, 0.9, 0.5],
				[6.50, -0.85, 0.7, 0.0],
				[8.80, -1.70, 0.55, 0.0]]
			var row: Array = []
			var si := 0
			for s in sec:
				var pp := rail.pos(u, float(s[0]), g + float(s[1]))
				if si >= 4:   # the bank toward the lens covers whatever terrain rises there
					pp.y = maxf(pp.y, d._ground(pp) + 0.08)
				row.append([pp, Color(float(s[2]), float(s[2]), float(s[2]), float(s[3]))])
				si += 1
			rows.append(row)
			u += LIP_STEP
		for r in rows.size() - 1:
			var a: Array = rows[r]
			var b: Array = rows[r + 1]
			for k in a.size() - 1:
				var quad := [a[k], b[k], b[k + 1], a[k], b[k + 1], a[k + 1]]
				for v in quad:
					st.set_color(v[1])
					st.add_vertex(v[0])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "lip_strip_%d" % int(u0)
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(mi)
		stats.lip_chunks += 1
		u0 += chunk
	# dark grass tufts along the crest: tops stay below the camera's sight line to Elias's FEET
	# (<= ~0.55 m above the lane at lat 5), so they never hide his legs (lead review v0.3)
	var u := 0.0
	while u < 222.0:
		var i := int(round(u / LIP_STEP))
		var top: float = prof[clampi(i, 0, prof.size() - 1)]
		var g := rail.pos(u, rng.randf_range(5.5, 5.95))
		g.y = rail.ground(u) + top - 0.04
		var tall := rng.randf_range(0.25, 0.42) if rng.randf() < 0.85 else rng.randf_range(0.42, 0.48)
		d._put("lip_tuft", g, Vector3(rng.randf_range(0.9, 1.3), tall, rng.randf_range(0.9, 1.3)), rng.randf() * TAU, 8.0)
		u += rng.randf_range(0.35, 0.9)
	d.meshes["lip_tuft"] = _tuft_mesh()
	_roots(prof)

func _tuft_mesh() -> ArrayMesh:
	# blade fans in the silhouette material (lit only as a deep shadow mass)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for j in 44:
		# soft arching blades: rise, then bow outward (grass, not agave spikes)
		var a := r.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var root := out * r.randf_range(0.0, 0.14)
		var h := r.randf_range(0.16, 0.38)
		var bow := r.randf_range(0.05, 0.22)
		var w := Vector3(-sin(a), 0, cos(a)) * 0.011
		var pts: Array[Vector3] = []
		for k in 5:
			var t := float(k) / 4.0
			pts.append(root + out * bow * t * t + Vector3.UP * h * (t * 1.25 - t * t * 0.45))
		for k in 4:
			var wa := w * (1.0 - float(k) / 4.0)
			var wb := w * (1.0 - float(k + 1) / 4.0)
			for p in [pts[k] - wa, pts[k] + wa, pts[k + 1] + wb, pts[k] - wa, pts[k + 1] + wb, pts[k + 1] - wb]:
				st.set_color(Color(0.8, 0.85, 0.7, clampf((p as Vector3).y / h, 0.0, 1.0) * 0.6))
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
	var mesh := st.commit()
	mesh.surface_set_material(0, mass_mat(Color(0.15, 0.17, 0.11), 0.6))
	return mesh

func _roots(prof: PackedFloat32Array) -> void:
	# roots of the trees standing behind the lip outside the walls, arching over the stones
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 3.0
	while u < 40.0:
		var top: float = prof[clampi(int(round(u / LIP_STEP)), 0, prof.size() - 1)]
		var g := rail.ground(u)
		for k in 2 + rng.randi() % 2:
			var du := rng.randf_range(-1.4, 1.4)
			var pts := [rail.pos(u, 6.2, g + top - 0.05), rail.pos(u + du * 0.4, 5.85, g + top + 0.07), rail.pos(u + du * 0.8, 5.5, g + top + 0.04), rail.pos(u + du, 4.9, g + top * 0.7 - 0.05)]
			for q in pts.size() - 1:
				d._limb(st, pts[q], pts[q + 1], 0.07 - q * 0.015, 0.055 - q * 0.015)
		u += rng.randf_range(7.0, 12.0)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "lip_roots"
	mi.mesh = st.commit()
	mi.material_override = mass_mat(Color(0.2, 0.16, 0.12), 0.55)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(mi)

# ------------------------------------------------------------------ frame edges
func frame_edges() -> void:
	var mat := mass_mat(Color(0.13, 0.11, 0.14), 0.15, 1.0) # v0.5: was 0.075 (near-black)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 6.0
	while u < 216.0:
		var lat := rng.randf_range(6.7, 7.3)
		var g := rail.ground(u)
		if u > 42.0:
			# stone pier at the near frame edge, running out of the top of the frame. v0.3 (lead review):
			# the loggia arch and impost that sprang from it at 3.9-5.6 m read as a dark slab floating
			# across the top of the frame whenever the fight camera pulled back - removed for every camera.
			var p := rail.pos(u, lat, g)
			var t := rail.tangent(u)
			var sd := rail.side(u)
			_box(st, p + Vector3.UP * 3.0, t * 0.24, sd * 0.22, 6.0)
		else:
			# Round 3: dark foreground silhouette tree (sinuous trunk + jagged clump canopy)
			var base := rail.pos(u, lat + 0.9, g - 0.8)   # Round 3c: further out, frames the edge without walling the shot
			var lean := rail.tangent(u) * (1.0 if rng.randf() < 0.5 else -1.0)
			var mi := MeshInstance3D.new()
			mi.name = "lip_frame_tree"
			mi.mesh = d.pt.foreground_tree(base, lean, int(u))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 4.0
			d.add_child(mi)
		stats.frame += 1
		u += rng.randf_range(15.0, 24.0)
	st.generate_normals()
	for sur in [st]:
		var mi := MeshInstance3D.new()
		mi.name = "lip_frame_edge"
		mi.mesh = (sur as SurfaceTool).commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(mi)

func _box(st: SurfaceTool, c: Vector3, ax: Vector3, az: Vector3, h: float) -> void:
	var up := Vector3.UP * h * 0.5
	var corners := []
	for sy in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				corners.append(c + ax * sx + az * sz + up * sy)
	var faces := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
	for f in faces:
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(1, 1, 1, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(corners[f[idx]])

# ------------------------------------------------------------------ layered vista
## Ridge heights (m, relative to the DEM datum) sampled every 6 degrees of bearing from 120 to 300
## out of the real horizon ring (SRTM-derived), per distance band. Bearings: north = -Z, east = +X.
const BANDS := {
	"b1": [-16, -5, 4, 4, 2, 3, 18, 39, 48, 52, 53, 53, 50, 31, -6, -27, -24, -24, -30, -30, -30, -30, -30, -30, -30, -30, -30, -30, -30, -30, -30],
	"b2": [60, 85, 97, 97, 88, 133, 163, 171, 173, 209, 256, 272, 297, 297, 294, 289, 248, 203, 124, 89, 77, 51, 13, -10, -30, -30, -30, -30, -30, -30, -30],
	"b3": [32, 32, 67, 67, 32, 50, 78, 106, 106, 177, 225, 261, 311, 353, 353, 347, 281, 186, 151, 122, 78, 37, -1, -1, -12, -28, -30, -27, -27, -27, -26],
	"b4": [64, 70, 70, 67, 44, 60, 60, 52, 52, 18, 195, 260, 298, 343, 343, 330, 276, 158, 51, 6, 6, 4, 7, 7, 6, 6, -9, -13, -25, -25, -30],
	"b5": [-30, -19, -19, -30, -30, 29, 93, 93, 10, 192, 226, 226, 202, 202, 232, 374, 411, 411, 248, 160, 124, 82, 196, 196, 106, 154, 208, 313, 313, 255, 212]}

func _band(key: String, bearing: float) -> float:
	# Sampled 120..300 deg; the northern arc (300..480) closes the ring with a smooth blend
	# between the two ends (the low Elsa/Staggia hills), so the wall-walk sees a full horizon.
	var arr: Array = BANDS[key]
	var b := fposmod(bearing - 120.0, 360.0)
	if b > 180.0:
		var t := (b - 180.0) / 180.0
		var mid := (float(arr[0]) + float(arr[arr.size() - 1])) * 0.5 + 40.0 * sin(t * PI * 3.0)
		return lerpf(float(arr[arr.size() - 1]), float(arr[0]), smoothstep(0.0, 1.0, t)) * 0.5 + mid * 0.5
	var f := clampf(b / 6.0, 0.0, arr.size() - 1.001)
	var i := int(f)
	return lerpf(float(arr[i]), float(arr[i + 1]), smoothstep(0.0, 1.0, f - i))

func vista() -> void:
	var env: Node = d.env
	var root: Node = d.get_parent() if d.get_parent() != null else env
	for n in root.find_children("*", "Node3D", true, false):
		var path := str(n.scene_file_path).to_lower()
		if path.contains("horizon_ring") or path.contains("backdrop/lm_"):
			(n as Node3D).visible = false
			stats["hidden_backdrop"] = int(stats.get("hidden_backdrop", 0)) + 1
		elif n is MeshInstance3D and (n as MeshInstance3D).material_override is ShaderMaterial:
			var sh: Shader = ((n as MeshInstance3D).material_override as ShaderMaterial).shader
			if sh != null and sh.resource_path.contains("horizon_terrain"):
				(n as Node3D).visible = false
				stats["hidden_backdrop"] = int(stats.get("hidden_backdrop", 0)) + 1
	var centre := rail.pos(111.0)
	centre.y = 0.0
	var haze_col := Color(0.60, 0.45, 0.50)
	# Painterly staging: every layer's crest sits at a set elevation angle above the eye ("ang",
	# degrees) so each farther ridge rises behind the nearer one, as in a layered stage vista.
	# The ridge SHAPE comes from the real SRTM horizon bands (Montagnola W/SW, Chianti hills SE).
	# Each layer is a slope surface rising from the valley floor (r0) to the crest (70 % depth)
	# and falling away behind, so fields foreshorten along true contours.
	var layers := [
		{"r0": 405.0, "r": 950.0, "key": "", "ang": 0.9, "var": 0.0, "floor": -75.0, "amp": 0.35, "haze": 0.08, "scale": 1.2, "fields": 1.0, "woods": 0.3, "lit": Color(0.40, 0.40, 0.22), "shade": Color(0.17, 0.19, 0.13), "wood": Color(0.10, 0.14, 0.09)},
		{"r0": 950.0, "r": 1900.0, "key": "b1", "ang": 2.5, "var": 0.012, "floor": -85.0, "amp": 0.35, "haze": 0.15, "scale": 2.2, "fields": 1.0, "woods": 0.4, "lit": Color(0.44, 0.42, 0.27), "shade": Color(0.21, 0.22, 0.18), "wood": Color(0.13, 0.17, 0.12)},
		{"r0": 1900.0, "r": 3700.0, "key": "b2", "ang": 4.0, "var": 0.006, "floor": -80.0, "amp": 0.4, "haze": 0.28, "scale": 4.5, "fields": 1.0, "woods": 0.6, "lit": Color(0.52, 0.46, 0.36), "shade": Color(0.28, 0.26, 0.28), "wood": Color(0.18, 0.21, 0.19)},
		{"r0": 3700.0, "r": 7200.0, "key": "b3", "ang": 5.6, "var": 0.005, "floor": -60.0, "amp": 0.45, "haze": 0.44, "scale": 9.0, "fields": 0.7, "woods": 0.8, "lit": Color(0.54, 0.45, 0.43), "shade": Color(0.34, 0.30, 0.35), "wood": Color(0.27, 0.26, 0.30)},
		{"r0": 7200.0, "r": 14000.0, "key": "b5", "ang": 7.4, "var": 0.004, "floor": -40.0, "amp": 0.55, "haze": 0.72, "scale": 18.0, "fields": 0.0, "woods": 0.6, "lit": Color(0.60, 0.48, 0.50), "shade": Color(0.46, 0.39, 0.46), "wood": Color(0.40, 0.35, 0.41)}]
	var li := 0
	var cols := 400
	var rows := 10
	for L in layers:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var crest := PackedFloat32Array()
		var verts: Array = []
		var rc := lerpf(float(L.r0), float(L.r), 0.7)
		for c in cols + 1:
			var bearing := 115.0 + 360.0 * float(c) / cols
			var ang := float(L.ang)
			if L.key != "":
				ang += float(L["var"]) * (_band(L.key, bearing) - 100.0)
			var bb := deg_to_rad(bearing) * float(L.r)
			var ar := deg_to_rad(bearing)   # whole cycles per turn: the ring closes without a seam
			ang += float(L.amp) * (0.55 * sin(ar * 18.0 + li) + 0.3 * sin(ar * 53.0 + li * 2.0) + 0.1 * sin(ar * 212.0 + li))
			ang += float(L.amp) * 0.15 * absf(sin(bb / (14.0 * float(L.scale))))
			var h := tan(deg_to_rad(ang)) * rc + 1.3
			crest.append(h)
			verts.append([bearing, h, bb])
		var grid: Array = []
		for c in cols + 1:
			var col_pts: Array = []
			var bearing: float = verts[c][0]
			var a := deg_to_rad(bearing)
			var dir := Vector3(sin(a), 0, -cos(a))
			for k in rows + 1:
				var t := float(k) / rows
				var rad := lerpf(float(L.r0), float(L.r), t)
				var rise := pow(clampf(t / 0.7, 0.0, 1.0), 1.6) if t <= 0.7 else 1.0 - pow((t - 0.7) / 0.3, 2.0)
				var y := lerpf(float(L.floor), crest[c], rise)
				var pt := centre + dir * rad
				col_pts.append([Vector3(pt.x, y, pt.z), Vector2(float(verts[c][2]), crest[c]), rad])
			grid.append(col_pts)
		for c in cols:
			for k in rows:
				var q := [grid[c][k], grid[c + 1][k], grid[c + 1][k + 1], grid[c][k], grid[c + 1][k + 1], grid[c][k + 1]]
				for e in q:
					st.set_uv(e[1])
					st.set_uv2(Vector2(float(e[2]), 0.0))
					st.add_vertex(e[0])
		var m := ShaderMaterial.new()
		m.shader = VISTA
		m.set_shader_parameter("haze", L.haze)
		m.set_shader_parameter("haze_col", haze_col)
		m.set_shader_parameter("scale", L.scale)
		m.set_shader_parameter("fields", L.fields)
		m.set_shader_parameter("woods", L.woods)
		m.set_shader_parameter("seed", float(li) * 1.7)
		m.set_shader_parameter("lit_col", L.lit)
		m.set_shader_parameter("shade_col", L.shade)
		m.set_shader_parameter("wood_col", L.wood)
		m.set_shader_parameter("crest_r", lerpf(float(L.r0), float(L.r), 0.7))
		var mi := MeshInstance3D.new()
		mi.name = "VistaLayer%d" % li
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 2000.0
		d.add_child(mi)
		stats.vista_layers += 1
		li += 1
		L["r"] = lerpf(float(L.r0), float(L.r), 0.7)   # towns stand on the crest line (t = 0.7)
		L["verts"] = verts
	_layers_cache = layers
	_towns(centre, layers)
	living_backdrop()
	# v0.4: hand-painted panorama layers replace the procedural far vista when present (drawn world)
	var pb := preload("res://scripts/world/painted_backdrop.gd")
	if not ("world=painted" in OS.get_cmdline_user_args()):
		stats["painted_backdrop"] = pb.build(d, centre)

## Town silhouettes, all real places of 1300 visible from the walls, in their true west-to-east order (west to the
## right of the frame, south-east to the left). Distances are compressed onto the far layers so
## they read inside the lane's south-south-west view (documented in STYLE-V02-REPORT Round 3).
func _towns(centre: Vector3, layers: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far: Dictionary = layers[4]
	var mid: Dictionary = layers[3]
	# San Gimignano (true 300 deg, 17 km): a hill town bristling with tower-houses; Torre Grossa unfinished.
	var sg: Array = []
	for k in 44:
		sg.append(int(rng.randf_range(30.0, 62.0) + (14.0 if k % 7 == 3 else 0.0)))
	sg[22] = 78   # Torre Grossa (unfinished in 1300, still the tallest stump in the cluster)
	_town(st, centre, far, 238.5, 4.2, sg, 1.7)
	# Siena (133 deg) is hidden behind the Montarioso ridge (village-research.md), so it is NOT drawn;
	# the south-east of the frame is the Montarioso / Chianti ridge only.
	# Abbadia a Isola (true 272 deg, 2.7 km): Romanesque abbey church and its campanile.
	_town(st, centre, mid, 225.0, 0.5, [16, 30], 1.6)
	# Strove (true 254 deg, 4.4 km): hamlet and church.
	_town(st, centre, mid, 215.0, 0.8, [12, 18, 11], 1.4)
	# Castel Pietraio (true 247 deg, 4 km): a single tower-house castle on the Montagnola foothills.
	_town(st, centre, mid, 208.0, 0.7, [34, 22], 1.6)
	# Bearings keep the true west-to-east order but are compressed into the lane's SSW view.
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = VISTA
	m.set_shader_parameter("solid", 1)
	m.set_shader_parameter("haze", 0.62)
	m.set_shader_parameter("haze_col", Color(0.70, 0.55, 0.56))
	m.set_shader_parameter("lit_col", Color(0.55, 0.45, 0.44))
	m.set_shader_parameter("shade_col", Color(0.34, 0.29, 0.34))
	var mi := MeshInstance3D.new()
	mi.name = "VistaTowns"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2000.0
	d.add_child(mi)

func _crest(L: Dictionary, bearing: float) -> float:
	var verts: Array = L.verts
	var f := clampf(fposmod(bearing - 115.0, 360.0) / 360.0 * 400.0, 0.0, 399.0)
	var A: Array = verts[int(f)]
	var B: Array = verts[int(f) + 1]
	return lerpf(float(A[1]), float(B[1]), f - int(f))

func _town(st: SurfaceTool, centre: Vector3, L: Dictionary, bearing: float, spread_deg: float, towers: Array, ex: float, dome := false) -> void:
	var r: float = float(L.r)
	var tw := r * 0.0012 * ex          # tower width grows with distance so the silhouette reads
	var k := 0
	for t in towers:
		var b := bearing - spread_deg * 0.5 + spread_deg * (float(k) + rng.randf_range(0.1, 0.9)) / towers.size()
		var a := deg_to_rad(b)
		var p := centre + Vector3(sin(a), 0, -cos(a)) * r
		var ground := minf(_crest(L, b), _crest(L, bearing)) - 6.0 * ex
		var height := float(t) * ex * r / 6000.0
		var side := Vector3(cos(a), 0, sin(a))
		_box(st, Vector3(p.x, ground + height * 0.5, p.z), side * tw * rng.randf_range(0.7, 1.1), Vector3(sin(a), 0, -cos(a)) * tw, height)
		# roofs and walls between the towers
		_box(st, Vector3(p.x, ground + height * 0.22, p.z) + side * tw * 2.0, side * tw * 2.6, Vector3(sin(a), 0, -cos(a)) * tw, height * 0.32)
		stats.towers += 1
		k += 1
	if dome:
		var a := deg_to_rad(bearing + spread_deg * 0.1)
		var p := centre + Vector3(sin(a), 0, -cos(a)) * r
		var ground := _crest(L, bearing) - 6.0 * ex
		var side := Vector3(cos(a), 0, sin(a))
		var fw := Vector3(sin(a), 0, -cos(a))
		var nave_h := 26.0 * ex * r / 6000.0
		_box(st, Vector3(p.x, ground + nave_h * 0.5, p.z), side * tw * 4.0, fw * tw, nave_h)
		for ring in 5:   # stepped drum and dome
			var rr := tw * (1.6 - ring * 0.3)
			_box(st, Vector3(p.x, ground + nave_h + ring * tw * 0.5 + tw * 0.25, p.z), side * rr, fw * rr, tw * 0.5)

# ---------------------------------------------------------------- Round 3 living backdrop
var _layers_cache: Array = []
const RIBBON = preload("res://shaders/style/sky_ribbon.gdshader")
const BIRDS = preload("res://shaders/style/birds.gdshader")

func _sun_bearing() -> float:
	var lvl: Node = d.level
	if lvl != null and "sun" in lvl and lvl.sun != null:
		var to_sun: Vector3 = (lvl.sun as Node3D).global_transform.basis.z
		return fposmod(rad_to_deg(atan2(to_sun.x, -to_sun.z)), 360.0)
	return 240.0

## Cylindrical curtain from elevation e0 to e1 (degrees) at radius r around centre; UV.x = arc m.
func _curtain(centre: Vector3, r: float, e0: float, e1: float, b0: float, b1: float, cols: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := tan(deg_to_rad(e0)) * r + 1.3
	var y1 := tan(deg_to_rad(e1)) * r + 1.3
	for c in cols:
		var ba := deg_to_rad(lerpf(b0, b1, float(c) / cols))
		var bb := deg_to_rad(lerpf(b0, b1, float(c + 1) / cols))
		var pa := centre + Vector3(sin(ba), 0, -cos(ba)) * r
		var pb := centre + Vector3(sin(bb), 0, -cos(bb)) * r
		var ua := ba * r
		var ub := bb * r
		var q := [[pa, y0, ua, 0.0], [pb, y0, ub, 0.0], [pb, y1, ub, 1.0], [pa, y0, ua, 0.0], [pb, y1, ub, 1.0], [pa, y1, ua, 1.0]]
		for e in q:
			st.set_uv(Vector2(e[2], e[3]))
			var p: Vector3 = e[0]
			st.add_vertex(Vector3(p.x, e[1], p.z))
	return st.commit()

func _add(mesh: Mesh, mat: Material, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4000.0
	d.add_child(mi)
	return mi

func living_backdrop() -> void:
	var centre := rail.pos(111.0)
	centre.y = 0.0
	var sb := _sun_bearing()
	# 1) painted cloud ribbons: three depths, nearer = larger, darker, faster
	var decks := [
		{"r": 16000.0, "e0": 6.5, "e1": 15.0, "cover": 0.50, "scale": 2600.0, "speed": 70.0,
			"lit": Color(1.0, 0.74, 0.50), "body": Color(0.86, 0.60, 0.58), "dark": Color(0.62, 0.45, 0.52)},
		{"r": 12500.0, "e0": 11.0, "e1": 26.0, "cover": 0.52, "scale": 2000.0, "speed": 110.0,
			"lit": Color(1.0, 0.68, 0.42), "body": Color(0.72, 0.48, 0.52), "dark": Color(0.48, 0.34, 0.45)},
		{"r": 9000.0, "e0": 20.0, "e1": 42.0, "cover": 0.58, "scale": 1500.0, "speed": 160.0,
			"lit": Color(0.98, 0.62, 0.40), "body": Color(0.58, 0.40, 0.48), "dark": Color(0.36, 0.26, 0.38)}]
	var i := 0
	for D in decks:
		var m := ShaderMaterial.new()
		m.shader = RIBBON
		m.render_priority = -10 + i
		for k in ["cover", "scale", "speed"]:
			m.set_shader_parameter(k, D[k])
		m.set_shader_parameter("lit_col", D.lit)
		m.set_shader_parameter("body_col", D.body)
		m.set_shader_parameter("dark_col", D.dark)
		m.set_shader_parameter("seed", float(i) * 3.3)
		m.set_shader_parameter("arc_len", TAU * float(D.r))
		m.set_shader_parameter("sun_u", Vector2(deg_to_rad(sb) * float(D.r), 0.08))
		# ring is drawn over the visible half only (lane looks SSW; wall-walk turns): 115..475 deg
		_add(_curtain(centre, float(D.r), float(D.e0), float(D.e1), 115.0, 475.0, 160), m, "SkyRibbons%d" % i)
		i += 1
	# 2) drifting valley haze between vista layers 1-2 and 2-3
	for h in [[1500.0, -0.4, 1.4, 0.55], [3200.0, 0.4, 2.6, 0.45]]:
		var m := ShaderMaterial.new()
		m.shader = RIBBON
		m.set_shader_parameter("mode", 2)
		m.set_shader_parameter("cover", h[3])
		m.set_shader_parameter("scale", 600.0)
		m.set_shader_parameter("speed", 4.0)
		m.set_shader_parameter("body_col", Color(0.74, 0.58, 0.58))
		_add(_curtain(centre, float(h[0]), float(h[1]), float(h[2]), 115.0, 475.0, 120), m, "ValleyHaze")
	# 3) farm towers on the near ridges, each with hearth smoke rising and leaning in the wind
	var smoke := ShaderMaterial.new()
	smoke.shader = RIBBON
	smoke.set_shader_parameter("mode", 1)
	smoke.set_shader_parameter("dark_col", Color(0.52, 0.42, 0.46))
	smoke.set_shader_parameter("body_col", Color(0.72, 0.58, 0.60))
	var farms := SurfaceTool.new()
	farms.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sm := SurfaceTool.new()
	sm.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vl: Array = _layers_cache
	for f in 14:
		var L: Dictionary = vl[1 + f % 2]
		var b := 150.0 + f * 9.7 + rng.randf_range(-3, 3)
		var a := deg_to_rad(b)
		var r := float(L.r) * rng.randf_range(0.80, 0.95)
		var p := centre + Vector3(sin(a), 0, -cos(a)) * r
		var g := _crest(L, b) - r * 0.012
		var ex := r / 420.0   # painterly exaggeration so farm towers read at distance
		var side := Vector3(cos(a), 0, sin(a))
		var fw := Vector3(sin(a), 0, -cos(a))
		_box(farms, Vector3(p.x, g + 6.0 * ex, p.z), side * 2.2 * ex, fw * 2.2 * ex, 12.0 * ex)        # casa-torre
		_box(farms, Vector3(p.x, g + 2.5 * ex, p.z) + side * 4.5 * ex, side * 4.0 * ex, fw * 2.5 * ex, 5.0 * ex)
		if f % 3 != 1:
			var top := Vector3(p.x, g + 5.0 * ex, p.z) + side * 5.0 * ex
			var w := 14.0 * ex
			var hh := 55.0 * ex
			var q := [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]
			for e in q:
				sm.set_uv(Vector2(0.5 + float(e[0]) * 0.5, float(e[1])))
				sm.add_vertex(top + side * w * float(e[0]) + Vector3.UP * hh * float(e[1]) + side * w * 3.0 * float(e[1]))
	farms.generate_normals()
	var fm := ShaderMaterial.new()
	fm.shader = VISTA
	fm.set_shader_parameter("solid", 1)
	fm.set_shader_parameter("haze", 0.3)
	fm.set_shader_parameter("haze_col", Color(0.66, 0.52, 0.55))
	fm.set_shader_parameter("lit_col", Color(0.62, 0.50, 0.40))
	fm.set_shader_parameter("shade_col", Color(0.30, 0.25, 0.26))
	_add(farms.commit(), fm, "VistaFarms")
	_add(sm.commit(), smoke, "VistaSmoke")
	# 4) birds: loose flocks wheeling over the valley
	var bird := ArrayMesh.new()
	var bv := PackedVector3Array([Vector3(-1, 0.15, 0), Vector3(0, 0, 0), Vector3(0, -0.12, 0), Vector3(1, 0.15, 0), Vector3(0, 0, 0), Vector3(0, -0.12, 0)])
	var buv := PackedVector2Array([Vector2(1, 0), Vector2(0, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 0), Vector2(0, 0)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = bv
	arr[Mesh.ARRAY_TEX_UV] = buv
	bird.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = bird
	mm.instance_count = 36
	for k in 36:
		var flock := k / 12
		var b := 175.0 + flock * 32.0
		var a := deg_to_rad(b)
		var r := 260.0 + flock * 120.0
		var p := centre + Vector3(sin(a), 0, -cos(a)) * r + Vector3(rng.randf_range(-25, 25), 40.0 + flock * 22.0 + rng.randf_range(-8, 8), rng.randf_range(-25, 25))
		var s := r / 70.0
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * s), p))
		mm.set_instance_custom_data(k, Color(rng.randf(), rng.randf_range(15.0, 45.0), rng.randf_range(0.15, 0.3) * (1 if flock % 2 == 0 else -1), rng.randf_range(2.0, 6.0)))
	var bm := ShaderMaterial.new()
	bm.shader = BIRDS
	var bi := MultiMeshInstance3D.new()
	bi.name = "VistaBirds"
	bi.multimesh = mm
	bi.material_override = bm
	bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bi.extra_cull_margin = 400.0
	d.add_child(bi)
	stats["sky_ribbons"] = decks.size()
	stats["farms"] = 14
