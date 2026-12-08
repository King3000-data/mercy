class_name DialogueBox
extends CanvasLayer
## Cinematic portrait dialogue (Belmont's Curse method, MERCY's own illuminated-manuscript dress):
## letterbox bars slide in; a wide dark umber panel with gilded penwork rises and un-squashes at the
## bottom; a large painted half-body portrait slides in on the speaker's side (Elias left, everyone
## else right), breathes and blinks; the speaker's name unrolls on a vermilion ribbon in small caps;
## text is revealed with punctuation pauses; a gilded mark bobs when the line can be advanced.
## Same speaker + new expression = cross-fade with a small pop. `choose()` shows illuminated choice
## plaques (Spare / Bind / Strike style). Voice-ready (vo/<lang>/<line_id>.ogg, VO bus, mouth hook).
##
## Public API kept for the slice: lines_for, play_scene, play, voice_path, portrait_path, portrait_for.

signal mouth_amplitude(speaker: String, amplitude: float)
signal line_shown(line: Dictionary)
signal line_finished(line: Dictionary)

const GOLD := MercyUI.GOLD
const CPS := 46.0                       ## characters per second, unvoiced
const PAUSES := {",": 0.11, ";": 0.2, ":": 0.2, ".": 0.32, "!": 0.32, "?": 0.32, "—": 0.18, "…": 0.4}
const LEFT_SPEAKERS := ["elias"]
const EXPR_FALLBACK := {
	"fear": ["fear", "grief", "neutral"], "anger": ["anger", "resolve", "neutral"],
	"grief": ["grief", "fear", "neutral"], "resolve": ["resolve", "anger", "neutral"],
	"prayer": ["prayer", "grief", "neutral"], "neutral": ["neutral"],
}
const BOX_W := 1060.0
const BOX_H := 206.0
const PORTRAIT_FRAC := 0.40             ## portrait height as a fraction of the viewport height (Castlevania-style bust)
const PORTRAIT_TUCK := 0.075            ## fraction of the portrait hidden behind the box's top border
const PORTRAIT_INSET := 18.0           ## portrait inset from the box's end (px, canvas units)

var root: Control
var bar_top: ColorRect
var bar_bottom: ColorRect
var panel: Control            ## the dialogue frame (kept name: QA looks for `panel.visible`)
var portrait: TextureRect     ## front portrait layer
var portrait_b: TextureRect   ## cross-fade layer
var portrait_holder: Control
var name_ribbon: NameRibbon
var name_lbl: Label
var text_lbl: RichTextLabel
var advance_lbl: Label        ## legacy field (hidden); the continue prompt is cont + cont_glyph
var cont: ContinueMark
var cont_glyph: ButtonGlyph
var choice_row: HBoxContainer
var voice: AudioStreamPlayer
var active_speaker := ""
var active_expr := ""
var side := 1.0               ## +1 portrait on the right, -1 on the left
var music_db := 0.0
var cinematic := true
var is_open := false
var typing := false
var _advance := false
var _choice := -1
var _choice_items: Array = []
var _choice_focus := 0
var _t := 0.0
var _blink_t := 3.0
var _blink_tex: Texture2D
var _open_tex: Texture2D
var _panel_base := Vector2.ZERO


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


## Seconds to hold after revealing character i (punctuation pauses; none after the final char).
static func pause_after(text: String, i: int) -> float:
	if i < 0 or i >= text.length() - 1:
		return 0.0
	var c := text[i]
	var nxt := text[i + 1]
	if PAUSES.has(c) and (nxt == " " or nxt == "\"" or nxt == "”" or nxt == "\n"):
		if c == "." and i > 0 and text[i - 1] == ".":
			return 0.0
		return PAUSES[c]
	return 0.0


## Total unvoiced reveal time for a line.
static func reveal_time(text: String) -> float:
	var t := text.length() / CPS
	for i in text.length():
		t += pause_after(text, i)
	return t


static func side_for(who: String) -> float:
	return -1.0 if who in LEFT_SPEAKERS else 1.0


# ---------------------------------------------------------------- build

