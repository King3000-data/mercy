class_name DialogueBox
extends CanvasLayer
## Portrait dialogue: speaker portrait (ARTIST's res://assets/characters/<id>/portraits/<expr>.png,
## falling back to neutral, then to a live SubViewport render of the character GLB), name plate and
## text with a typewriter reveal. Advance with attack / jump / pray / click / tap.

const GOLD := Color(0.86, 0.7, 0.36)
var panel: PanelContainer
var portrait: TextureRect
var name_lbl: Label
var text_lbl: RichTextLabel
var advance_lbl: Label
var _advance := false
var _vp_cache := {}
var voice: AudioStreamPlayer
signal mouth_amplitude(speaker: String, amplitude: float)
var active_speaker := ""
var music_db := 0.0

static func lines_for(scene_id: String, language := "en") -> Array:
	var path := "res://data/dialogue/%s/slice.json" % language
	if not FileAccess.file_exists(path):
		path = "res://data/dialogue/en/slice.json"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.get(scene_id, [])

func play_scene(scene_id: String) -> void:
	await play(lines_for(scene_id, TranslationServer.get_locale().get_slice("_", 0)))

static func voice_path(id: String, language: String) -> String:
	return "res://assets/audio/vo/%s/%s.ogg" % [language, id]

func _process(_dt: float) -> void:
	if voice and voice.playing:
		var bus := AudioServer.get_bus_index("VO")
		mouth_amplitude.emit(active_speaker, clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(bus, 0)), 0, 1))

func _start_voice(line: Dictionary) -> float:
	if voice == null:
		if AudioServer.get_bus_index("VO") < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, "VO")
		voice = AudioStreamPlayer.new()
		voice.bus = "VO"
		add_child(voice)
	voice.stop()
	active_speaker = str(line.get("speaker", line.get("who", "")))
	var path := str(line.get("audio", voice_path(str(line.get("id", "")), TranslationServer.get_locale().get_slice("_", 0))))
	if not ResourceLoader.exists(path):
		return 0.0
	voice.stream = load(path)
	voice.volume_db = linear_to_db(float(SaveSystem.get_value("voice_volume", 0.8)))
	voice.play()
	var mb := AudioServer.get_bus_index("Music")
	if mb >= 0:
		AudioServer.set_bus_volume_db(mb, music_db - 6.0)
	return voice.stream.get_length()

func _stop_voice() -> void:
	if voice:
		voice.stop()
	mouth_amplitude.emit(active_speaker, 0.0) # explicit hook for jaw_open / portrait mouth flap
	var mb := AudioServer.get_bus_index("Music")
	if mb >= 0:
		AudioServer.set_bus_volume_db(mb, music_db)


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position = Vector2(-760, -330)
	panel.custom_minimum_size = Vector2(1520, 280)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.035, 0.025, 0.9)
	sb.border_color = GOLD * Color(1, 1, 1, 0.7)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 18
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	panel.visible = false
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	panel.add_child(h)
	var frame := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.25, 0.18, 0.08)
	fsb.border_color = GOLD
	fsb.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel", fsb)
	h.add_child(frame)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(240, 240)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(portrait)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	name_lbl = Label.new()
	name_lbl.add_theme_font_size_override("font_size", 34)
	name_lbl.add_theme_font_override("font",preload("res://assets/fonts/title.ttf"))
	name_lbl.add_theme_color_override("font_color", GOLD)
	v.add_child(name_lbl)
	text_lbl = RichTextLabel.new()
	text_lbl.bbcode_enabled = false
	text_lbl.fit_content = true
	text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_lbl.add_theme_font_size_override("normal_font_size", 30)
	text_lbl.add_theme_color_override("default_color", Color(0.95, 0.92, 0.86))
	v.add_child(text_lbl)
	advance_lbl = Label.new()
	advance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	advance_lbl.add_theme_font_size_override("font_size", 20)
	advance_lbl.add_theme_color_override("font_color", Color(0.8, 0.75, 0.6))
	v.add_child(advance_lbl)


func _unhandled_input(e: InputEvent) -> void:
	if not panel.visible:
		return
	if e.is_action_pressed("attack") or e.is_action_pressed("jump") or e.is_action_pressed("pray") \
			or (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("ui_accept"):
		_advance = true
		get_viewport().set_input_as_handled()


static func portrait_path(who: String, expr: String) -> String:
	for ex in [expr, "neutral"]:
		var p := "res://assets/characters/%s/portraits/%s.png" % [who, ex]
		if ResourceLoader.exists(p):
			return p
	return ""


func portrait_for(who: String, expr: String) -> Texture2D:
	var p := portrait_path(who, expr)
	var styled := "res://assets/ui/portraits/%s.png" % who
	if ResourceLoader.exists(styled):return load(styled)
	if p != "":
		return load(p)
	return load("res://assets/ui/portrait_silhouette.svg")


## Fallback: live bust render of the GLB in a SubViewport (only when ARTIST portraits are missing).
func _render_portrait(who: String) -> Texture2D:
	if _vp_cache.has(who):
		return _vp_cache[who]
	var glb := "res://assets/characters/%s/%s.glb" % [who, who]
	if not ResourceLoader.exists(glb):
		glb = "res://assets/characters/ual/male_ranger.glb"
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.own_world_3d = true
	vp.transparent_bg = false
	add_child(vp)
	var m: Node3D = (load(glb) as PackedScene).instantiate()
	vp.add_child(m)
	var c := Camera3D.new()
	c.position = Vector3(0, 1.62, 0.75)
	c.fov = 30
	vp.add_child(c)
	c.look_at(Vector3(0, 1.58, 0))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-25, 35, 0)
	vp.add_child(l)
	var envn := WorldEnvironment.new()
	envn.environment = Environment.new()
	envn.environment.background_mode = Environment.BG_COLOR
	envn.environment.background_color = Color(0.35, 0.25, 0.1)
	envn.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	envn.environment.ambient_light_color = Color(0.5, 0.45, 0.4)
	vp.add_child(envn)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_cache[who] = vp.get_texture()
	return _vp_cache[who]


## lines: [{who, name, text, expr}] -> awaits until the last line is dismissed.
func play(lines: Array) -> void:
	var mb := AudioServer.get_bus_index("Music")
	music_db = AudioServer.get_bus_volume_db(mb) if mb >= 0 else 0.0
	panel.visible = true
	for ln in lines:
		_stop_voice()
		portrait.texture = portrait_for(str(ln.get("speaker", ln.get("who", ""))), str(ln.get("emotion", ln.get("expr", "neutral"))))
		name_lbl.text = str(ln.get("name", ""))
		var translated := tr(str(ln.get("id", "")))
		text_lbl.text = str(ln.get("text", "")) if translated == str(ln.get("id", "")) else translated
		var voiced_duration := _start_voice(ln)
		text_lbl.visible_ratio = 0.0
		advance_lbl.text = Devices.hint("{attack} continue")
		_advance = false
		var t := 0.0
		var n := text_lbl.text.length()
		while text_lbl.visible_ratio < 1.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			text_lbl.visible_ratio = minf(1.0, t / voiced_duration) if voiced_duration > 0 else minf(1.0, t * 55.0 / maxf(1.0, n))
			if _advance:
				_advance = false
				text_lbl.visible_ratio = 1.0
		while not _advance:
			await get_tree().process_frame
		_advance = false
		Fx.sfx("ui.blip")
	_stop_voice()
	panel.visible = false
