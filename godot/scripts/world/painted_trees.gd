extends RefCounted
## Round 3 painted trees (BC method, MERCY species for March 1300 Tuscany).
## Trunks and limbs are smooth swept tubes that wander (sinuous, tapering, dark painted bark);
## canopies are many distinct leaf clumps -- camera-facing cards cut by foliage_card.gdshader into
## jagged hand-painted shapes with 2-3 flat value bands and an ink edge -- clustered at the branch
## tips so limbs and sky show between clusters (negative space).
## Species: holm oak (dark green, the hero tree), olive (silver-green, split twisted trunk),
## cypress (near-black-green flame of narrow clumps), almond in white blossom on bare limbs,
## bare chestnut with a fine twig silhouette (budding, no leaves yet in early March).
const CARD = preload("res://shaders/style/foliage_card.gdshader")

var d: Node3D   # PaintedDressing
var mats := {}

func _init(dressing: Node3D) -> void:
	d = dressing
	_card_mat("holm_oak", Color(0.13, 0.20, 0.10), Color(0.52, 0.52, 0.20), Color(0.02, 0.035, 0.03), 16.0, 0.12, 0.48)   # gold-green lit tops, near-black undersides, more holes
	_card_mat("olive", Color(0.28, 0.33, 0.27), Color(0.47, 0.51, 0.40), Color(0.09, 0.12, 0.10), 28.0, 0.07, 0.45)
	_card_mat("cypress", Color(0.06, 0.10, 0.06), Color(0.15, 0.21, 0.10), Color(0.015, 0.03, 0.02), 22.0, 0.13, 0.0)
	_card_mat("almond", Color(0.80, 0.72, 0.72), Color(0.88, 0.80, 0.78), Color(0.36, 0.25, 0.27), 34.0, 0.06, 0.55)
	var sil := _card_mat("silhouette", Color(0.03, 0.04, 0.035), Color(0.03, 0.04, 0.035), Color(0.018, 0.022, 0.02), 16.0, 0.11, 0.35)
	sil.set_shader_parameter("silhouette", 1.0)
	var silf := _card_mat("silhouette_fade", Color(0.03, 0.04, 0.035), Color(0.03, 0.04, 0.035), Color(0.018, 0.022, 0.02), 16.0, 0.11, 0.35)
	silf.set_shader_parameter("silhouette", 1.0)
	silf.set_shader_parameter("edge_fade", 1.0)
	# v0.3 drawn world: style-bible foliage quads (bible §4 olive and ilex #5f7440/#3e5230/#27361f/
	# #8ea060), a stop lower for the dusk key like the painted masonry; used when mercy_drawn_world is on
	_bible("holm_oak", Color("3e5230"), Color("8ea060") * 0.85, Color("27361f") * 0.62)
	_bible("olive", Color("5f7440").lerp(Color("8a9080"), 0.35), Color("8ea060").lerp(Color("b0b4a0"), 0.3), Color("27361f"))
	_bible("cypress", Color("2f3f2a") * 0.8, Color("5f7440") * 0.7, Color("27361f") * 0.5)

func _bible(key: String, base: Color, light: Color, deep: Color) -> void:
	var m: ShaderMaterial = mats[key]
	m.set_shader_parameter("bible_base", Color(base, 1.0))
	m.set_shader_parameter("bible_light", Color(light, 1.0))
	m.set_shader_parameter("bible_deep", Color(deep, 1.0))