func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	bar_top = ColorRect.new()
	bar_top.color = Color(0, 0, 0, 1)
	bar_top.anchor_right = 1.0
	bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_top)
	bar_bottom = ColorRect.new()
	bar_bottom.color = Color(0, 0, 0, 1)
	bar_bottom.anchor_top = 1.0
	bar_bottom.anchor_bottom = 1.0
	bar_bottom.anchor_right = 1.0
	bar_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_bottom)
	portrait_holder = Control.new()
	portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_holder.anchor_top = 1.0
	portrait_holder.anchor_bottom = 1.0
	portrait_holder.size = _portrait_size()
	portrait_holder.modulate.a = 0.0
	root.add_child(portrait_holder)
	portrait_b = _portrait_rect()
	portrait_holder.add_child(portrait_b)
	portrait = _portrait_rect()
	portrait_holder.add_child(portrait)
	panel = DialogueFrame.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.size = Vector2(BOX_W, BOX_H)
	panel.pivot_offset = Vector2(BOX_W * 0.5, BOX_H)
	panel.visible = false
	root.add_child(panel)
	text_lbl = RichTextLabel.new()
	text_lbl.bbcode_enabled = false
	text_lbl.scroll_active = false
	text_lbl.position = Vector2(58, 40)
	text_lbl.size = Vector2(BOX_W - 116, BOX_H - 72)
	text_lbl.add_theme_font_override("normal_font", MercyUI.font("body"))
	text_lbl.add_theme_font_size_override("normal_font_size", 33)
	text_lbl.add_theme_color_override("default_color", MercyUI.CREAM)
	text_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	text_lbl.add_theme_constant_override("shadow_offset_y", 2)
	text_lbl.add_theme_constant_override("line_separation", 4)
	text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(text_lbl)
	name_ribbon = NameRibbon.new()
	name_ribbon.position = Vector2(BOX_W - 420, -50)
	name_ribbon.size = Vector2(380, 62)
	panel.add_child(name_ribbon)
	name_lbl = MercyUI.label("", "sc", 36, MercyUI.CREAM, 0)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	name_lbl.add_theme_color_override("font_shadow_color", Color(0.1, 0.02, 0.0, 0.85))
	name_ribbon.add_child(name_lbl)
	cont = ContinueMark.new()
	cont.position = Vector2(BOX_W - 72, BOX_H - 50)
	cont.size = Vector2(28, 30)
	panel.add_child(cont)
	cont_glyph = ButtonGlyph.make("attack", 30)
	cont_glyph.position = Vector2(BOX_W - 128, BOX_H - 54)
	panel.add_child(cont_glyph)
	advance_lbl = Label.new()
	advance_lbl.visible = false
	panel.add_child(advance_lbl)
	choice_row = HBoxContainer.new()
	choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	choice_row.add_theme_constant_override("separation", 26)
	choice_row.position = Vector2(40, BOX_H - 100)
	choice_row.size = Vector2(BOX_W - 80, 74)
	choice_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(choice_row)
	_set_layout(1.0, true)
	root.resized.connect(func() -> void: _set_layout(side, true))


## Compact bust: a fixed share of the viewport height, so it scales with any resolution/aspect.
func _portrait_size() -> Vector2:
	var vh := root.size.y if root and root.size.y > 0 else 1080.0
	var h := vh * PORTRAIT_FRAC
	return Vector2(h * 0.8, h)


func _portrait_rect() -> TextureRect:
	var r := TextureRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Castlevania layout: the box stays centred; the speaker's bust stands on the box's top edge at the speaker's
## end (Elias left, others right), its bottom tucked behind the box border so it never covers the text.
func _layout_for(s: float) -> Dictionary:
	var vw := root.size.x if root and root.size.x > 0 else 1920.0
	var vh := root.size.y if root and root.size.y > 0 else 1080.0
	var ps := _portrait_size()
	var box_x := -BOX_W * 0.5
	var box_left := vw * 0.5 + box_x
	var box_top := vh - BOX_H - 52.0
	var por_x := (box_left + BOX_W - ps.x - PORTRAIT_INSET) if s > 0 else (box_left + PORTRAIT_INSET)
	var por_y := box_top - ps.y * (1.0 - PORTRAIT_TUCK)
	return {"box_x": box_x, "por_x": por_x, "por_y": por_y, "ribbon_x": (BOX_W - 420.0 - ps.x * 0.85) if s > 0 else (ps.x * 0.85 + 40.0)}


