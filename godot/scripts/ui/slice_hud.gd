class_name SliceHud
extends CanvasLayer
## In-game HUD built in code (no editor-only bits): health, stamina, holy water, soul meter + holy aid,
## boss bar, toasts, cards (EXPULSUS etc.), prompts (device-adaptive via Devices.hint), pause menu,
## death screen, cut-aways and an F3 performance overlay.

const GOLD := Color(0.86, 0.7, 0.36)
const INK := Color(0.06, 0.04, 0.03, 0.82)

var level: Node
var hp_box: ProgressBar
var stam: ProgressBar
var flask_lbl: Label
var soul_bar: ProgressBar
var aid_lbl: Label
var boss_root: Control
var boss_bar: ProgressBar
var boss_name: Label
var toast_lbl: Label
var toast_t := 0.0
var prompt_lbl: Label
var card_root: Control
var card_title: Label
var card_sub: Label
var black: ColorRect
var pause_root: Control
var perf_lbl: Label
var hint_lbl: Label
var font: Font
var vitals: ManuscriptVitals
var area_banner: AreaBanner
var mercy_choices: MercyChoicePrompt
var prompt_row: PromptRow
var _prompt_seen := ""
var tutorial: TutorialPlaque



func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("mercy_huds")


func _ready() -> void:
	font = MercyUI.font("sc_medium")
	if font == null:
		var serif := SystemFont.new()
		serif.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "DejaVu Serif"])
		font = serif
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# top-left: vitals panel
	var panel := PanelContainer.new()
	panel.position = Vector2(28, 24)
	panel.add_theme_stylebox_override("panel", _box(INK, GOLD * Color(1, 1, 1, 0.5)))
	root.add_child(panel)
	# Round 2: the visible vitals are the illuminated plate; the legacy bars stay as data holders.
	panel.visible = false
	vitals = ManuscriptVitals.new()
	vitals.name = "ManuscriptVitals"
	vitals.position = Vector2(22, 18)
	vitals.font = font
	root.add_child(vitals)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	hp_box = _bar(Color(0.57, 0.12, 0.09), Vector2(240, 16))
	v.add_child(hp_box)
	stam = _bar(Color(0.78, 0.72, 0.5), Vector2(240, 8))
	v.add_child(stam)
	var row := HBoxContainer.new()
	v.add_child(row)
	flask_lbl = _label("", 20, Color(0.75, 0.88, 1.0))
	row.add_child(flask_lbl)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(18, 0)
	row.add_child(sp)
	aid_lbl = _label("", 18, GOLD)
	row.add_child(aid_lbl)
	var soul_row := HBoxContainer.new()
	v.add_child(soul_row)
	soul_row.visible = false # Soul is not a second combat scoreboard.
	soul_row.add_child(_label("Soul ", 16, Color(0.85, 0.82, 0.75)))
	soul_bar = _bar(GOLD, Vector2(190, 10))
	soul_bar.min_value = -1.0
	soul_bar.max_value = 1.0
	soul_row.add_child(soul_bar)
	# boss bar
	boss_root = VBoxContainer.new()
	# TOWN-V06 (Jared: "prompt/caption/boss bar overlapping the action"): fighters live in the lower half
	# of the side-on frame; the boss bar sits in the top band right of the vitals panel
	boss_root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_root.position = Vector2(-300, 30)
	boss_root.custom_minimum_size = Vector2(840, 60)
	boss_root.visible = false
	root.add_child(boss_root)
	boss_name = _label("", 26, Color(0.95, 0.88, 0.75))
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_root.add_child(boss_name)
	boss_bar = _bar(Color(0.62, 0.1, 0.08), Vector2(840, 14))
	boss_bar.max_value = 1.0
	boss_root.add_child(boss_bar)
	# toast
	toast_lbl = _label("", 28, Color(0.96, 0.92, 0.84))
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_lbl.position = Vector2(-700, 120)
	toast_lbl.size = Vector2(1400, 80)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(toast_lbl)
	prompt_lbl = _label("", 24, GOLD)
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	prompt_lbl.position = Vector2(-500, 196)   # TOWN-V06: sky band, under the toast, never over Elias
	prompt_lbl.size = Vector2(1000, 40)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(prompt_lbl)
	hint_lbl = _label("", 22, Color(0.9, 0.86, 0.78, 0.9))
	hint_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hint_lbl.position = Vector2(-600, 236)
	hint_lbl.size = Vector2(1200, 40)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint_lbl)
	# card
	card_root = VBoxContainer.new()
	card_root.set_anchors_preset(Control.PRESET_CENTER)
	card_root.position = Vector2(-700, -120)
	card_root.custom_minimum_size = Vector2(1400, 200)
	card_root.modulate.a = 0.0
	card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card_root)
	card_title = _label("", 84, GOLD)
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_root.add_child(card_title)
	card_sub = _label("", 26, Color(0.92, 0.88, 0.8))
	card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_root.add_child(card_sub)
	black = ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	root.move_child(card_root, -1)
	perf_lbl = _label("", 18, Color(0.6, 1.0, 0.6))
	perf_lbl.position = Vector2(28, 1010)
	perf_lbl.visible = OS.is_debug_build() and false
	root.add_child(perf_lbl)
	area_banner = AreaBanner.new()
	root.add_child(area_banner)
	area_banner.anchor_left = 0.5
	area_banner.anchor_right = 0.5
	area_banner.position = Vector2(380, 115)
	mercy_choices = MercyChoicePrompt.new()
	root.add_child(mercy_choices)
	mercy_choices.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	mercy_choices.position = Vector2(500, 900)
	mercy_choices.size = Vector2(920, 70)
	prompt_row = PromptRow.new()
	root.add_child(prompt_row)
	prompt_row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_row.position = Vector2(380, 840)
	prompt_row.size = Vector2(1160, 50)
	prompt_lbl.visible = false # Kept as a compatibility sink for style_fork's direct assignment.
	tutorial = TutorialPlaque.new()
	root.add_child(tutorial)
	tutorial.position = Vector2(410, 740)
	tutorial.size = Vector2(1100, 90)
	_build_pause(root)
	Game.toast.connect(_on_toast)