func _card_mat(key: String, mid: Color, lit: Color, dark: Color, teeth: float, jag: float, holes: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CARD
	m.resource_name = "foliage_card_" + key
	m.set_shader_parameter("leaf", mid)
	m.set_shader_parameter("leaf_lit", lit)
	m.set_shader_parameter("leaf_dark", dark)
	m.set_shader_parameter("teeth", teeth)
	m.set_shader_parameter("jag", jag)
	m.set_shader_parameter("holes", holes)
	mats[key] = m
	return m

# ------------------------------------------------------------------ geometry primitives
static func begin_cards() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	return st

## One leaf clump: centre c (mesh space), half size hs, crown centre for the volume normal.
static func card(st: SurfaceTool, c: Vector3, hs: Vector2, crown: Vector3, shade: float, seed: float) -> void:
	var n := (c - crown)
	n = (n.normalized() if n.length() > 0.01 else Vector3.UP) + Vector3.UP * 0.35
	n = n.normalized()
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in corners:
		var q: Vector2 = k
		st.set_color(Color(clampf(shade, 0.0, 1.0), 1.0, 1.0, 1.0))
		st.set_normal(n)
		st.set_uv(q)
		st.set_uv2(hs)
		st.set_custom(0, Color(c.x, c.y, c.z, seed))
		st.add_vertex(c + Vector3(q.x * hs.x, q.y * hs.y, 0.0))

## Smooth swept tube through pts with per-point radius (parallel-transport frames, smooth normals).
static func sweep(st: SurfaceTool, pts: Array, rads: Array, sides := 8) -> void:
	var n := pts.size()
	if n < 2:
		return
	var rings: Array = []
	var t0: Vector3 = (pts[1] - pts[0]).normalized()
	var nrm := t0.cross(Vector3.FORWARD if absf(t0.y) < 0.9 else Vector3.RIGHT).normalized()
	for i in n:
		var tan: Vector3
		if i == 0:
			tan = (pts[1] - pts[0]).normalized()
		elif i == n - 1:
			tan = (pts[i] - pts[i - 1]).normalized()
		else:
			tan = (pts[i + 1] - pts[i - 1]).normalized()
		nrm = (nrm - tan * nrm.dot(tan)).normalized()
		var bin := tan.cross(nrm)
		var ring: Array = []
		for j in sides + 1:
			var a := TAU * float(j) / sides
			var dir := nrm * cos(a) + bin * sin(a)
			ring.append([pts[i] + dir * float(rads[i]), dir])
		rings.append(ring)
	for i in n - 1:
		for j in sides:
			var q := [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j], rings[i + 1][j + 1], rings[i][j + 1]]
			for v in q:
				st.set_color(Color.WHITE)
				st.set_normal(v[1])
				st.add_vertex(v[0])

## A wandering limb from start along dir; recurses into children; collects tip positions.
func limb(st: SurfaceTool, r: RandomNumberGenerator, start: Vector3, dir: Vector3, length: float, radius: float, depth: int, tips: Array, opts: Dictionary) -> void:
	var segs := 6 if depth >= 2 else 4
	var pts: Array = [start]
	var rads: Array = [radius]
	var p := start
	var dv := dir.normalized()
	var wob := float(opts.get("wobble", 0.35))
	var taper := float(opts.get("taper", 0.62))
	for i in segs:
		dv = (dv + Vector3(r.randf_range(-wob, wob), r.randf_range(-wob, wob) * 0.6 + float(opts.get("rise", 0.08)), r.randf_range(-wob, wob))).normalized()
		p += dv * length / segs
		pts.append(p)
		rads.append(radius * lerpf(1.0, taper, float(i + 1) / segs))
	sweep(st, pts, rads, 8 if radius > 0.12 else (5 if radius > 0.04 else 3))
	if depth <= 0:
		tips.append(p)
		return
	var kids := r.randi_range(int(opts.get("kids_min", 2)), int(opts.get("kids_max", 3)))
	for k in kids:
		var at := r.randf_range(0.55, 1.0) if k > 0 else 1.0
		var idx := clampi(int(round(at * segs)), 1, segs)
		var spread := float(opts.get("spread", 0.75))
		var ang := r.randf() * TAU
		var side := Vector3(cos(ang), 0, sin(ang))
		var cd := (dv + side * spread * r.randf_range(0.6, 1.3) + Vector3.UP * float(opts.get("up", 0.25))).normalized()
		limb(st, r, pts[idx], cd, length * r.randf_range(0.58, 0.78), float(rads[idx]) * r.randf_range(0.62, 0.8), depth - 1, tips, opts)

