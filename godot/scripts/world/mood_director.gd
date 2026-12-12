class_name MoodDirector
extends Node
## v0.5 scene MOOD system (data/moods/moods.json). One per level. Layers, highest wins:
##   base (area / time of day) < combat < boss < beat (story / prayer / manifestation)
## The effective mood BLENDS over its `blend` seconds into: key/fill/rim light colour and energy,
## ambient, fog tint + density, exposure, contrast, saturation, glow/bloom, the painted sky's
## horizon/mid/zenith, a screen grade (coloured shadows, highlight tint, brightness, coloured
## vignette, demon flicker) and camera-following mood particles (dust, embers, ash, petals, snow).
## Low health adds a pulsing red vignette on top (set_hurt). Quality preset scales particles/rim.

const PATH := "res://data/moods/moods.json"
const LAYERS := ["base", "combat", "boss", "beat"]
## how strongly a mood's hue replaces the level's authored hue (1 = fully)
const W_KEY := 0.55
const W_FILL := 0.6
const W_AMB := 0.6
const W_FOG := 0.75
const W_GLOW := 0.65
const W_SKY := 0.7
const NUM_KEYS := ["key_mul", "fill_mul", "ambient_mul", "fog_mul", "rim_energy", "tint_amount", "exposure",
	"contrast", "saturation", "brightness", "glow", "bloom", "vignette", "particle_amount", "flicker", "sky_w"]
const COL_KEYS := ["key", "fill", "ambient", "fog", "rim", "shadow_tint", "highlight_tint", "vignette_col",
	"sky_horizon", "sky_mid", "sky_zenith"]

static var _db: Dictionary = {}

var env: Environment
var key: Light3D
var key_source: Light3D        # if set, the key's authored colour/energy are re-read from it every frame
var fill: Light3D
var sky_mat: ShaderMaterial
var camera_getter: Callable    # -> Camera3D
var rim: DirectionalLight3D
var grade: ColorRect
var particles: GPUParticles3D
var layers := {}               # layer -> mood name
var current := ""
var cur := {}                  # live blended values
var _from := {}
var _to := {}
var _t := 1.0
var _dur := 1.0
var _hurt := 0.0
var hurt_target := 0.0
var _time := 0.0
var _base := {}
var _ptype := ""
var quality_scale := 1.0
## demo-gaps 2026-12-11: scales how far a mood's contrast / vignette depart from neutral (1 = as
## authored). Levels whose look already carries strong value design (town) set < 1.
var contrast_damp := 1.0


static func db() -> Dictionary:
	if _db.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_db = parsed if parsed is Dictionary else {}
	return _db


static func names() -> Array:
	return db().keys().filter(func(k): return not String(k).begins_with("_"))


func _init() -> void:
	name = "MoodDirector"
	process_priority = 100   # after the level wrote its clock-driven lights this frame


## Bind to a level's lighting. Call once after the level built its environment and lights.
func bind(p_env: Environment, p_key: Light3D, p_fill: Light3D = null, p_sky: ShaderMaterial = null, p_key_source: Light3D = null) -> void:
	env = p_env
	key = p_key
	fill = p_fill
	sky_mat = p_sky
	key_source = p_key_source
	_base = {
		"key": key.light_color if key else Color.WHITE, "key_e": key.light_energy if key else 1.0,
		"fill": fill.light_color if fill else Color.WHITE, "fill_e": fill.light_energy if fill else 0.0,
		"ambient": env.ambient_light_color, "ambient_e": env.ambient_light_energy,
		"fog": env.fog_light_color, "fog_d": env.fog_density,
		"exposure": env.tonemap_exposure, "contrast": env.adjustment_contrast if env.adjustment_enabled else 1.0,
		"saturation": env.adjustment_saturation if env.adjustment_enabled else 1.0,
		"glow": env.glow_intensity, "bloom": env.glow_bloom}
	env.adjustment_enabled = true
	if sky_mat:
		for k in ["horizon_col", "mid_col", "zenith_col"]:
			_base["sky_" + k] = sky_mat.get_shader_parameter(k)
	var q := 2
	if get_node_or_null("/root/Settings"):
		q = int(Settings.quality)
	quality_scale = [0.0, 0.5, 1.0, 1.25][clampi(q, 0, 3)]
	_build_rim()
	_build_grade()
	_build_particles()


func _build_rim() -> void:
	rim = DirectionalLight3D.new()
	rim.name = "MoodRim"
	rim.shadow_enabled = false
	rim.light_energy = 0.0
	rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	rim.light_specular = 1.4
	rim.visible = quality_scale > 0.0
	add_child(rim)


