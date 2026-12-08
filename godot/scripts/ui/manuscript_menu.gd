class_name ManuscriptMenu
extends Control
## Live pause folio. History and fiction never share a page. Map derives from the level layout,
## inventory from the save, player marker from the rail position. No invented unlocks or soul score.
signal resume_requested
signal title_requested
const TABS := ["Map", "Equipment", "Relics", "Real History", "Lore", "System"]
var current_tab := 0
var level: Node
var tabs: HBoxContainer
var page: Control
var heading: Label
var footer: PromptRow
var _transition: Tween
var _open_tween: Tween
var _layout: Dictionary = {}

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout = JSON.parse_string(FileAccess.get_file_as_string("res://assets/environment/monteriggioni_1300_layout.json"))
	tabs = HBoxContainer.new()
	tabs.position = Vector2(160, 63)
	tabs.size = Vector2(1600, 66)
	tabs.add_theme_constant_override("separation", 10)
	add_child(tabs)
	for i in TABS.size():
		var b := make_button(TABS[i], Vector2(252, 62))
		b.pressed.connect(select_tab.bind(i))
		tabs.add_child(b)
	heading = MercyUI.label("Monteriggioni", "display", 54, MercyUI.GOLD_HI)
	heading.position = Vector2(460, 155)
	heading.size = Vector2(1000, 80)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(heading)
	page = Control.new()
	page.position = Vector2(160, 280)
	page.size = Vector2(1600, 640)
	add_child(page)
	footer = PromptRow.new()
	footer.position = Vector2(220, 975)
	footer.size = Vector2(1480, 48)
	footer.font_size = 25
	add_child(footer)
	footer.set_text("{guard} / {holy_water} tabs     {jump} select     {pause} return", false)
	visible = false

func present(p_level: Node = null) -> void:
	level = p_level
	visible = true
	modulate.a = 0.0
	if _open_tween:
		_open_tween.kill()
	_open_tween = create_tween().set_ignore_time_scale(true)
	_open_tween.tween_property(self, "modulate:a", 1.0, 0.24)
	select_tab(current_tab)
	(tabs.get_child(current_tab) as Button).grab_focus()

func dismiss() -> void:
	if _open_tween:
		_open_tween.kill()
	_open_tween = create_tween().set_ignore_time_scale(true)
	_open_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	await _open_tween.finished
	visible = false
	resume_requested.emit()