func _set_layout(s: float, instant := false) -> void:
	side = s
	var lay := _layout_for(s)
	_panel_base = Vector2(root.size.x * 0.5 + lay.box_x, root.size.y - BOX_H - 52.0)
	portrait.flip_h = s < 0
	portrait_b.flip_h = s < 0
	portrait_holder.size = _portrait_size()
	name_ribbon.position.x = lay.ribbon_x
	name_ribbon.from_right = s > 0
	if instant:
		panel.position = _panel_base
		portrait_holder.position = Vector2(lay.por_x, lay.por_y)
	else:
		var tw := create_tween().set_ignore_time_scale(true)
		tw.tween_property(panel, "position:x", _panel_base.x, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- open / close / speaker

func open(cine := true) -> void:
	if is_open:
		return
	is_open = true
	get_tree().call_group("mercy_huds", "set_cinematic", true)
	cinematic = cine
	panel.visible = true
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.94, 0.55)
	panel.position = _panel_base + Vector2(0, 26)
	(panel as DialogueFrame).reveal = 0.0
	var tw := create_tween().set_ignore_time_scale(true).set_parallel()
	if cinematic:
		tw.tween_property(bar_top, "offset_bottom", 92.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(bar_bottom, "offset_top", -40.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.22).set_delay(0.08)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.36).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "position:y", _panel_base.y, 0.36).set_delay(0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v): (panel as DialogueFrame).reveal = v; panel.queue_redraw(), 0.0, 1.0, 0.55).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished


