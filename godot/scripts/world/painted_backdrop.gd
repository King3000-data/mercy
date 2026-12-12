## v0.4 painted backdrop: hand-painted panorama layers (AI-generated with ChatGPT image generation,
## edited: magenta keyed to alpha, resized) on cylindrical curtains around the town, replacing the
## procedural far vista where the textures exist. Depth planes, far to near:
##   sky  (dusk clouds, slow drift)  ->  far (Val d'Elsa + San Gimignano)  ->  mid (olives, cypress,
##   farms, a pieve). The near procedural fields (VistaLayer0) stay in front, birds stay in the sky.
## All placements keep San Gimignano at its staged bearing (style_r3._towns, 238.5 deg).
extends RefCounted

const DIR := "res://assets/environment/painted_backdrop/"
const SHADER := preload("res://shaders/style/painted_backdrop.gdshader")

## r = curtain radius (m); e0/e1 = elevation (deg) of the image rows v1 (bottom) / v0 (top);
## tile = degrees of arc per image width; hero = image x placed at bearing hero_b.
const LAYERS := [
	{"tex": "bd_sky.png", "r": 15000.0, "e0": -3.0, "e1": 36.0, "v0": 0.0, "v1": 1.0, "tile": 90.0,
		"hero": 0.5, "hero_b": 240.0, "scroll": 300.0, "alpha": false, "prio": -20, "lift": 0.0},
	{"tex": "bd_far.png", "r": 11000.0, "e0": -1.0, "e1": 15.0, "v0": 0.40, "v1": 1.0, "tile": 90.0,
		"hero": 0.71, "hero_b": 232.0, "scroll": 0.0, "alpha": true, "prio": -19, "lift": 0.10},
	{"tex": "bd_mid.png", "r": 2600.0, "e0": -4.0, "e1": 7.0, "v0": 0.42, "v1": 1.0, "tile": 60.0,
		"hero": 0.18, "hero_b": 205.0, "scroll": 0.0, "alpha": true, "prio": -18, "lift": 0.0},
]
const HIDE := ["VistaLayer1", "VistaLayer2", "VistaLayer3", "VistaLayer4", "VistaTowns", "VistaFarms",
	"VistaSmoke", "SkyRibbons0", "SkyRibbons1", "SkyRibbons2", "ValleyHaze"]

static func available() -> bool:
	return ResourceLoader.exists(DIR + "bd_far.png") and ResourceLoader.exists(DIR + "bd_sky.png")

## Build under `parent` (the PaintedDressing node), centred like the vista. Returns the cards made.
static func build(parent: Node3D, centre: Vector3) -> int:
	if not available():
		return 0
	var made := 0
	for L in LAYERS:
		var path: String = DIR + String(L.tex)
		if not ResourceLoader.exists(path):
			continue
		var r: float = L.r
		var tile_m := deg_to_rad(float(L.tile)) * r
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.render_priority = int(L.prio)
		m.set_shader_parameter("tex", load(path))
		m.set_shader_parameter("tile_m", tile_m)
		# u(b) = rad(b)*r / tile_m + phase ; want u(hero_b) = hero (first, unmirrored tile)
		m.set_shader_parameter("phase", float(L.hero) - deg_to_rad(float(L.hero_b)) * r / tile_m)
		m.set_shader_parameter("scroll_mps", float(L.scroll))
		if float(L.scroll) > 0.0:
			# TOWN-V06: the painting's own cloud masses drift on the tramontana in three parallax
			# bands (high slow, low fast). Root cause of the e1-e3 "only ~4 px/s, all bands together"
			# (speed x4 changed nothing): the "gradient" term was a mip-4.5 blur of a 4096 px painting,
			# i.e. it still held every cloud MASS (detail removed was < ~0.5 deg), and it drifts at
			# base_speed for all bands. The bands only carried faint fine texture. grad_lod 9 leaves a
			# true colour gradient, so the masses live in the bands. Scale: 1.0 = ~50 px/s at 1080p
			# (fov 38): high ~8, mid ~15, low ~25 px/s.
			m.set_shader_parameter("grad_lod", 9.0)
			m.set_shader_parameter("base_speed", 0.05)
			m.set_shader_parameter("layer_speed", Vector3(0.16, 0.30, 0.50))
			m.set_shader_parameter("evolve", 0.22)
		m.set_shader_parameter("v0", float(L.v0))
		m.set_shader_parameter("v1", float(L.v1))
		m.set_shader_parameter("use_alpha", 1.0 if L.alpha else 0.0)
		m.set_shader_parameter("lift", float(L.lift))
		# demo-gaps 2026-12-11 (Jared: "a bright sunset/daytime background behind a night scene"):
		# the panorama was painted at dusk; grade it to the raid night (moonlit violet-blue, hills
		# darker than the sky, a dull fire-glow haze low on the far hills instead of sunlight).
		var night_tint: Color = {"bd_sky.png": Color(0.46, 0.46, 0.68), "bd_far.png": Color(0.26, 0.27, 0.42),
			"bd_mid.png": Color(0.32, 0.30, 0.44)}.get(String(L.tex), Color(0.5, 0.5, 0.65))
		m.set_shader_parameter("tint", Vector3(night_tint.r, night_tint.g, night_tint.b))
		m.set_shader_parameter("haze_col", Vector3(0.55, 0.26, 0.16))
		if String(L.tex) == "bd_sky.png":
			m.set_shader_parameter("horizon_cool", 0.85)
		var mi := MeshInstance3D.new()
		mi.name = "PaintedBackdrop_" + String(L.tex).get_basename()
		mi.mesh = _curtain(centre, r, float(L.e0), float(L.e1), 115.0, 475.0, 180)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4000.0
		parent.add_child(mi)
		made += 1
	if made > 0:
		for n in parent.get_children():
			if String(n.name) in HIDE:
				(n as Node3D).visible = false
		if DRIFT_CLOUDS:
			_drift_layer(parent, centre)
	return made

