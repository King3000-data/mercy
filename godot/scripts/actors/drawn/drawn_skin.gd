class_name DrawnSkin
extends RefCounted
## Generic drawn look for the cast (Mira, Tomas, Anselm, and the kit pieces of Corrado / the Remnant that have no
## hand-painted DrawnLook texture): each surface keeps its own albedo texture as the "paint" and gets the
## drawn_cel ramp + coloured rim; solid pieces get the ink hull. Same shaders as DrawnLook (Elias), so the cast
## reads as one style. Used by the portrait studio.

const SKIN_WORDS := ["skin", "body", "head"]
const NO_HULL := ["hood", "eyebrows", "eyelashes", "eyes", "eye", "teeth", "tongue", "stubble",
	# inner layers: their hull pokes through the garment worn over them as black patches
	"shirt", "shift", "hose", "undertunic"]
const HAIR_WORDS := ["hair", "eyebrows", "eyelashes", "beard"]
static var debug := ""
static var _painted_skin: Texture2D = null


## only_missing: leave surfaces that already carry a drawn_cel material (DrawnLook's painted ones) alone
static func apply(root: Node3D, who := "", only_missing := false) -> void:
	# round 4: a painted face/skin texture per character (assets/portraits/tools/paint_face.py) replaces the
	# photo-sourced MPFB skin: flat skin value, painted brows, lash/lip lines, nose shadow, cheek warmth
	var painted := "res://assets/portraits/paint/%s_skin.png" % who
	_painted_skin = load(painted) as Texture2D if who != "" and ResourceLoader.exists(painted) else null
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var n := String(mi.name).to_lower()
		if _painted_skin and (n.contains("eyebrows") or n.contains("eyelashes")):
			mi.visible = false   # the painted face carries brows and the lash line (cards read as 3-D fuzz)
			continue
		if mi.material_override:
			if only_missing and not _is_drawn(mi.material_override):
				mi.material_override = _make(mi.material_override, null, n)
			continue
		for i in mi.mesh.get_surface_count():
			var active := mi.get_active_material(i)
			if only_missing and _is_drawn(active):
				continue
			mi.set_surface_override_material(i, _make(active, mi.mesh.surface_get_material(i), n))


static func _is_drawn(m: Material) -> bool:
	if not m is ShaderMaterial or (m as ShaderMaterial).shader == null:
		return false
	var p := (m as ShaderMaterial).shader.resource_path
	return p.begins_with("res://shaders/drawn/")