func bind(lvl: Node) -> void:
	level = lvl


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _bar(c: Color, sz: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = sz
	b.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = c
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	b.add_theme_stylebox_override("fill", fg)
	b.add_theme_stylebox_override("background", bg)
	return b


func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	if font:
		l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _process(delta: float) -> void:
	if prompt_row and prompt_lbl.text != _prompt_seen:
		_prompt_seen = prompt_lbl.text
		prompt_row.set_text(_prompt_seen)
	if level == null or level.player == null:
		return
	var p: Player = level.player
	hp_box.max_value = p.max_hp
	hp_box.value = p.hp
	stam.value = p.stamina
	flask_lbl.text = "Holy water  " + "◆".repeat(p.flasks) + "◇".repeat(maxi(0, p.max_flasks - p.flasks))
	soul_bar.value = StoryState.meter()
	if vitals:
		vitals.bind_health_source(p)
		vitals.set_values(p.hp, p.max_hp, stam.ratio, p.flasks, p.max_flasks)
	aid_lbl.text = ""
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.4:
			toast_lbl.modulate.a = maxf(0.0, toast_t / 0.4)
	if Input.is_physical_key_pressed(KEY_F3) and not get_meta("f3", false):
		perf_lbl.visible = not perf_lbl.visible
	set_meta("f3", Input.is_physical_key_pressed(KEY_F3))
	if perf_lbl.visible:
		perf_lbl.text = "FPS %d   frame %.2f ms   draw calls %d   prims %dk" % [Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]


func _on_toast(text: String, seconds: float) -> void:
	if "[" in text or "{" in text:
		tutorial.present(text, seconds)
		return
	toast_lbl.text = text
	toast_lbl.modulate.a = 1.0
	toast_t = seconds


func prompt(t: String) -> void:
	prompt_lbl.text = t


var _demon_hint := false

func mercy_hint(on: bool, demon := false) -> void:
	mercy_choices.present(on and not demon)
	# v0.2c: no raw keyboard text over the sky; the banish hint uses the styled glyph plaque
	hint_lbl.text = ""
	var want := demon
	if want and not _demon_hint:
		tutorial.present("Hold {pray} beside it  ·  or {holy_water}", 4.0)
	_demon_hint = want


## Hook for world triggers; caller supplies the real area boundary.
func set_cinematic(on: bool) -> void:
	vitals.visible = not on
	toast_lbl.visible = not on
	prompt_row.visible = not on
	if on:
		tutorial.hide()
		mercy_choices.hide()


func show_area(title: String, subtitle := "", seconds := 2.6) -> void:
	area_banner.show_area(title, subtitle, seconds)


func show_boss(n: String, sub: String) -> void:
	boss_root.visible = true
	boss_name.text = "%s  ·  %s" % [n, sub]
	boss_bar.value = 1.0


func boss_hp(f: float) -> void:
	boss_bar.value = f


func hide_boss() -> void:
	boss_root.visible = false


func card(title: String, sub: String, hold := 2.2) -> void:
	card_title.text = title
	card_sub.text = sub
	var tw := create_tween()
	tw.tween_property(card_root, "modulate:a", 1.0, 0.35)
	tw.tween_interval(hold)
	tw.tween_property(card_root, "modulate:a", 0.0, 0.6)


func title_card(title: String, sub: String, hold: float, keep_black := false) -> void:
	card_title.add_theme_font_size_override("font_size", 46)
	card_title.text = title
	card_sub.text = sub
	black.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(card_root, "modulate:a", 1.0, 0.8)
	tw.tween_interval(hold)
	tw.tween_property(card_root, "modulate:a", 0.0, 0.8)
	if not keep_black:
		tw.tween_property(black, "color:a", 0.0, 0.8)
	await tw.finished
	card_title.add_theme_font_size_override("font_size", 84)
	if not keep_black and title.begins_with("Monteriggioni"):
		show_area("Monteriggioni", "Castle of the Commune of Siena")


func cutaway(t: float) -> void:
	var tw := create_tween()
	tw.tween_property(black, "color:a", 1.0, t)
	await tw.finished


func cutaway_end(t: float) -> void:
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.0, t)
	await tw.finished


