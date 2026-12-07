class_name DrawnLook
extends Node
## Drawn-look Elias (Belmont's Curse method): re-skins the SAME elias_modular.glb instance with hand-painted
## albedo textures, the drawn_cel 3-band ramp + coloured rim, and an inverted-hull ink outline.
## Skeleton, animations, spring cloth, sockets and FootIK are untouched (materials only).
## Toggle: user arg  --elias=drawn | --elias=model   (default: drawn since round 3).  See docs/drawn-elias-handoff.md.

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
const HAIR_GLB := "res://assets/characters/elias_drawn/hair_drawn.glb"
## heavy-wool drape (drawn_drape.gdshaderinc) per two-sided mesh: [fold_amp, folds, hang, hood_inflate]
const DRAPE := {"cloak": [0.032, 7.0, 0.22, 0.0], "cloak_armoured": [0.03, 7.0, 0.2, 0.0],
	"hood": [0.012, 5.0, 0.0, 0.028]}
var root: Node3D
var hair_drawn: MeshInstance3D
var pose: DrawnPose
var _body_mat: ShaderMaterial
var _expr := "neutral"
var _expr_tex := {}
var _hidden: Array[MeshInstance3D] = []


static func mode_from_args() -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		var s := String(a).trim_prefix("--")
		if s.begins_with("elias="):
			return s.get_slice("=", 1)
	return "drawn"   # round 3: drawn is the shipped default; --elias=model restores the 3-D look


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
	_add_hair()
	_add_pose()


## Clumped, inked hair shells (hair_drawn.glb, built in Blender by tools/make_hair.py) replace the stock hair cap.
## The new mesh is skinned 100 % to the Head bone through the stock hair's own Skin, so it rides every animation
## exactly like the original (same mesh space, same bind poses).
func _add_hair() -> void:
	var src: MeshInstance3D = null
	for mi in root.find_children("elias_hair*", "MeshInstance3D", true, false):
		if String(mi.name) == "elias_hair":
			src = mi
		if not String(mi.name).begins_with("elias_hair_drawn"):
			mi.visible = false
			mi.set_meta("drawn_hidden", true)
			_hidden.append(mi)
	if src == null or src.skin == null or not ResourceLoader.exists(HAIR_GLB):
		return
	var sk := src.get_node_or_null(src.skeleton) as Skeleton3D
	if sk == null:
		return
	var head := sk.find_bone("Head")
	var bind := -1
	for i in src.skin.get_bind_count():
		if src.skin.get_bind_bone(i) == head or String(src.skin.get_bind_name(i)) == "Head":
			bind = i
			break
	var inst := (load(HAIR_GLB) as PackedScene).instantiate()
	var hm: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false).front()
	var arrays := hm.mesh.surface_get_arrays(0)
	inst.free()
	if bind < 0 or arrays.is_empty():
		return
	var n: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(n * 4)
	weights.resize(n * 4)
	for v in n:
		bones[v * 4] = bind
		weights[v * 4] = 1.0
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "elias_hair_drawn"
	mi.mesh = am
	mi.transform = src.transform
	src.get_parent().add_child(mi)
	mi.skin = src.skin
	mi.skeleton = mi.get_path_to(sk)
	var sm := ShaderMaterial.new()
	sm.shader = CEL
	sm.resource_name = "drawn_hair_drawn"
	sm.set_shader_parameter("paint_tex", _tex("hair_drawn"))
	sm.set_shader_parameter("shadow_hue", 0.0)
	sm.set_shader_parameter("mid_value", 0.78)
	sm.set_shader_parameter("shadow_value", 0.55)
	sm.set_shader_parameter("rim_amount", 1.0)
	var ol := ShaderMaterial.new()
	ol.shader = OUTLINE
	ol.set_shader_parameter("width_px", 1.7 * outline_scale)
	sm.next_pass = ol
	mi.set_surface_override_material(0, sm)
	hair_drawn = mi


## Contrapposto idle layer (see drawn_pose.gd); fades out on non-idle clips.
func _add_pose() -> void:
	var sks := root.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	pose = DrawnPose.new()
	pose.name = "DrawnPose"
	var aps := root.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		pose.anim = aps.front()
	var sk := sks.front() as Skeleton3D
	sk.add_child(pose)
	# modifiers run in child order: the contrapposto must run BEFORE FootIK so the feet are re-planted after it
	# (round 3: with drawn as the default, running after FootIK floated the planted foot 5-9 cm)
	for c in sk.get_children():
		if c is FootIK:
			sk.move_child(pose, c.get_index())
			break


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
			# skin: soft painted steps - a clean face, not a patchwork of bands on the facial planes. Round 3: the lit
			# band blew out to a flat white patch, so the lit value is held below paper white and a narrow mid band
			# turns the form between light and shadow.
			sm.set_shader_parameter("shadow_hue", 0.35)    # skin keeps warm shadows
			sm.set_shader_parameter("mid_value", 0.84)
			sm.set_shader_parameter("shadow_value", 0.68)
			sm.set_shader_parameter("band_lit", 0.42)
			sm.set_shader_parameter("band_mid", -0.2)
			sm.set_shader_parameter("band_soft", 0.06)
			sm.set_shader_parameter("lit_boost", 0.9)
			sm.set_shader_parameter("rim_amount", 0.5)
			_body_mat = sm
		if short.begins_with("cloak") or short == "hood":
			sm.set_shader_parameter("rim_amount", 1.3)
		var drape: Array = DRAPE.get(short, [])
		if HULL.has(short):
			var ol := ShaderMaterial.new()
			ol.shader = OUTLINE
			ol.set_shader_parameter("width_px", HULL[short] * outline_scale)
			sm.next_pass = ol
		for m: ShaderMaterial in ([sm, sm.next_pass] if sm.next_pass else [sm]):
			if not drape.is_empty():
				m.set_shader_parameter("drape_enabled", true)
				m.set_shader_parameter("drape_fold_amp", drape[0])
				m.set_shader_parameter("drape_folds", drape[1])
				m.set_shader_parameter("drape_hang", drape[2])
				m.set_shader_parameter("hood_inflate", drape[3])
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