static func _make(active: Material, imported: Material, n: String) -> ShaderMaterial:
	var src := active as BaseMaterial3D
	if src == null:
		src = imported as BaseMaterial3D
	var tint := Color.WHITE
	var tex: Texture2D = src.albedo_texture if src else null
	if src:
		tint = src.albedo_color
	if active is ShaderMaterial:
		# EliasLook / style_world materials: carry over their dye or pigment colour
		for key in ["dye", "pigment", "albedo", "base_color"]:
			var v: Variant = (active as ShaderMaterial).get_shader_parameter(key)
			if v is Color:
				tint = v if tex == null else tint * (v as Color) * 1.6
				break
	var sm := ShaderMaterial.new()
	sm.shader = DrawnLook.CEL
	sm.resource_name = "drawn_auto_" + n
	if debug != "" and n.contains(debug):
		print("DBG skin ", n, " active=", active, " imported=", imported, " tex=", tex.resource_path if tex else "-", " tint=", tint)
	if tex == null:
		tex = flat(tint)
		tint = Color.WHITE
	elif not n.contains("skin") and not n.contains("body") and not n.contains("eye") and not n.contains("hair") \
			and not n.contains("brow") and not n.contains("lash") and not n.contains("beard"):
		tex = _fill_gaps(tex)
	var is_skin := false
	for w in SKIN_WORDS:
		is_skin = is_skin or n.contains(w)
	if is_skin and _painted_skin and not n.contains("eye"):
		tex = _painted_skin
		tint = Color.WHITE
	sm.set_shader_parameter("paint_tex", tex)
	sm.set_shader_parameter("paint_tint", tint)
	var is_hair := false
	for w in HAIR_WORDS:
		is_hair = is_hair or n.contains(w)
	var cut := src != null and src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and src.albedo_texture != null
	if cut or is_hair:
		if src and src.albedo_texture:
			sm.set_shader_parameter("use_alpha_tex", true)
			sm.set_shader_parameter("alpha_tex", src.albedo_texture)
			sm.set_shader_parameter("cutout", true)
			sm.set_shader_parameter("cutout_threshold", 0.45)
	if is_hair:
		sm.set_shader_parameter("shadow_value", 0.62)
		sm.set_shader_parameter("mid_value", 0.84)
		sm.set_shader_parameter("shadow_hue", 0.1)
		sm.set_shader_parameter("rim_amount", 0.9)
	elif n.ends_with("eyes") or n.ends_with("eye"):
		# painted eyes, not glowing glass: no rim, no lit boost, muted
		sm.set_shader_parameter("paint_tint", tint * (Color(0.55, 0.55, 0.55) if _painted_skin else Color(0.72, 0.72, 0.72)))
		sm.set_shader_parameter("paint_saturation", 0.6 if _painted_skin else 1.0)
		sm.set_shader_parameter("rim_amount", 0.0)
		sm.set_shader_parameter("lit_boost", 0.7 if _painted_skin else 0.8)
	elif is_skin and _painted_skin:
		# painted face: three hard bands (lit / mid / shadow) + a strong coloured rim = the 4-tone BC face
		sm.set_shader_parameter("shadow_hue", 0.45)
		sm.set_shader_parameter("mid_value", 0.86)
		sm.set_shader_parameter("shadow_value", 0.64)
		sm.set_shader_parameter("band_lit", 0.38)
		sm.set_shader_parameter("band_mid", -0.12)
		sm.set_shader_parameter("band_soft", 0.012)
		sm.set_shader_parameter("lit_boost", 0.95)
		sm.set_shader_parameter("rim_amount", 1.1)
		sm.set_shader_parameter("rim_width", 0.26)
	elif is_skin:
		# same skin ramp as DrawnLook's body (round 3: no blown-out lit band)
		sm.set_shader_parameter("shadow_hue", 0.35)
		sm.set_shader_parameter("mid_value", 0.84)
		sm.set_shader_parameter("shadow_value", 0.68)
		sm.set_shader_parameter("band_lit", 0.42)
		sm.set_shader_parameter("band_mid", -0.2)
		sm.set_shader_parameter("band_soft", 0.06)
		sm.set_shader_parameter("lit_boost", 0.9)
		sm.set_shader_parameter("rim_amount", 0.6)
	else:
		sm.set_shader_parameter("rim_amount", 1.25)
	var hull := not cut and not is_hair
	for w in NO_HULL:
		hull = hull and not n.contains(w)
	if hull:
		var ol := ShaderMaterial.new()
		ol.shader = DrawnLook.OUTLINE
		ol.set_shader_parameter("width_px", (2.8 if is_skin else 3.0) * DrawnLook.outline_scale)
		sm.next_pass = ol
	return sm


static var _filled := {}


## Some cast cloth bakes leave UV-gap texels pure black that the mesh still samples (Tomas's tunic): fill them
## with the garment's mean colour so they paint as cloth, not as black holes. Cached per texture.
static func _fill_gaps(tex: Texture2D) -> Texture2D:
	var key := tex.resource_path
	if _filled.has(key):
		return _filled[key]
	var img := tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var sm := img.duplicate() as Image
	sm.resize(64, 64, Image.INTERPOLATE_NEAREST)
	var acc := Color(0, 0, 0)
	var cnt := 0
	for y in 64:
		for x in 64:
			var c := sm.get_pixel(x, y)
			if c.r + c.g + c.b > 0.06:
				acc += c
				cnt += 1
	if cnt == 0 or cnt > 64 * 64 * 0.97:
		_filled[key] = tex
		return tex
	var mean := acc / float(cnt)
	var data := img.get_data()
	var r8 := int(mean.r * 255.0)
	var g8 := int(mean.g * 255.0)
	var b8 := int(mean.b * 255.0)
	for i in range(0, data.size(), 4):
		if data[i] + data[i + 1] + data[i + 2] < 12:
			data[i] = r8
			data[i + 1] = g8
			data[i + 2] = b8
	var out := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
	out.generate_mipmaps()
	var t := ImageTexture.create_from_image(out)
	_filled[key] = t
	return t


static func flat(c: Color) -> Texture2D:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)
