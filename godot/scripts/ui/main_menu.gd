extends Control
## Title screen: Continue (latest save) / New game / Controls / Quit. Keyboard, pad, mouse and touch.
## Built in code so it carries no editor-only resources.

const GOLD := Color(0.86, 0.7, 0.36)
const LEVEL := "res://scenes/slice/slice_level.tscn"
const PROLOGUE := "res://scenes/church/church_level.tscn" # v0.5 prologue (church, Lent 1295)

var buttons: VBoxContainer
var info: Label
var controls: Label
var loading: Label
var display_font: Font
var _painted_title := false


func _ready() -> void:
	display_font = load("res://assets/fonts/title.ttf")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Engine.time_scale = 1.0
	get_tree().paused = false
	Game.paused = false
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.035, 0.03)
	add_child(bg)
	# v0.4: painted title key art (AI-generated with ChatGPT image generation, edited) under a dark
	# left-hand wash so the title and menu read over the sky
	if ResourceLoader.exists("res://assets/ui/title_art.png"):
		var art := TextureRect.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.texture = load("res://assets/ui/title_art.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		var wash := TextureRect.new()
		wash.set_anchors_preset(Control.PRESET_FULL_RECT)
		var wt := GradientTexture2D.new()
		var wg := Gradient.new()
		wg.set_color(0, Color(0.03, 0.02, 0.04, 0.78))
		wg.set_color(1, Color(0.03, 0.02, 0.04, 0.0))
		wg.set_offset(1, 0.62)
		wt.gradient = wg
		wt.fill_from = Vector2(0.0, 0.5)
		wt.fill_to = Vector2(1.0, 0.5)
		wash.texture = wt
		wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wash.stretch_mode = TextureRect.STRETCH_SCALE
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(wash)
		_painted_title = true
	var grad := TextureRect.new()
	grad.set_anchors_preset(Control.PRESET_FULL_RECT)
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.45, 0.3, 0.12, 0.55))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.35)
	gt.fill_to = Vector2(1.1, 1.0)
	grad.texture = gt
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if not _painted_title:
		add_child(grad)
	var ornament := TextureRect.new()
	ornament.set_anchors_preset(Control.PRESET_FULL_RECT)
	ornament.texture = load("res://assets/ui/style_frame.svg")
	ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _painted_title:
		add_child(ornament)
	var title := _label("MERCY", 150, GOLD)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-600, 120)
	title.size = Vector2(1200, 180)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _painted_title:
		title.set_anchors_preset(Control.PRESET_TOP_LEFT)
		title.position = Vector2(110, 90)
		title.size = Vector2(760, 180)
		title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.04))
		title.add_theme_constant_override("outline_size", 14)
	if TitleLogo.available():
		# v0.5: bespoke gilded logotype replaces the font title
		var logo := TitleLogo.new()
		logo.set_anchors_preset(Control.PRESET_TOP_LEFT)
		logo.size = Vector2(820, logo.height_for(820))
		logo.position = Vector2(80, 70) if _painted_title else Vector2(550, 60)
		add_child(logo)
	else:
		add_child(title)
	var sub := _label(StoryDates.prologue("menu_subtitle", "Tuscany  ·  Lent"), 32, Color(0.9, 0.85, 0.75))
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-600, 300)
	sub.size = Vector2(1200, 50)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _painted_title:
		sub.set_anchors_preset(Control.PRESET_TOP_LEFT)
		sub.position = Vector2(110, 380 if TitleLogo.available() else 270)
		sub.size = Vector2(760, 50)
		sub.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.04))
		sub.add_theme_constant_override("outline_size", 8)
	add_child(sub)
	buttons = VBoxContainer.new()
	buttons.set_anchors_preset(Control.PRESET_CENTER)
	buttons.position = Vector2(-220, -40)
	if _painted_title:
		buttons.set_anchors_preset(Control.PRESET_TOP_LEFT)
		buttons.position = Vector2(270, 470 if TitleLogo.available() else 420)
	buttons.custom_minimum_size = Vector2(440, 300)
	buttons.add_theme_constant_override("separation", 14)
	add_child(buttons)
	var latest: Dictionary = SaveSystem.latest()
	if not latest.is_empty():
		_button("Continue", _continue.bind(latest))
	_button("New game", _new_game)
	_button("Controls", _toggle_controls)
	var voiced := false
	var language := TranslationServer.get_locale().get_slice("_", 0)
	for scene in ["act1.tomas_sword", "act1.corrado_gate"]:
		for line in DialogueBox.lines_for(scene, language):
			voiced = voiced or ResourceLoader.exists(DialogueBox.voice_path(str(line.id), language))
	if voiced:
		buttons.add_child(_label("Voice volume", 22, GOLD))
		var volume := HSlider.new()
		volume.min_value = 0
		volume.max_value = 1
		volume.step = 0.01
		volume.value = float(SaveSystem.get_value("voice_volume", 0.8))
		volume.value_changed.connect(func(v): SaveSystem.set_value("voice_volume", v))
		buttons.add_child(volume)
	_button("Quit", func(): get_tree().quit())
	info = _label("", 22, Color(0.8, 0.76, 0.66))
	info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	info.position = Vector2(-700, -120)
	info.size = Vector2(1400, 40)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not latest.is_empty():
		var m: Dictionary = SaveSystem.read_doc(int(latest.slot), str(latest.kind)).get("meta", {})
		info.text = "Last save: %s  ·  %s  ·  %s" % [m.get("location", ""), m.get("chapter", ""), m.get("saved_text", "")]
	add_child(info)
	controls = _label(SliceHud.controls_text(), 24, Color(0.92, 0.88, 0.8))
	controls.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	controls.position = Vector2(-800, -330)
	controls.size = Vector2(1600, 150)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.visible = false
	add_child(controls)
	var ver := _label("Demo v0.5  ·  Godot %s" % Engine.get_version_info().string, 18, Color(0.6, 0.56, 0.5))
	ver.position = Vector2(24, 1040)
	add_child(ver)
	loading = _label("", 34, GOLD)
	loading.set_anchors_preset(Control.PRESET_CENTER)
	loading.position = Vector2(-400, 220)
	loading.size = Vector2(800, 60)
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(loading)
	(buttons.get_child(0) as Button).grab_focus()
	Music.cue("title")
	Devices.device_changed.connect(func(_d): controls.text = SliceHud.controls_text())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("autotest") or a == "newgame" or a == "bossprobe" or a == "stations" or a == "turnprobe":
			_qa_new_game.call_deferred()
			break