func _commit(cards: SurfaceTool, card_mat: String, wood: SurfaceTool, bark: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if cards:
		cards.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[card_mat])
	if wood:
		wood.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, bark)
	return mesh

## Clumps clustered around branch tips: count per tip, half size range, crown centre.
static func clusters(cards: SurfaceTool, r: RandomNumberGenerator, tips: Array, per_tip: int, size: Vector2, crown: Vector3, spread: float, flat := 0.7) -> int:
	var n := 0
	for t in tips:
		var tip: Vector3 = t
		for k in per_tip:
			var off := Vector3(r.randf_range(-1, 1), r.randf_range(-0.5, 1.0) * flat, r.randf_range(-1, 1)) * spread
			var c := tip + off
			# varied clump sizes (a few small satellites), stronger top-lit / dark-underside spread
			var s := r.randf_range(size.x * 0.65, size.y * 1.3) if r.randf() < 0.75 else r.randf_range(size.x * 0.35, size.x * 0.6)
			var rel := (c - crown)
			var shade := 0.25 + 0.75 * clampf(rel.y / maxf(spread * 2.4, 0.5) * 0.5 + 0.5, 0.0, 1.0)
			card(cards, c, Vector2(s, s * r.randf_range(0.55, 1.05)), crown, shade, r.randf())
			n += 1
	return n