## v0.5 end card: the gilded MERCY logotype over black, then a line of text under it.
func end_card(title: String, sub: String, hold: float) -> void:
	black.color.a = 1.0
	var box := Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.get_parent().add_child(box)
	var vp := get_viewport().get_visible_rect().size
	if TitleLogo.available():
		var logo := TitleLogo.new()
		logo.fade_s = 2.4
		var w := minf(vp.x * 0.52, 1000.0)
		logo.size = Vector2(w, logo.height_for(w))
		logo.position = Vector2((vp.x - w) * 0.5, vp.y * 0.16)
		box.add_child(logo)
	var t := _label(title, 40, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(0, vp.y * 0.58)
	t.size = Vector2(vp.x, 60)
	box.add_child(t)
	var s := _label(sub, 26, Color(0.92, 0.88, 0.8))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.position = Vector2(vp.x * 0.15, vp.y * 0.58 + 70)
	s.size = Vector2(vp.x * 0.7, 120)
	box.add_child(s)
	t.modulate.a = 0.0
	s.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(t, "modulate:a", 1.0, 0.9)
	tw.parallel().tween_property(s, "modulate:a", 1.0, 1.2).set_delay(0.4)
	tw.tween_interval(hold)
	tw.tween_property(box, "modulate:a", 0.0, 1.0)
	await tw.finished
	box.queue_free()


func death_screen() -> void:
	card_title.text = "Elias has fallen"
	card_sub.text = "He wakes at the last wayside cross."
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.85, 0.8)
	tw.parallel().tween_property(card_root, "modulate:a", 1.0, 0.8)
	tw.tween_interval(1.8)
	tw.tween_property(card_root, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(black, "color:a", 0.0, 0.8)
	await tw.finished


# ---------------------------------------------------------------- pause

func _build_pause(root: Control) -> void:
	var menu := ManuscriptMenu.new()
	pause_root = menu
	root.add_child(menu)
	menu.resume_requested.connect(func(): Game.set_paused(false))
	menu.title_requested.connect(_quit_title)


func toggle_pause() -> void:
	if pause_root.visible:
		(pause_root as ManuscriptMenu).dismiss()
	else:
		Game.set_paused(true)
		(pause_root as ManuscriptMenu).present(level)


func _show_controls() -> void:
	(pause_root as ManuscriptMenu).select_tab(5)


static func controls_text() -> String:
	return Devices.hint("{move} move   {jump} jump   {attack} strike (chain)   {heavy} heavy / hold deliberate Strike\n{guard} buckler block (just before a hit: deflect; red flash = roll)   {roll} roll / backdash\n{holy_water} holy water   hold {pray} pray (crosses, spare, banish)   hold {interact} Bind (cord)   {pause} pause")


func _quit_title() -> void:
	Game.set_paused(false)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