func _build_grade() -> void:
	var cl := CanvasLayer.new()
	cl.layer = -1   # over the 3D world, under HUD/dialogue
	cl.name = "MoodGrade"
	add_child(cl)
	grade = ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/style/mood_grade.gdshader")
	grade.material = m
	cl.add_child(grade)


func _build_particles() -> void:
	particles = GPUParticles3D.new()
	particles.name = "MoodParticles"
	particles.amount = maxi(1, int(90 * maxf(quality_scale, 0.1)))
	particles.lifetime = 6.0
	particles.preprocess = 6.0
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-14, -6, -8), Vector3(28, 14, 16))
	particles.amount_ratio = 0.0
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(11, 4.5, 3.5)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color(1, 1, 1, 1))
	fade.add_point(0.75, Color(1, 1, 1, 1))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	particles.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.vertex_color_use_as_albedo = true
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	mm.albedo_texture = gt
	q.material = mm
	particles.draw_pass_1 = q
	particles.visible = quality_scale > 0.0
	add_child(particles)


func _particle_type(t: String) -> void:
	if t == _ptype or particles == null:
		return
	_ptype = t
	var pm := particles.process_material as ParticleProcessMaterial
	var mm := (particles.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	var spec: Array = {
		"dust": [Color(1.0, 0.86, 0.6, 0.55), Vector3(0, -0.01, 0), 0.05, 0.04, 0.3],
		"embers": [Color(1.0, 0.5, 0.18, 0.95), Vector3(0, 0.45, 0), 0.5, 0.06, 1.0],
		"ash": [Color(0.55, 0.5, 0.52, 0.7), Vector3(0.2, -0.25, 0), 0.25, 0.07, 0.8],
		"petals": [Color(1.0, 0.7, 0.78, 0.85), Vector3(0.3, -0.35, 0), 0.4, 0.08, 0.9],
		"snow": [Color(0.95, 0.97, 1.0, 0.85), Vector3(0.05, -0.6, 0), 0.15, 0.06, 0.5],
	}.get(t, [Color(1, 1, 1, 0), Vector3.ZERO, 0.0, 0.04, 0.0])
	pm.color = spec[0]
	pm.gravity = spec[1]
	pm.initial_velocity_min = float(spec[2]) * 0.5
	pm.initial_velocity_max = float(spec[2])
	pm.direction = Vector3(0, 1, 0) if t == "embers" else Vector3(1, 0, 0)
	pm.spread = 60.0
	pm.turbulence_noise_strength = float(spec[4])
	(particles.draw_pass_1 as QuadMesh).size = Vector2(spec[3], spec[3])
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if t in ["dust", "embers"] else BaseMaterial3D.BLEND_MODE_MIX


## Set (or clear with "") one mood layer. Blends to the new effective mood.
func set_layer(layer: String, mood: String, blend := -1.0) -> void:
	if layers.get(layer, "") == mood:
		return
	if mood == "":
		layers.erase(layer)
	else:
		layers[layer] = mood
	var eff := effective()
	if eff != current:
		_go(eff, blend)


func effective() -> String:
	for i in range(LAYERS.size() - 1, -1, -1):
		var m: String = layers.get(LAYERS[i], "")
		if m != "" and db().has(m):
			return m
	return ""


func set_hurt(v: float) -> void:
	hurt_target = clampf(v, 0.0, 1.0)


## Poll-driven layers for an action level: combat / boss / demon from the active encounter,
## grace while praying, red vignette at low health. Call every frame from the level.
func drive(player: Node, enc_id: String, beat := "") -> void:
	if player == null:
		return
	var combat := ""
	var boss := ""
	if enc_id == "corrado":
		boss = "boss_corrado"
	elif enc_id in ["manifestation", "demon"]:
		combat = "demon"
	elif enc_id != "":
		combat = "combat"
	var st := String(player.get("state"))
	if beat == "" and (st == "pray" or bool(player.get("kneeling"))):
		beat = "grace"
	set_layer("combat", combat)
	set_layer("boss", boss)
	set_layer("beat", beat)
	var mh := float(player.get("max_hp"))
	var hpv := float(player.get("hp"))
	set_hurt(0.0 if mh <= 0.0 or bool(player.get("dead")) else clampf((0.4 - hpv / mh) / 0.3, 0.0, 1.0))


func _resolved(m: String) -> Dictionary:
	var src: Dictionary = db().get(m, {})
	var out := {}
	for k in NUM_KEYS:
		out[k] = float(src.get(k, 1.0 if k in ["key_mul", "fill_mul", "ambient_mul", "fog_mul", "exposure", "contrast", "saturation", "brightness"] else 0.0))
	if src.has("sky_horizon"):
		out["sky_w"] = 1.0
	for k in COL_KEYS:
		if src.has(k):
			out[k] = Color(String(src[k]))
		else:
			out[k] = cur.get(k, Color.WHITE)
	out["glow"] = float(src.get("glow", _base.get("glow", 0.3)))
	out["bloom"] = float(src.get("bloom", _base.get("bloom", 0.05)))
	out["particles"] = String(src.get("particles", ""))
	return out


func _go(m: String, blend: float) -> void:
	current = m
	var tgt := _resolved(m)
	if cur.is_empty():
		cur = tgt.duplicate()
		_from = tgt.duplicate()
		_to = tgt
		_t = 1.0
	else:
		_from = cur.duplicate()
		_to = tgt
		_t = 0.0
		_dur = blend if blend > 0.0 else float(db().get(m, {}).get("blend", 1.5))
	_particle_type(String(tgt["particles"]))


func _process(delta: float) -> void:
	if env == null or cur.is_empty():
		return
	_time += delta
	if _t < 1.0:
		_t = minf(1.0, _t + delta / maxf(_dur, 0.05))
		var s := smoothstep(0.0, 1.0, _t)
		for k in _to:
			var a: Variant = _from.get(k, _to[k])
			var b: Variant = _to[k]
			if b is Color:
				cur[k] = (a as Color).lerp(b, s)
			elif b is float:
				cur[k] = lerpf(float(a), b, s)
			else:
				cur[k] = b
	_hurt = move_toward(_hurt, hurt_target, delta * 0.8)
	_apply()


func _apply() -> void:
	var kc: Color = key_source.light_color if key_source else _base["key"]
	var ke: float = key_source.light_energy * (1.0 if key_source.visible else 0.0) if key_source else _base["key_e"]
	if key:
		key.light_color = kc.lerp(cur["key"], W_KEY)
		key.light_energy = ke * cur["key_mul"]
	if fill:
		fill.light_color = (_base["fill"] as Color).lerp(cur["fill"], W_FILL)
		fill.light_energy = _base["fill_e"] * cur["fill_mul"]
	env.ambient_light_color = (_base["ambient"] as Color).lerp(cur["ambient"], W_AMB)
	env.ambient_light_energy = _base["ambient_e"] * cur["ambient_mul"]
	env.fog_light_color = (_base["fog"] as Color).lerp(cur["fog"], W_FOG)
	env.fog_density = _base["fog_d"] * cur["fog_mul"]
	env.tonemap_exposure = _base["exposure"] * cur["exposure"]
	env.adjustment_contrast = _base["contrast"] * (1.0 + (float(cur["contrast"]) - 1.0) * contrast_damp)
	env.adjustment_saturation = _base["saturation"] * cur["saturation"]
	env.glow_intensity = lerpf(_base["glow"], cur["glow"], W_GLOW)
	env.glow_bloom = lerpf(_base["bloom"], cur["bloom"], W_GLOW)
	if sky_mat and _base.has("sky_horizon_col"):
		var sw: float = cur.get("sky_w", 0.0) * W_SKY
		for k in ["horizon", "mid", "zenith"]:
			var bc: Variant = _base["sky_%s_col" % k]
			if bc is Color:
				sky_mat.set_shader_parameter("%s_col" % k, (bc as Color).lerp(cur.get("sky_" + k, bc), sw))
	var cam: Camera3D = camera_getter.call() if camera_getter.is_valid() else get_viewport().get_camera_3d()
	if rim and cam:
		# backlight from behind the action plane toward the camera, a little from above
		rim.look_at_from_position(Vector3.ZERO, (cam.global_basis.z + Vector3.DOWN * 0.35).normalized(), Vector3.UP)
		rim.light_color = cur["rim"]
		rim.light_energy = cur["rim_energy"] * minf(quality_scale, 1.0)
	if particles and cam:
		particles.global_position = cam.global_position - cam.global_basis.z * 9.0
		particles.amount_ratio = clampf(cur["particle_amount"] * (1.0 if _ptype != "" else 0.0), 0.0, 1.0)
	if grade:
		var m := grade.material as ShaderMaterial
		m.set_shader_parameter("shadow_tint", cur["shadow_tint"])
		m.set_shader_parameter("highlight_tint", cur["highlight_tint"])
		m.set_shader_parameter("tint_amount", cur["tint_amount"])
		m.set_shader_parameter("brightness", cur["brightness"])
		m.set_shader_parameter("vignette", cur["vignette"] * lerpf(0.6, 1.0, contrast_damp))
		m.set_shader_parameter("vignette_col", cur["vignette_col"])
		m.set_shader_parameter("hurt", _hurt)
		m.set_shader_parameter("flicker", cur["flicker"])
		m.set_shader_parameter("time_s", _time)