# ------------------------------------------------------------------ species
func tree_mesh(kind: String, variant: int, far := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = hash(kind) + variant * 977 + 31
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cards := begin_cards()
	var tips: Array = []
	var dens := 0.5 if far else 1.0
	match kind:
		"holm_oak", "hero_oak":
			var big := kind == "hero_oak"
			var trunk_h := (2.5 if big else 2.1) + variant * 0.25
			var trunk_r := 0.62 if big else 0.30
			# thick sinuous trunk splitting into 3-4 spreading limbs
			var top := Vector3(r.randf_range(-0.6, 0.6), trunk_h, r.randf_range(-0.3, 0.3))
			# flared base sunk into the ground, waisted bole, swelling where the limbs split
			sweep(wood, [Vector3(0, -0.4, 0), Vector3.ZERO, Vector3(top.x * 0.08, trunk_h * 0.14, 0.0), Vector3(top.x * 0.2, trunk_h * 0.35, 0.0), Vector3(top.x * 0.55, trunk_h * 0.6, top.z * 0.3), Vector3(top.x * 0.8, trunk_h * 0.82, top.z * 0.6), top],
				[trunk_r * 2.1, trunk_r * 1.75, trunk_r * 1.25, trunk_r * 0.95, trunk_r * 0.82, trunk_r * 0.9, trunk_r * 1.05], 12)
			# buttress roots plunging into the earth
			var nroots := 5 if big else 3
			for k in nroots:
				var ra := TAU * (float(k) + r.randf_range(-0.25, 0.25)) / nroots
				var rd := Vector3(cos(ra), 0, sin(ra))
				sweep(wood, [Vector3(0, trunk_h * 0.16, 0) + rd * trunk_r * 0.5, Vector3(0, 0.05, 0) + rd * trunk_r * 1.6, Vector3(0, -0.25, 0) + rd * trunk_r * 2.6],
					[trunk_r * 0.42, trunk_r * 0.28, trunk_r * 0.08], 6)
			# knotted stubs of lost limbs on the bole
			for k in (3 if big else 1):
				var ka := r.randf() * TAU
				var kp := Vector3(top.x * 0.4, trunk_h * r.randf_range(0.35, 0.8), 0.0)
				var kd := Vector3(cos(ka), 0.25, sin(ka)).normalized()
				sweep(wood, [kp, kp + kd * trunk_r * 1.25], [trunk_r * 0.34, trunk_r * 0.24], 6)
			var limbs := 4 if big else 3
			for k in limbs:
				var a := TAU * (float(k) + r.randf_range(-0.2, 0.2)) / limbs
				var dir := Vector3(cos(a) * 1.1, r.randf_range(0.6, 0.95) if big else r.randf_range(0.55, 0.9), sin(a) * 0.6)
				limb(wood, r, top, dir, (3.6 if big else 3.0) * r.randf_range(0.85, 1.15), trunk_r * 0.62, 2 if big else 1, tips,
					{"wobble": 0.32, "rise": -0.02 if big else 0.06, "spread": 0.9, "up": 0.08 if big else 0.2, "taper": 0.6})
			var crown := top + Vector3.UP * (2.0 if big else 1.8)
			var per := int((7 if big else 6) * dens)
			clusters(cards, r, tips, maxi(per, 3), Vector2(0.75, 1.15) * (1.25 if big else 1.0), crown, 1.1 if big else 0.85)
			# a few under-clumps hanging below the limbs (dark undersides of the crown)
			for k in int(8 * dens):
				var tp: Vector3 = tips[r.randi() % tips.size()]
				card(cards, tp.lerp(top, 0.35) + Vector3(0, -0.4, 0), Vector2.ONE * r.randf_range(0.6, 0.9), crown, 0.4, r.randf())
			return _commit(cards, "holm_oak", wood, d.mats.bark)
		"olive":
			# low split trunk, twisted, wide silver crown full of holes
			for k in 2 + variant % 2:
				var a := r.randf() * TAU
				var base := Vector3(cos(a), 0, sin(a)) * 0.12
				var lean := Vector3(cos(a) * 0.9, 1.0, sin(a) * 0.6)
				limb(wood, r, base, lean, 1.7, 0.2, 2, tips, {"wobble": 0.45, "rise": 0.1, "spread": 1.0, "up": 0.15, "taper": 0.55, "kids_min": 2, "kids_max": 2})
			clusters(cards, r, tips, maxi(int(4 * dens), 2), Vector2(0.45, 0.72), Vector3(0, 2.9, 0), 0.6)
			return _commit(cards, "olive", wood, d.mats.olive_bark)
		"cypress":
			# near-black-green flame: dark smooth core plus many narrow upright clumps proud of it
			var height := 9.0 + variant * 1.4
			var rmax := 0.72 + variant * 0.06
			sweep(wood, [Vector3.ZERO, Vector3(0, 1.0, 0)], [0.2, 0.16], 8)
			var core: Array = []
			var crads: Array = []
			for i in 13:
				var t := float(i) / 12.0
				var prof := sqrt(t / 0.3) if t < 0.3 else pow((1.0 - t) / 0.7, 0.85)
				core.append(Vector3(0, 0.6 + t * height, 0))
				crads.append(maxf(rmax * prof * 0.72, 0.03))
			sweep(wood, core, crads, 10)
			var cn := int(70 * dens)
			for i in cn:
				var t := r.randf_range(0.03, 0.97)
				var prof := sqrt(t / 0.3) if t < 0.3 else pow((1.0 - t) / 0.7, 0.85)
				var a := r.randf() * TAU
				var c := Vector3(cos(a) * rmax * prof * 0.75, 0.6 + t * height, sin(a) * rmax * prof * 0.75)
				var w := maxf(rmax * prof * 0.55, 0.12)
				card(cards, c, Vector2(w, w * r.randf_range(1.5, 2.1)), Vector3(0, c.y - 0.3, 0), 0.6 + 0.4 * t, r.randf())
			return _commit(cards, "cypress", wood, d.mats.cypress_core)
		"almond":
			# small orchard tree in white blossom: dark bare limbs, sparse pale clumps along them
			limb(wood, r, Vector3.ZERO, Vector3(r.randf_range(-0.3, 0.3), 1, 0), 1.4, 0.13, 3, tips, {"wobble": 0.4, "rise": 0.12, "spread": 0.8, "up": 0.35, "taper": 0.5})
			clusters(cards, r, tips, maxi(int(2 * dens), 1), Vector2(0.28, 0.45), Vector3(0, 3.0, 0), 0.35)
			return _commit(cards, "almond", wood, d.mats.bark)
		"chestnut":
			# bare chestnut: big trunk and a fine twig silhouette (early March, buds only)
			sweep(wood, [Vector3.ZERO, Vector3(0.1, 1.4, 0), Vector3(0.2, 2.8, 0.1)], [0.5, 0.38, 0.32], 10)
			for k in 4:
				var a := TAU * float(k) / 4.0 + r.randf_range(-0.3, 0.3)
				limb(wood, r, Vector3(0.2, 2.8, 0.1), Vector3(cos(a), 1.0, sin(a) * 0.7), 3.0, 0.2, 3 if not far else 2, tips, {"wobble": 0.3, "rise": 0.05, "spread": 0.8, "up": 0.3, "taper": 0.5})
			return _commit(null, "", wood, d.mats.bark)
	return null

## Hanging dark bough (frame top edge): limb plus a cluster of silhouette clumps.
func bough_mesh(fade := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 4471
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cards := begin_cards()
	var tips: Array = []
	limb(wood, r, Vector3(-0.7, 0.3, 0), Vector3(1, -0.25, 0), 1.3, 0.06, 1, tips, {"wobble": 0.3, "rise": -0.05, "spread": 0.7, "up": -0.2, "kids_min": 2, "kids_max": 2})
	clusters(cards, r, tips, 3, Vector2(0.22, 0.36), Vector3(0, 0.3, 0), 0.3, 0.5)
	var mesh := ArrayMesh.new()
	cards.commit(mesh)
	mesh.surface_set_material(0, mats["silhouette_fade" if fade else "silhouette"])
	wood.commit(mesh)
	mesh.surface_set_material(1, d.mats.sil_bark)
	return mesh

## Dark foreground silhouette tree (frame edge, between lens and lane): a big sinuous trunk
## leaning into the frame and a hanging canopy; dissolves while it crosses the middle.
func foreground_tree(base: Vector3, lean_dir: Vector3, seed_i: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 9001 + seed_i
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cards := begin_cards()
	var tips: Array = []
	# v0.2c (critique #2): a low, slim edge trunk with a small canopy that stays in the outer corner;
	# the previous 4.2 m trunk + 3 m limbs spread a black canopy over the top quarter of the frame.
	var top := base + Vector3.UP * 3.0 + lean_dir * 0.5
	sweep(wood, [base, base + Vector3.UP * 1.5 + lean_dir * 0.1, base + Vector3.UP * 2.2 + lean_dir * 0.3, top], [0.25, 0.19, 0.15, 0.12], 10)
	for k in 2:
		var dir := (lean_dir * r.randf_range(0.6, 1.2) + Vector3.UP * r.randf_range(0.5, 0.9) + Vector3(0, 0, r.randf_range(-0.3, 0.3))).normalized()
		limb(wood, r, top, dir, 1.5, 0.14, 1, tips, {"wobble": 0.3, "rise": 0.0, "spread": 0.6, "up": 0.05})
	clusters(cards, r, tips, 1, Vector2(0.3, 0.45), top + Vector3.UP * 0.9, 0.5, 0.75)   # Round 3c: lighter frame canopy, sky shows through
	var mesh := ArrayMesh.new()
	cards.commit(mesh)
	mesh.surface_set_material(0, mats.silhouette_fade)
	wood.commit(mesh)
	mesh.surface_set_material(1, d.mats.sil_bark_fade)
	return mesh
