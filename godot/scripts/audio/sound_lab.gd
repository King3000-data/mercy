extends Control
## MERCY Sound Lab (Agent SOUND). Audition every event on every material / intensity / reverb space,
## move the source around the listener, toggle an occluder, and run the automated audit.
## Keys: Space = play, A = play on every material, R = repeat x8 (hear variation), F = fire loop.
## Command line: `-- --audit` prints the audit and quits; `-- --shot=<path.png>` saves a screenshot.

var sfx: SfxManager
var list: ItemList
var filter: LineEdit
var mat_opt: OptionButton
var int_opt: OptionButton
var space_opt: OptionButton
var dist: HSlider
var angle: HSlider
var occ_box: CheckBox
var info: RichTextLabel
var log_box: RichTextLabel
var world: Node3D
var source: Node3D
var occluder: StaticBody3D
var loops: Array = []
var ids: Array = []

const MATERIALS := ["", "flesh", "mail", "gambeson", "plate", "shield", "wood", "stone", "demon",
	"cobbles", "earth", "grass", "ash", "mud", "water",
	"zealot", "brute", "bandit", "crossbow", "imp"]
const INTENS := ["", "light", "heavy", "critical", "execute", "parry"]


func _ready() -> void:
	sfx = SfxManager.get_instance()
	if sfx.events.is_empty():
		sfx.load_events()
	_build_world()
	_build_ui()
	_refresh()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--audit":
			await get_tree().process_frame
			_audit(true)
			get_tree().quit(0)
		elif a.begins_with("--shot="):
			_screenshot(a.trim_prefix("--shot="))


