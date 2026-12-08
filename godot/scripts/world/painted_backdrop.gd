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
	{"tex": "bd_sky.png", "r": 15000.0, "e0": -3.0, "e1": 36.0, "v0": 0.0, "v1": 1.0, "tile": 105.0,
		"hero": 0.5, "hero_b": 240.0, "scroll": 6.0, "alpha": false, "prio": -20, "lift": 0.0},
	{"tex": "bd_far.png", "r": 11000.0, "e0": -1.0, "e1": 15.0, "v0": 0.40, "v1": 1.0, "tile": 75.0,
		"hero": 0.71, "hero_b": 232.0, "scroll": 0.0, "alpha": true, "prio": -19, "lift": 0.10},
	{"tex": "bd_mid.png", "r": 2600.0, "e0": -4.0, "e1": 7.0, "v0": 0.42, "v1": 1.0, "tile": 58.0,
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
		m.set_shader_parameter("v0", float(L.v0))
		m.set_shader_parameter("v1", float(L.v1))
		m.set_shader_parameter("use_alpha", 1.0 if L.alpha else 0.0)
		m.set_shader_parameter("lift", float(L.lift))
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
	return made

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