func select_tab(index: int) -> void:
	current_tab = wrapi(index, 0, TABS.size())
	if _transition:
		_transition.kill()
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()
	for i in tabs.get_child_count():
		(tabs.get_child(i) as Button).modulate = Color.WHITE if i == current_tab else Color(0.7, 0.66, 0.57)
	(tabs.get_child(current_tab) as Button).grab_focus()
	heading.text = "Monteriggioni" if current_tab == 0 else TABS[current_tab]
	match current_tab:
		0: _map_page()
		1: _equipment_page()
		2: _relics_page()
		3: _history_page()
		4: _lore_page()
		5: _system_page()
	page.modulate.a = 0.0
	page.position.x = 188
	_transition = create_tween().set_ignore_time_scale(true).set_parallel()
	_transition.tween_property(page, "modulate:a", 1.0, 0.24)
	_transition.tween_property(page, "position:x", 160.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("guard"):
		select_tab(current_tab - 1)
	elif e.is_action_pressed("holy_water"):
		select_tab(current_tab + 1)
	else:
		return
	get_viewport().set_input_as_handled()

static func make_button(text: String, minimum := Vector2(380, 58)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = minimum
	b.add_theme_font_override("font", MercyUI.font("sc_medium"))
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", MercyUI.CREAM)
	for pair in [["normal", Color("211c1a")], ["hover", Color("473529")], ["focus", Color("283756")], ["pressed", Color("76251c")]]:
		var box := StyleBoxFlat.new()
		box.bg_color = pair[1]
		box.border_color = MercyUI.GOLD if pair[0] != "normal" else MercyUI.GOLD_DK
		box.set_border_width_all(1 if pair[0] == "normal" else 2)
		box.content_margin_left = 18
		box.content_margin_right = 18
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		b.add_theme_stylebox_override(pair[0], box)
	b.button_down.connect(func(): b.modulate = Color(1.35, 1.18, 0.8))
	b.button_up.connect(func(): b.modulate = Color.WHITE)
	return b

func _text(text: String, pos: Vector2, width := 680.0, fs := 30, kind := "body", col := MercyUI.CREAM) -> Label:
	var l := MercyUI.label(text, kind, fs, col)
	l.position = pos
	l.size = Vector2(width, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(l)
	return l

func _portrait(who: String, pos: Vector2, dimensions: Vector2) -> void:
	var path := DialogueBox.portrait_path(who, "neutral")
	if path == "":
		return
	var im := TextureRect.new()
	im.texture = load(path)
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	im.position = pos
	im.size = dimensions
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(im)

func _map_page() -> void:
	var map := MapLeaf.new()
	map.layout = _layout
	map.size = Vector2(1110, 605)
	if level and level.get("player"):
		map.player_position = level.player.global_position
	page.add_child(map)
	_text("The castle and its ways", Vector2(1140, 16), 400, 32, "sc")
	_text("Monteriggioni\nCommune of Siena", Vector2(1140, 90), 380, 28, "italic")
	_text("Gold · Main route\nBlue · Castle wall\nCross · Santa Maria\nVermilion · Your position", Vector2(1140, 235), 410, 28)
	_text("Schematic plan from the level survey.\nNot a medieval map.", Vector2(1140, 480), 410, 23, "italic", MercyUI.PARCH_DK)

func _equipment_page() -> void:
	_portrait("elias", Vector2(70, -10), Vector2(490, 650))
	_text("Elias · Armed pilgrim", Vector2(650, 24), 780, 44, "sc")
	var prog: Dictionary = SaveSystem.state.get("progression", {})
	var weapons: Array = prog.get("weapons", ["staff"])
	_text("Arms carried", Vector2(650, 120), 700, 30, "sc", MercyUI.GOLD)
	_text("\n".join(PackedStringArray(weapons)).capitalize(), Vector2(650, 175), 700, 38)
	_text("Holy water", Vector2(650, 310), 700, 30, "sc", MercyUI.GOLD)
	var count: int = int(level.player.flasks) if level and level.get("player") else int(prog.get("stats", {}).get("max_flasks", 3))
	_text("◆ ".repeat(count).strip_edges(), Vector2(650, 360), 700, 34)
	_text("Weapons are granted by the story in this slice.\nEquipment changes are not yet available here.", Vector2(650, 480), 770, 27, "italic")

func _relics_page() -> void:
	_text("The pilgrim's keeping", Vector2(150, 35), 1180, 50, "display", MercyUI.GOLD_HI)
	_text("No relics have been entrusted to Elias in this slice.", Vector2(150, 150), 1180, 34)
	_text("Prayer and sacramentals are not charms. Their help is sought from God, not from an object or a number.", Vector2(150, 260), 1120, 32, "italic")
	_text("Virtue is shown by what Elias does.\nThe journal does not score his soul.", Vector2(150, 410), 1120, 30)

func _history_page() -> void:
	_text("Historia · Real History", Vector2(70, 20), 1400, 44, "display", MercyUI.VERMILION)
	_text("Historical notes, separate from the game's fiction.", Vector2(70, 90), 1400, 26, "italic", MercyUI.INK)
	var unlocked: Array = SaveSystem.state.get("progression", {}).get("codex", [])
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(65, 160)
	scroll.size = Vector2(1470, 425)
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 24)
	scroll.add_child(list)
	var count := 0
	for entry in _layout.get("history_collectibles", []):
		var id: String = str(entry.id)
		if not ("history:" + id in unlocked or "real_history:" + id in unlocked or id in unlocked):
			continue
		count += 1
		var l := MercyUI.label(str(entry.title), "body", 32, MercyUI.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 1370
		list.add_child(l)
		var status: String = str(entry.get("status", "U"))
		var note := "Historical note" if status == "S" else "Reconstruction / uncertainty: this placement or detail is not securely documented."
		var source := MercyUI.label(note + "\nResearch register: MERCY design 19, History codex and collectibles.", "italic", 23, Color("64472e"))
		source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(source)
	if count == 0:
		var empty := MercyUI.label("No historical notes collected yet.\nRead the inscriptions and objects in the castle to open these pages.", "body", 34, MercyUI.INK)
		list.add_child(empty)

func _lore_page() -> void:
	_text("Fabula · The story of MERCY", Vector2(70, 20), 1400, 48, "display", MercyUI.GOLD)
	_text("These events and characters belong to the game's fiction.", Vector2(70, 100), 1370, 28, "italic")
	_text("The armed pilgrim", Vector2(70, 200), 900, 37, "sc", MercyUI.GOLD_HI)
	_text("1295: a boy with a pilgrim's staff keeps vigil with his father and sister. Five years later he comes home with his father's sword, and the road leads to Rome.", Vector2(70, 265), 950, 33)
	var codex: Array = SaveSystem.state.get("progression", {}).get("codex", [])
	if "lore:larva_banished" in codex:
		_text("The larva was driven out, not killed. A demon is a fallen spirit; victory over a manifestation is not its annihilation.", Vector2(70, 435), 950, 31)
	_portrait("tomas", Vector2(1080, 20), Vector2(420, 580))

func _system_page() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(120, 25)
	v.add_theme_constant_override("separation", 22)
	page.add_child(v)
	var resume := make_button("Return to the road", Vector2(570, 62))
	resume.pressed.connect(dismiss)
	v.add_child(resume)
	for bus_name in ["Master", "Music", "SFX"]:
		var bus := AudioServer.get_bus_index(bus_name)
		if bus < 0:
			continue
		v.add_child(MercyUI.label(bus_name + " volume", "sc_medium", 26))
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(570, 34)
		slider.min_value = 0
		slider.max_value = 1
		slider.step = 0.05
		slider.value = db_to_linear(AudioServer.get_bus_volume_db(bus))
		slider.value_changed.connect(func(value): AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value, 0.001))); AudioServer.set_bus_mute(bus, value == 0.0))
		v.add_child(slider)
	var title := make_button("Return to title", Vector2(570, 62))
	title.pressed.connect(func(): title_requested.emit())
	v.add_child(title)
	_text("Controls", Vector2(860, 20), 600, 36, "sc", MercyUI.GOLD)
	var y := 95.0
	for line in ["{move} move     {jump} jump", "{attack} strike     {heavy} heavy", "{guard} buckler block / deflect     {roll} evade", "{pray} pray / spare (hold)", "{interact} bind (hold, needs cord)", "{holy_water} holy water"]:
		var prompt := PromptRow.new()
		prompt.alignment = BoxContainer.ALIGNMENT_BEGIN
		prompt.position = Vector2(860, y)
		page.add_child(prompt)
		prompt.set_text(line, false)
		y += 68