func _build_world() -> void:
	world = Node3D.new()
	add_child(world)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 0)
	world.add_child(cam)
	cam.make_current()
	source = Node3D.new()
	world.add_child(source)
	occluder = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 6, 0.5)
	cs.shape = box
	occluder.add_child(cs)
	world.add_child(occluder)
	occluder.position = Vector3(0, 1.6, -2.0)
	occluder.process_mode = Node.PROCESS_MODE_DISABLED


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.055)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	root.add_child(left)
	var title := Label.new()
	title.text = "MERCY — Sound Lab"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.9, 0.78, 0.5))
	left.add_child(title)
	filter = LineEdit.new()
	filter.placeholder_text = "filter (e.g. hit.  foot.  env.)"
	filter.text_changed.connect(func(_t): _refresh())
	left.add_child(filter)
	list = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.item_selected.connect(func(_i): _show_info())
	list.item_activated.connect(func(_i): _play())
	left.add_child(list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	var grid := GridContainer.new()
	grid.columns = 2
	right.add_child(grid)
	mat_opt = _opt(grid, "Material / type", MATERIALS)
	int_opt = _opt(grid, "Intensity", INTENS)
	space_opt = _opt(grid, "Reverb space", ["dry"] + SfxManager.SPACES.keys())
	space_opt.item_selected.connect(func(i): sfx.set_space(space_opt.get_item_text(i), 0.3))
	dist = _slider(grid, "Distance (m)", 0.0, 80.0, 3.0)
	angle = _slider(grid, "Angle (deg)", -180.0, 180.0, 0.0)
	var ol := Label.new()
	ol.text = "Occluder wall"
	grid.add_child(ol)
	occ_box = CheckBox.new()
	occ_box.toggled.connect(func(on): occluder.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED)
	grid.add_child(occ_box)
	var row := HBoxContainer.new()
	right.add_child(row)
	_btn(row, "Play [Space]", _play)
	_btn(row, "All materials [A]", _play_all_materials)
	_btn(row, "Repeat x8 [R]", _repeat)
	_btn(row, "Stop loops", _stop_loops)
	_btn(row, "Run audit", func(): _audit(false))
	info = RichTextLabel.new()
	info.custom_minimum_size = Vector2(0, 220)
	info.bbcode_enabled = true
	right.add_child(info)
	log_box = RichTextLabel.new()
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	right.add_child(log_box)
	sfx.played.connect(func(req, res): log_box.append_text("[color=#9a8]%s[/color] → %s\n" % [req, res]))


func _opt(parent: Node, label: String, items: Array) -> OptionButton:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var o := OptionButton.new()
	for it in items:
		o.add_item(it if it != "" else "(none)")
	parent.add_child(o)
	return o


func _slider(parent: Node, label: String, a: float, b: float, v: float) -> HSlider:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.value = v
	s.custom_minimum_size = Vector2(260, 0)
	parent.add_child(s)
	return s


func _btn(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	parent.add_child(b)


func _refresh() -> void:
	list.clear()
	ids = sfx.events.keys().map(func(k): return String(k))
	ids.sort()
	for id in ids:
		if filter.text == "" or id.contains(filter.text):
			var ev: SfxEvent = sfx.events[StringName(id)]
			list.add_item("%s   (%d · %s)" % [id, ev.streams.size(), ev.category])
			list.set_item_metadata(list.item_count - 1, id)


func _sel() -> String:
	var s := list.get_selected_items()
	return list.get_item_metadata(s[0]) if s.size() > 0 else ""


func _show_info() -> void:
	var id := _sel()
	if id == "":
		return
	var ev: SfxEvent = sfx.events[StringName(id)]
	var t := "[b]%s[/b]  category=%s bus=%s spatial=%s loop=%s\n" % [id, ev.category, ev.bus, ev.spatial, ev.loop]
	t += "pool=%d  vol=%.1f±%.1f dB  pitch %.2f–%.2f  voices=%d  cooldown=%.2f  duck=%.2f\n" % [ev.streams.size(), ev.volume_db, ev.volume_jitter_db, ev.pitch_min, ev.pitch_max, ev.max_voices, ev.cooldown, ev.duck_music]
	if not ev.layers.is_empty():
		t += "layers: %s\n" % ", ".join(ev.layers)
	if not ev.tail_layers.is_empty():
		t += "tails (after hit-stop): %s\n" % ", ".join(ev.tail_layers)
	if not ev.intensity_layers.is_empty():
		t += "intensity: %s\n" % str(ev.intensity_layers)
	if ev.notes != "":
		t += "[i]%s[/i]\n" % ev.notes
	info.text = t


func _source_pos() -> Vector3:
	var a := deg_to_rad(angle.value)
	return Vector3(sin(a) * dist.value, 1.6, -cos(a) * dist.value)


func _opts(material := "") -> Dictionary:
	var m := material if material != "" else (MATERIALS[mat_opt.selected] as String)
	return {"material": m, "intensity": INTENS[int_opt.selected], "position": _source_pos()}


func _base(id: String) -> String:
	# strip a material suffix so the lab exercises runtime resolution (hit.sword.mail -> hit.sword)
	var parts := id.split(".")
	if parts.size() >= 3 and (parts[-1] in SfxSurface.GROUND or parts[-1] in SfxSurface.TARGET):
		return ".".join(parts.slice(0, parts.size() - 1))
	return id


func _play(material := "") -> void:
	var id := _sel()
	if id == "":
		return
	var ev: SfxEvent = sfx.events[StringName(id)]
	var o := _opts(material)
	var req := id if (o.material == "" and material == "") else _base(id)
	var h := sfx.play(req, o)
	if ev.loop and h:
		loops.append(h)


func _play_all_materials() -> void:
	var id := _sel()
	if id == "":
		return
	var mats: Array = SfxSurface.GROUND if id.begins_with("foot") or id.begins_with("land") else SfxSurface.TARGET
	for i in mats.size():
		get_tree().create_timer(0.55 * i).timeout.connect(_play.bind(mats[i]))


func _repeat() -> void:
	for i in 8:
		get_tree().create_timer(0.4 * i).timeout.connect(_play)


func _stop_loops() -> void:
	for h in loops:
		if is_instance_valid(h):
			sfx.stop(h, 0.3)
	loops.clear()


func _audit(to_stdout: bool) -> void:
	var r := SfxAudit.run(sfx.events, sfx.has_event, true)
	var by_cat := {}
	for row in r.rows:
		var c: String = row.category
		if not by_cat.has(c):
			by_cat[c] = []
		by_cat[c].append(row)
	var lines := PackedStringArray()
	lines.append("SFX AUDIT: %d events, %d files, %.2f MiB, %d problems" % [sfx.events.size(), r.files, r.bytes / 1048576.0, r.errors.size()])
	lines.append("category  target  files  min    mean   max    max-peak")
	for c in SfxAudit.TARGETS:
		if not by_cat.has(c):
			continue
		var mn := 99.0
		var mx := -99.0
		var sm := 0.0
		var pk := -120.0
		for row in by_cat[c]:
			mn = minf(mn, row.lufs)
			mx = maxf(mx, row.lufs)
			sm += row.lufs
			pk = maxf(pk, row.peak_db)
		lines.append("%-9s %6.1f  %5d  %5.1f  %5.1f  %5.1f  %6.2f" % [c, SfxAudit.TARGETS[c], by_cat[c].size(), mn, sm / by_cat[c].size(), mx, pk])
	for e in r.errors:
		lines.append("PROBLEM: " + e)
	var txt := "\n".join(lines)
	if to_stdout:
		print(txt)
	else:
		log_box.append_text("[code]" + txt + "[/code]\n")


func _screenshot(path: String) -> void:
	list.select(0)
	for i in list.item_count:
		if str(list.get_item_metadata(i)) == "hit.sword.mail":
			list.select(i)
			list.ensure_current_is_visible()
			break
	_show_info()
	for i in 12:
		await get_tree().process_frame
	_play()
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("screenshot ", path)
	get_tree().quit(0)


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed) or filter.has_focus():
		return
	match e.keycode:
		KEY_SPACE: _play()
		KEY_A: _play_all_materials()
		KEY_R: _repeat()
		KEY_F:
			var h := sfx.play("env.fire.loop", {"position": _source_pos()})
			if h:
				loops.append(h)