## TOWN-V06 (Jared: "thin blue-white ribbon streaks with hard ends"): the procedural raft layer below
## rendered as dark plum masses with a thin moon-lit top line, and it hid the painted sky Jared likes.
## Off; the painted sky's own masses now drift in three parallax bands instead. Kept for reuse.
const DRIFT_CLOUDS := false

## Demo-gaps 2026-12-11: procedural drifting cloud rafts + raid smoke in front of the painted sky
## (the painting alone read as static). Transparent, unshaded, drawn after the opaque cards.
## Three parallax layers, one wind (tramontana): far = slow, large, dim; near = faster, lower, bigger
## silhouettes with the strongest fire-lit bellies. Speeds in degrees of sky per second.
const DRIFT_LAYERS := [
	# radius, elev lo, elev hi, speed_dps, mass_deg, gap, opacity, fire_glow, seed, priority
	[6400.0, 8.0, 34.0, 0.35, 40.0, 0.50, 0.75, 0.45, 1.3, -12],
	[5200.0, 4.0, 26.0, 0.80, 30.0, 0.52, 0.88, 0.75, 4.7, -11],
	[4200.0, 1.5, 18.0, 1.50, 22.0, 0.55, 0.94, 1.00, 8.1, -10],
]

static func _drift_layer(parent: Node3D, centre: Vector3) -> void:
	var sh := preload("res://shaders/style/drift_clouds.gdshader")
	for i in DRIFT_LAYERS.size():
		var L: Array = DRIFT_LAYERS[i]
		var m := ShaderMaterial.new()
		m.shader = sh
		m.render_priority = int(L[9])
		m.set_shader_parameter("radius", L[0])
		m.set_shader_parameter("speed_dps", L[3])
		m.set_shader_parameter("mass_deg", L[4])
		m.set_shader_parameter("gap", L[5])
		m.set_shader_parameter("opacity", L[6])
		m.set_shader_parameter("fire_glow", L[7])
		m.set_shader_parameter("seed", L[8])
		var mi := MeshInstance3D.new()
		mi.name = "DriftClouds%d" % i
		mi.mesh = _curtain(centre, float(L[0]), float(L[1]), float(L[2]), 115.0, 475.0, 120)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4000.0
		parent.add_child(mi)

static func _curtain(centre: Vector3, r: float, e0: float, e1: float, b0: float, b1: float, cols: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := tan(deg_to_rad(e0)) * r + 1.3
	var y1 := tan(deg_to_rad(e1)) * r + 1.3
	for c in cols:
		var ba := deg_to_rad(lerpf(b0, b1, float(c) / cols))
		var bb := deg_to_rad(lerpf(b0, b1, float(c + 1) / cols))
		var pa := centre + Vector3(sin(ba), 0, -cos(ba)) * r
		var pb := centre + Vector3(sin(bb), 0, -cos(bb)) * r
		var q := [[pa, y0, ba * r, 0.0], [pb, y0, bb * r, 0.0], [pb, y1, bb * r, 1.0], [pa, y0, ba * r, 0.0], [pb, y1, bb * r, 1.0], [pa, y1, ba * r, 1.0]]
		for e in q:
			st.set_uv(Vector2(e[2], e[3]))
			var p: Vector3 = e[0]
			st.add_vertex(Vector3(p.x, e[1], p.z))
	return st.commit()