func _draw() -> void:
	if size.x < 1:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.029, 0.026, 0.97))
	MercyUI.vgrad(self, Rect2(0, 0, size.x, 450), Color("282128"), Color("100e0d"))
	# Original castellated silhouette, a quiet visual echo of the castle rather than copied artwork.
	for i in 14:
		var x := 50.0 + i * 135.0
		var h := 90.0 + float((i * 31) % 60)
		draw_rect(Rect2(x, 970 - h, 58, h), Color(0.18, 0.17, 0.18, 0.35))
		for j in 3:
			draw_rect(Rect2(x + j * 22, 962 - h, 14, 10), Color(0.18, 0.17, 0.18, 0.35))
	var r := Rect2(120, 250, 1680, 700)
	var parchment := current_tab == 3
	draw_rect(r, MercyUI.PARCHMENT if parchment else Color(0.055, 0.043, 0.036, 0.92))
	MercyUI.speckle(self, r.grow(-10), 420, Color(0.35, 0.24, 0.14, 0.035 if parchment else 0.07), 1300, Vector2(1, 14))
	draw_rect(r, MercyUI.GOLD_DK, false, 3)
	draw_rect(r.grow(-9), MercyUI.GOLD, false, 1)
	for x in [r.position.x, r.end.x]:
		for y in [r.position.y, r.end.y]:
			MercyUI.corner(self, Vector2(x, y), 0.8, 1 if x == r.position.x else -1, 1 if y == r.position.y else -1)
	MercyUI.ribbon(self, Rect2(590, 158, 740, 72), MercyUI.VERM_DK)
	MercyUI.rule(self, Vector2(180, 995), Vector2(440, 995))
	MercyUI.rule(self, Vector2(1480, 995), Vector2(1740, 995))

class MapLeaf:
	extends Control
	var layout: Dictionary
	var player_position := Vector3.ZERO
	func project(v: Array) -> Vector2:
		return Vector2(550 + float(v[0]) * 2.6, 300 + float(v[2]) * 2.6)
	func _draw() -> void:
		var wall := PackedVector2Array()
		for v in layout.get("wall_line", []):
			if v is Array and v.size() >= 3:
				wall.append(project(v))
		if wall.size() > 2:
			wall.append(wall[0])
			draw_polyline(wall, Color(0.08, 0.18, 0.34, 0.5), 30, true)
			draw_polyline(wall, MercyUI.ULTRA_HI, 4, true)
		var route := PackedVector2Array()
		for v in layout.get("main_lane", {}).get("points", []):
			if v is Array and v.size() >= 3:
				route.append(project(v))
		if route.size() > 1:
			draw_polyline(route, Color(0.8, 0.53, 0.22, 0.16), 19, true)
			draw_polyline(route, MercyUI.GOLD_HI, 3, true)
		for gate in layout.get("gates", {}):
			var p := project(layout.gates[gate])
			MercyUI.lozenge(self, p, 10, 10, MercyUI.GOLD)
		var church: Dictionary = layout.get("church", {})
		var center: Array = church.get("centroid_local", [0, 0])
		var cp := project([center[0], 0, center[1]])
		MercyUI.cross(self, cp, 32)
		draw_string(MercyUI.font("sc"), cp + Vector2(22, -10), "Santa Maria", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, MercyUI.CREAM)
		var pp := project([player_position.x, player_position.y, player_position.z])
		MercyUI.lozenge(self, pp, 9, 12, MercyUI.VERMILION, MercyUI.GOLD_HI)
		draw_string(MercyUI.font("sc_medium"), Vector2(40, 570), "Castle survey · North ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, MercyUI.PARCH_DK)