func close() -> void:
	if not is_open:
		return
	is_open = false
	_clear_choices()
	var tw := create_tween().set_ignore_time_scale(true).set_parallel()
	tw.tween_property(panel, "modulate:a", 0.0, 0.2)
	tw.tween_property(panel, "scale", Vector2(0.97, 0.7), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(portrait_holder, "modulate:a", 0.0, 0.22)
	tw.tween_property(portrait_holder, "position:x", portrait_holder.position.x + side * 90.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(bar_top, "offset_bottom", 0.0, 0.34).set_delay(0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(bar_bottom, "offset_top", 0.0, 0.34).set_delay(0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	panel.visible = false
	get_tree().call_group("mercy_huds", "set_cinematic", false)
	active_speaker = ""
	active_expr = ""


## Portrait for (who, expr): slides in when the speaker changes, cross-fades + pops on a new expression.
func show_speaker(who: String, expr: String, display_name: String) -> void:
	var tex := portrait_for(who, expr)
	var s := side_for(who)
	_open_tex = tex
	_blink_tex = blink_for(who, expr)
	_blink_t = randf_range(1.6, 3.2)
	if who != active_speaker:
		var was := active_speaker
		if was != "" and portrait_holder.modulate.a > 0.01:
			var out := create_tween().set_ignore_time_scale(true).set_parallel()
			out.tween_property(portrait_holder, "modulate:a", 0.0, 0.14)
			out.tween_property(portrait_holder, "position:x", portrait_holder.position.x + side * 70.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await out.finished
		if s != side or was == "":
			_set_layout(s, was == "")
		var lay := _layout_for(s)
		portrait.texture = tex
		portrait_b.texture = null
		portrait.modulate.a = 1.0
		portrait_holder.scale = Vector2.ONE
		portrait_holder.position = Vector2(lay.por_x + s * 120.0, lay.por_y)
		var tw := create_tween().set_ignore_time_scale(true).set_parallel()
		tw.tween_property(portrait_holder, "position:x", lay.por_x, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(portrait_holder, "modulate:a", 1.0, 0.26)
		name_lbl.text = display_name
		name_ribbon.unfurl()
	elif expr != active_expr:
		portrait_b.texture = portrait.texture
		portrait_b.modulate.a = 1.0
		portrait.texture = tex
		portrait.modulate.a = 0.0
		portrait_holder.pivot_offset = Vector2(portrait_holder.size.x * 0.5, portrait_holder.size.y)
		portrait_holder.scale = Vector2(1.02, 1.02)
		var tw2 := create_tween().set_ignore_time_scale(true).set_parallel()
		tw2.tween_property(portrait, "modulate:a", 1.0, 0.2)
		tw2.tween_property(portrait_b, "modulate:a", 0.0, 0.24)
		tw2.tween_property(portrait_holder, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	active_speaker = who
	active_expr = expr


func _process(dt: float) -> void:
	_t += dt
	if voice and voice.playing:
		var bus := AudioServer.get_bus_index("VO")
		mouth_amplitude.emit(active_speaker, clampf(db_to_linear(AudioServer.get_bus_peak_volume_left_db(bus, 0)), 0, 1))
	if not is_open:
		return
	# idle life: slow breathing anchored at the bottom edge, a slight sway, and blinks
	var br := sin(_t * 1.85)
	portrait.pivot_offset = Vector2(portrait.size.x * 0.5, portrait.size.y)
	portrait.scale = Vector2(1.0 + 0.0025 * br, 1.0 + 0.0075 * br)
	portrait.rotation = deg_to_rad(0.25 * sin(_t * 0.7))
	if _blink_tex and _open_tex:
		_blink_t -= dt
		if _blink_t <= 0.0 and portrait.texture == _open_tex:
			portrait.texture = _blink_tex
			_blink_t = 0.12
		elif _blink_t <= 0.0:
			portrait.texture = _open_tex
			_blink_t = randf_range(2.6, 5.2)
	var waiting := not typing and _choice_items.is_empty() and panel.visible
	cont.visible = waiting
	cont_glyph.visible = waiting
	cont.bob = _t
	cont.queue_redraw()
	for i in _choice_items.size():
		(_choice_items[i] as ChoicePlaque).focused = i == _choice_focus


# ---------------------------------------------------------------- input

func _unhandled_input(e: InputEvent) -> void:
	if not panel or not panel.visible:
		return
	if not _choice_items.is_empty():
		if e.is_action_pressed("ui_left") or e.is_action_pressed("move_left") or e.is_action_pressed("ui_up"):
			_focus_choice(_choice_focus - 1)
		elif e.is_action_pressed("ui_right") or e.is_action_pressed("move_right") or e.is_action_pressed("ui_down"):
			_focus_choice(_choice_focus + 1)
		elif e.is_action_pressed("ui_accept") or e.is_action_pressed("jump"):
			pick(_choice_focus)
		else:
			for i in _choice_items.size():
				var a: String = (_choice_items[i] as ChoicePlaque).action
				if a != "" and InputMap.has_action(a) and e.is_action_pressed(a):
					pick(i)
					break
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("attack") or e.is_action_pressed("jump") or e.is_action_pressed("pray") \
			or (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("ui_accept"):
		advance()
		get_viewport().set_input_as_handled()


func advance() -> void:
	_advance = true
	if cont_glyph:
		cont_glyph.flash()


# ---------------------------------------------------------------- portraits

## Painted portraits live in res://assets/portraits/<who>/<expr>.png (+ <expr>_blink.png).
static func portrait_path(who: String, expr: String) -> String:
	# The illustrated set wins across ALL fallbacks before any legacy per-character render is considered,
	# so a missing expression shows the new neutral rather than an old-style portrait.
	for root in ["res://assets/portraits/%s/%s.png", "res://assets/characters/%s/portraits/%s.png"]:
		for ex in EXPR_FALLBACK.get(expr, [expr, "neutral"]):
			var p: String = root % [who, ex]
			if ResourceLoader.exists(p):
				return p
	return ""


static func blink_path(who: String, expr: String) -> String:
	var p := portrait_path(who, expr)
	if p == "":
		return ""
	var b := p.get_basename() + "_blink.png"
	return b if ResourceLoader.exists(b) else ""


func blink_for(who: String, expr: String) -> Texture2D:
	var p := blink_path(who, expr)
	return _res(p) if p != "" else null


func portrait_for(who: String, expr: String) -> Texture2D:
	var p := portrait_path(who, expr)
	if p != "":
		return _res(p)
	var styled := "res://assets/ui/portraits/%s.png" % who
	if ResourceLoader.exists(styled):
		return load(styled)
	return load("res://assets/ui/portrait_silhouette.svg")


# ---------------------------------------------------------------- voice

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
	voice.stream = _res(path)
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


# ---------------------------------------------------------------- flow

## lines: [{speaker|who, name, text, emotion|expr, id}] -> awaits until the last line is dismissed.
# v0.3 perf: every line used to load its voice clip (and new portraits) synchronously on the frame
# it appeared (40-50 ms hitches per line). A scene now requests all of its voice clips, portraits
# and blink frames on worker threads when it opens; lines pick the finished resources up.
var _prefetch := {}   # path -> Resource (held for the scene) or true while pending

func prefetch(lines: Array) -> void:
	var locale := TranslationServer.get_locale().get_slice("_", 0)
	for ln in lines:
		if not (ln is Dictionary):
			continue
		var who := str(ln.get("speaker", ln.get("who", "")))
		var expr := str(ln.get("emotion", ln.get("expr", "neutral")))
		var paths := [str(ln.get("audio", voice_path(str(ln.get("id", "")), locale))), portrait_path(who, expr), blink_path(who, expr)]
		for p in paths:
			if p == "" or _prefetch.has(p) or not ResourceLoader.exists(p) or ResourceLoader.has_cached(p):
				continue
			if ResourceLoader.load_threaded_request(p, "", false) == OK:
				_prefetch[p] = true


func _res(p: String) -> Resource:
	var held = _prefetch.get(p, null)
	if held is Resource:
		return held
	if held != null:
		var r := ResourceLoader.load_threaded_get(p)   # finished: free; still loading: waits only for the remainder
		_prefetch[p] = r
		return r
	return load(p)


func play(lines: Array, cine := true) -> void:
	prefetch(lines)
	var mb := AudioServer.get_bus_index("Music")
	music_db = AudioServer.get_bus_volume_db(mb) if mb >= 0 else 0.0
	if lines.is_empty():
		return
	var first: Dictionary = lines[0]
	_set_layout(side_for(str(first.get("speaker", first.get("who", "")))), true)
	await open(cine)
	for ln in lines:
		await say(ln)
		await _wait_advance()
		line_finished.emit(ln)
		Fx.sfx("ui.blip")
	_stop_voice()
	await close()
	for p in _prefetch.keys():
		if not (_prefetch[p] is Resource):
			ResourceLoader.load_threaded_get(p)   # collect, so no request is left dangling
	_prefetch.clear()


## Shows one line (portrait, name, typewriter). Returns when the text is fully revealed.
func say(ln: Dictionary) -> void:
	_stop_voice()
	var who := str(ln.get("speaker", ln.get("who", "")))
	var expr := str(ln.get("emotion", ln.get("expr", "neutral")))
	await show_speaker(who, expr, str(ln.get("name", "")))
	var translated := tr(str(ln.get("id", "")))
	var text := str(ln.get("text", "")) if translated == str(ln.get("id", "")) else translated
	text_lbl.text = text
	text_lbl.visible_characters = 0
	line_shown.emit(ln)
	var voiced := _start_voice(ln)
	_advance = false
	typing = true
	var n := text.length()
	if voiced > 0.0:
		var t := 0.0
		while t < voiced and not _advance:
			await get_tree().process_frame
			t += get_process_delta_time()
			text_lbl.visible_characters = int(n * minf(1.0, t / voiced))
	else:
		var i := 0
		var acc := 0.0
		var hold := 0.0
		while i < n and not _advance:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			if hold > 0.0:
				hold -= dt
				continue
			acc += dt * CPS
			while acc >= 1.0 and i < n:
				acc -= 1.0
				i += 1
				var p := pause_after(text, i - 1)
				if p > 0.0:
					hold = p
					acc = 0.0
					break
			text_lbl.visible_characters = i
	text_lbl.visible_characters = -1
	_advance = false
	typing = false


func _wait_advance() -> void:
	while not _advance:
		await get_tree().process_frame
	_advance = false


# ---------------------------------------------------------------- choices

## Illuminated choice plaques; awaits a pick and returns its index.
## options: [{text, action?, tone? ("mercy"|"bind"|"strike")}]. A plaque's action also picks it.
func choose(options: Array, prompt_line := {}) -> int:
	if not is_open:
		await open(false)
	if not prompt_line.is_empty():
		await say(prompt_line)
	_clear_choices()
	_choice = -1
	text_lbl.size.y = BOX_H - 124
	for i in options.size():
		var o: Dictionary = options[i]
		var p := ChoicePlaque.new()
		p.text = str(o.get("text", ""))
		p.action = str(o.get("action", ""))
		p.tone = str(o.get("tone", ""))
		p.custom_minimum_size = Vector2(270, 66)
		p.modulate.a = 0.0
		choice_row.add_child(p)
		if p.action != "":
			var g := ButtonGlyph.make(p.action, 30)
			g.position = Vector2(14, 16)
			p.add_child(g)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(func(event):
			if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
				pick(i)
				p.accept_event())
		_choice_items.append(p)
		var tw := create_tween().set_ignore_time_scale(true)
		tw.tween_interval(0.07 * i)
		tw.tween_property(p, "modulate:a", 1.0, 0.22)
	_focus_choice(0)
	while _choice < 0:
		await get_tree().process_frame
	var picked := _choice
	(_choice_items[picked] as ChoicePlaque).press_t = 1.0
	Fx.sfx("ui.blip")
	await get_tree().create_timer(0.2, true, false, true).timeout
	_clear_choices()
	text_lbl.size.y = BOX_H - 72
	return picked


func pick(i: int) -> void:
	if i >= 0 and i < _choice_items.size():
		_choice = i


func _focus_choice(i: int) -> void:
	if _choice_items.is_empty():
		return
	_choice_focus = wrapi(i, 0, _choice_items.size())


func _clear_choices() -> void:
	for c in _choice_items:
		if is_instance_valid(c):
			c.queue_free()
	_choice_items.clear()


# ================================================================= drawn pieces

class DialogueFrame:
	extends Control
	## Dark umber panel, worn edge, gilded double rule drawn on from the centre, penwork corners, clasp.
	var reveal := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(6, 10), r.size), Color(0, 0, 0, 0.35))
		var pts := PackedVector2Array()
		var rng := RandomNumberGenerator.new()
		rng.seed = 1300
		var n := 26
		for i in n + 1:
			pts.append(Vector2(r.size.x * i / n, rng.randf_range(-1.5, 1.5)))
		for i in range(1, 6):
			pts.append(Vector2(r.size.x + rng.randf_range(-1.5, 1.0), r.size.y * i / 6.0))
		for i in range(n, -1, -1):
			pts.append(Vector2(r.size.x * i / n, r.size.y + rng.randf_range(-1.5, 1.5)))
		for i in range(5, 0, -1):
			pts.append(Vector2(rng.randf_range(-1.0, 1.5), r.size.y * i / 6.0))
		MercyUI.fill_polygon(self, pts, Color(0.07, 0.048, 0.034, 0.94))
		MercyUI.vgrad(self, Rect2(4, 4, r.size.x - 8, r.size.y * 0.55), Color(0.26, 0.17, 0.10, 0.5), Color(0.10, 0.07, 0.05, 0.0))
		MercyUI.vgrad(self, Rect2(4, r.size.y * 0.6, r.size.x - 8, r.size.y * 0.4 - 4), Color(0, 0, 0, 0), Color(0, 0, 0, 0.35))
		MercyUI.speckle(self, r.grow(-8), 160, Color(0.45, 0.32, 0.2, 0.10), 11, Vector2(1, 6))
		MercyUI.speckle(self, r.grow(-8), 90, Color(0, 0, 0, 0.18), 23, Vector2(2, 9))
		var k := clampf(reveal, 0.0, 1.0)
		var inset := 9.0
		var a := Vector2(inset, inset)
		var b := Vector2(r.size.x - inset, inset)
		var c := Vector2(r.size.x - inset, r.size.y - inset)
		var d := Vector2(inset, r.size.y - inset)
		var mt := (a + b) * 0.5
		var mb := (c + d) * 0.5
		MercyUI.rule(self, mt.lerp(a, k), mt.lerp(b, k), 2.0)
		MercyUI.rule(self, mb.lerp(d, k), mb.lerp(c, k), 2.0)
		if k > 0.5:
			var kv := (k - 0.5) * 2.0
			MercyUI.rule(self, a, a.lerp(d, kv), 2.0)
			MercyUI.rule(self, b, b.lerp(c, kv), 2.0)
		draw_rect(Rect2(Vector2(inset + 6, inset + 6), r.size - Vector2(inset + 6, inset + 6) * 2), Color(MercyUI.GOLD, 0.22 * k), false, 1.0)
		var s := 0.9 * MercyUI.ease_out_cubic(k)
		if s > 0.02:
			MercyUI.corner(self, Vector2(-6, -6), s, 1, 1)
			MercyUI.corner(self, Vector2(r.size.x + 6, r.size.y + 6), s * 0.85, -1, -1)
			MercyUI.corner(self, Vector2(r.size.x + 6, -6), s * 0.55, -1, 1)
			MercyUI.corner(self, Vector2(-6, r.size.y + 6), s * 0.55, 1, -1)
		if k > 0.05:
			MercyUI.clasp(self, Vector2(r.size.x * 0.5, r.size.y - inset), 90.0 * k)


class NameRibbon:
	extends Control
	## Vermilion ribbon carrying the speaker's name; unrolls from the portrait side.
	var amount := 1.0
	var from_right := true
	var _tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func unfurl() -> void:
		if _tw:
			_tw.kill()
		amount = 0.0
		queue_redraw()
		for c in get_children():
			(c as CanvasItem).modulate.a = 0.0
		_tw = create_tween().set_ignore_time_scale(true).set_parallel()
		_tw.tween_method(func(v): amount = v; queue_redraw(), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for c in get_children():
			_tw.tween_property(c, "modulate:a", 1.0, 0.22).set_delay(0.24)

	func _draw() -> void:
		var r := Rect2(Vector2(24, 8), size - Vector2(48, 16))
		var a := MercyUI.ease_out_cubic(amount)
		var w := r.size.x * a
		var rr := Rect2(Vector2(r.end.x - w if from_right else r.position.x, r.position.y), Vector2(w, r.size.y))
		if w < 2.0:
			return
		MercyUI.ribbon(self, rr, MercyUI.VERMILION.darkened(0.12), 1.0, 22.0 * a)
		if a < 0.98:
			var x := rr.position.x if from_right else rr.end.x
			draw_rect(Rect2(x - 7, r.position.y - 4, 14, r.size.y + 8), MercyUI.GOLD_DEEP)
			draw_rect(Rect2(x - 5, r.position.y - 3, 10, r.size.y + 6), MercyUI.VERM_DK)
			draw_rect(Rect2(x - 5, r.position.y - 3, 3, r.size.y + 6), Color(MercyUI.VERM_HI, 0.6))


class ContinueMark:
	extends Control
	## Gilded downward mark that bobs while waiting for the player.
	var bob := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := 5.0 * absf(sin(bob * 3.4))
		var c := Vector2(size.x * 0.5, size.y * 0.5 + y - 3)
		var tri := PackedVector2Array([c + Vector2(-10, -6), c + Vector2(10, -6), c + Vector2(0, 8)])
		MercyUI.fill_polygon(self, MercyUI._grow(tri, 2.0), MercyUI.GOLD_DEEP)
		MercyUI.fill_polygon(self, tri, MercyUI.GOLD.lerp(MercyUI.GOLD_HI, 0.5 + 0.5 * sin(bob * 3.4)))
		draw_circle(c + Vector2(0, -12), 2.5, MercyUI.GOLD)


class ChoicePlaque:
	extends Control
	## Illuminated choice plaque: mercy = ultramarine, bind = umber, strike = vermilion.
	var text := ""
	var action := ""
	var tone := ""
	var focused := false
	var press_t := 0.0
	var _f := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_f = move_toward(_f, 1.0 if focused else 0.0, dt * 6.0)
		press_t = maxf(0.0, press_t - dt * 4.0)
		queue_redraw()

	func _draw() -> void:
		var body: Color = {"mercy": MercyUI.ULTRA, "strike": MercyUI.VERM_DK, "bind": Color("4a3420")}.get(tone, Color("2c1f15"))
		var lift := -4.0 * _f + 3.0 * press_t
		var r := Rect2(Vector2(0, lift), size)
		draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.45))
		MercyUI.vgrad(self, r, body.lightened(0.15 + 0.15 * _f), body.darkened(0.35))
		draw_rect(r, MercyUI.GOLD_DEEP, false, 3.0)
		draw_rect(r.grow(-3), MercyUI.GOLD.lerp(MercyUI.GOLD_HI, _f), false, 1.5 + _f)
		if _f > 0.01:
			draw_rect(r.grow(4), Color(MercyUI.GOLD_HI, 0.35 * _f), false, 2.0)
			MercyUI.lozenge(self, Vector2(r.get_center().x, r.position.y - 1), 8, 6, MercyUI.GOLD_HI)
		var f := MercyUI.font("sc")
		var fs := 30
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := r.position.x + (r.size.x - tw) * 0.5 + (20.0 if action != "" else 0.0)
		draw_string(f, Vector2(x, r.get_center().y + 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, MercyUI.CREAM.lerp(Color.WHITE, press_t))
