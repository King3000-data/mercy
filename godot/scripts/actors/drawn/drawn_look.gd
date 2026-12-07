class_name DrawnLook
extends Node
## Drawn-look Elias (Belmont's Curse method): re-skins the SAME elias_modular.glb instance with hand-painted
## albedo textures, the drawn_cel 3-band ramp + coloured rim, and an inverted-hull ink outline.
## Skeleton, animations, spring cloth, sockets and FootIK are untouched (materials only).
## Toggle: user arg  --elias=drawn | --elias=model   (default: model).  See docs/drawn-elias-handoff.md.

const TEX_DIR := "res://assets/characters/elias_drawn/textures/"
const CEL := preload("res://shaders/drawn/drawn_cel.gdshader")
const CEL_2S := preload("res://shaders/drawn/drawn_cel_2s.gdshader")
const TWO_SIDED := ["cloak", "cloak_armoured", "hood"]
const OUTLINE := preload("res://shaders/drawn/drawn_outline.gdshader")
## meshes that get an ink hull (big silhouette shapes); small bits rely on painted ink lines
const HULL := {"body": 3.0, "cloak": 3.6, "cloak_armoured": 3.6, "hood": 3.6, "tunic": 3.2, "tunic_skirt": 3.2,
	"tunic_surcoated": 2.6, "hose": 2.2, "shoes": 2.2, "boots": 2.2, "belt": 1.6, "purse": 1.6, "satchel": 1.6,
	"gambeson": 2.6, "gambeson_skirt": 2.6, "surcoat": 2.6, "surcoat_skirt": 2.6, "penitent_tunic": 2.6,
	"penitent_skirt": 2.6, "gloves": 2.0, "scabbard": 1.8}
## painted marks replace these meshes (brows, lashes and stubble are painted on the face texture)
const HIDE := ["eyebrows", "eyelashes", "stubble"]
const EXPRESSIONS := ["neutral", "anger", "hurt"]

static var outline_scale := 1.0
var root: Node3D
var _body_mat: ShaderMaterial
var _expr := "neutral"
var _expr_tex := {}
var _hidden: Array[MeshInstance3D] = []


static func mode_from_args() -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		var s := String(a).trim_prefix("--")
		if s.begins_with("elias="):
			return s.get_slice("=", 1)
	return "model"


static func enabled() -> bool:
	return mode_from_args() == "drawn"


static func _tex(short: String) -> Texture2D:
	var p := TEX_DIR + short + ".png"
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


func apply(model_root: Node3D) -> void:
	root = model_root
	for e in EXPRESSIONS:
		_expr_tex[e] = _tex("body_" + e)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		_skin(mi as MeshInstance3D)


func _skin(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	var short := String(mi.name).trim_prefix("elias_")
	if short in HIDE:
		mi.visible = false
		mi.set_meta("drawn_hidden", true)
		_hidden.append(mi)
		return
	var tex: Texture2D = _expr_tex.get(_expr) if short == "body" else _tex(short)
	if tex == null:
		return
	for i in mi.mesh.get_surface_count():
		var sm := ShaderMaterial.new()
		sm.shader = CEL_2S if short in TWO_SIDED else CEL
		if short in TWO_SIDED:
			sm.set_shader_parameter("lining_color", Color("#b8a684"))   # undyed natural wool lining
		sm.resource_name = "drawn_" + short
		sm.set_shader_parameter("paint_tex", tex)
		if short.begins_with("hair"):
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src and src.albedo_texture:
				sm.set_shader_parameter("use_alpha_tex", true)
				sm.set_shader_parameter("alpha_tex", src.albedo_texture)
				sm.set_shader_parameter("cutout", true)
				sm.set_shader_parameter("cutout_threshold", 0.5)
				# hair cards have noisy normals: flatten the ramp so the hair reads as one painted mass
				sm.set_shader_parameter("shadow_value", 0.72)
				sm.set_shader_parameter("mid_value", 0.86)
				sm.set_shader_parameter("shadow_hue", 0.0)
				sm.set_shader_parameter("rim_amount", 0.6)
		if short == "body":
			sm.set_shader_parameter("shadow_hue", 0.35)    # skin keeps warm shadows
			sm.set_shader_parameter("mid_value", 0.86)
			sm.set_shader_parameter("shadow_value", 0.55)
			sm.set_shader_parameter("band_lit", 0.2)
			sm.set_shader_parameter("band_mid", -0.25)
			sm.set_shader_parameter("rim_amount", 0.5)
			_body_mat = sm
		if short.begins_with("cloak") or short == "hood":
			sm.set_shader_parameter("rim_amount", 1.3)
		if HULL.has(short):
			var ol := ShaderMaterial.new()
			ol.shader = OUTLINE
			ol.set_shader_parameter("width_px", HULL[short] * outline_scale)
			sm.next_pass = ol
		mi.set_surface_override_material(i, sm)


## Swap the painted face: "neutral", "anger" (attacks) or "hurt" (taking damage).
func set_expression(e: String) -> void:
	if e == _expr or not _expr_tex.has(e) or _expr_tex[e] == null:
		return
	_expr = e
	if _body_mat:
		_body_mat.set_shader_parameter("paint_tex", _expr_tex[e])


func _process(_dt: float) -> void:
	# EliasLook.refresh() re-shows meshes by outfit rules; keep painted-over meshes hidden.
	for mi in _hidden:
		if is_instance_valid(mi) and mi.visible:
			mi.visible = false