func _qa_new_game() -> void:
	var folder := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):folder=arg.trim_prefix("shots=")
	await get_tree().create_timer(1.0).timeout
	if folder != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join("slice_00_menu.png"))
	_new_game()

func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", display_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	return l


func _button(t: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", display_font)
	b.custom_minimum_size = Vector2(440, 60)
	b.add_theme_font_size_override("font_size", 30)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.1, 0.07, 0.05, 0.85)
	n.border_color = GOLD * Color(1, 1, 1, 0.45)
	n.set_border_width_all(1)
	var f := n.duplicate() as StyleBoxFlat
	f.bg_color = Color(0.32, 0.22, 0.1, 0.95)
	f.border_color = GOLD
	f.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", f)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_stylebox_override("pressed", f)
	b.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
	b.add_theme_color_override("font_focus_color", Color(1, 0.95, 0.8))
	b.pressed.connect(cb)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func(): Fx.sfx("ui.move"))
	buttons.add_child(b)


func _toggle_controls() -> void:
	controls.visible = not controls.visible


func _new_game() -> void:
	SaveSystem.new_game(1, "normal")
	# v0.5: a new game opens with the church prologue (pass `skipprologue` to go straight to the street)
	_go(LEVEL if OS.get_cmdline_user_args().has("skipprologue") or OS.get_cmdline_user_args().has("bossprobe") or OS.get_cmdline_user_args().has("stations") or OS.get_cmdline_user_args().has("turnprobe") else PROLOGUE)


func _continue(latest: Dictionary) -> void:
	if not SaveSystem.load_slot(int(latest.get("slot", 1)), str(latest.get("kind", "auto"))):
		SaveSystem.new_game(1, "normal")
	_go()


func _go(scene := LEVEL) -> void:
	Fx.sfx("ui.confirm")
	buttons.visible = false
	loading.text = "Santa Maria Assunta…" if scene == PROLOGUE else "Monteriggioni…"
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(scene)
