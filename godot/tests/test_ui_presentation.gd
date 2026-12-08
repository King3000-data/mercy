extends TestCase

func test_portrait_prefers_illustrated_set_over_legacy_expression() -> void:
	for who in ["elias", "tomas", "mira", "anselm", "corrado", "remnant"]:
		for expr in ["neutral", "fear", "anger", "grief", "resolve", "prayer"]:
			var p := DialogueBox.portrait_path(who, expr)
			check(p.begins_with("res://assets/portraits/%s/" % who), "%s/%s -> %s" % [who, expr, p])


func test_live_hud_builds_tutorial_and_area() -> void:
	var h := SliceHud.new()
	add_child(h)
	h._on_toast("{jump} jump", 1.0)
	check(h.tutorial.visible)
	eq(h.tutorial.row.glyphs().size(), 1)
	await get_tree().create_timer(0.5).timeout
	check(h.tutorial.modulate.a > 0.99, "Tutorial stays opaque during its hold")
	h.queue_free()
	await frames(2)


func test_polygon_sanitizer_zero_reveal_and_duplicates() -> void:
	var square := PackedVector2Array([Vector2.ZERO, Vector2(10,0), Vector2(10,10), Vector2(0,10), Vector2.ZERO])
	eq(MercyUI.safe_polygon(square).size(), 4)
	check(MercyUI.safe_polygon(PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])).is_empty())
	check(MercyUI.safe_polygon(PackedVector2Array([Vector2.ZERO, Vector2(10,10), Vector2(10,0), Vector2(0,10)])).is_empty())


func test_prompt_maps_all_live_devices() -> void:
	for device in ["keyboard", "xbox", "playstation", "switch", "touch"]:
		for action in ["attack", "jump", "heavy", "pray", "interact", "pause"]:
			var expected: String = {"attack":"J", "jump":"Space", "heavy":"K", "pray":"E", "interact":"F", "pause":"Escape"}[action] if device == "keyboard" else Devices.glyph(action, device).split(" / ")[0]
			if expected == "L-stick press":
				expected = "L3" # badge uses conventional stick-click notation
			eq(ButtonGlyph.spec(action, device).text, expected, device + ":" + action)
	eq(ButtonGlyph.spec("jump", "playstation").icon, "cross")
	eq(ButtonGlyph.spec("jump", "switch").text, "B")
	eq(PromptRow.parse("Hold {pray} then [Space]").size(), 4)

func test_damage_drain_then_heal() -> void:
	var v := ManuscriptVitals.new()
	add_child(v)
	v.set_values(6, 6, 1.0, 3, 3)
	v.set_values(3, 6, 0.6, 2, 3)
	v._process(0.02)
	near(v.hp_fill, 0.5, 0.01)
	check(v.hp_drain > v.hp_fill, "Delayed damage segment")
	check(v.flash > 0.0, "Damage flash")
	v.set_values(6, 6, 1.0, 3, 3)
	v._process(0.1)
	check(v.hp_fill > 0.5 and v.hp_fill < 1.0, "Heal fills, not snaps")
	v.queue_free()

func test_dialogue_skip_requires_second_advance() -> void:
	var d := DialogueBox.new()
	add_child(d)
	await d.open(false)
	check(d.panel.get_global_rect().intersection(d.root.get_global_rect()).size == d.panel.size, "Dialogue entirely inside viewport")
	d.say({"speaker":"tomas", "name":"Tomas", "text":"Wait, pilgrim. This is the road to Rome.", "emotion":"neutral"})
	await frames(4)
	check(d.typing, "Text is revealing")
	d.advance()
	await frames(3)
	check(not d.typing and d.is_open, "First advance completes, does not close")
	eq(d.text_lbl.visible_characters, -1)
	check(not d._advance, "Reveal consumes first advance")
	await d.close()
	check(not d.panel.visible)
	d.queue_free()

func test_dialogue_motes_hidden_after_every_close() -> void:
	var d := DialogueBox.new()
	add_child(d)
	await d.open(false)
	await d.show_speaker("elias", "neutral", "Elias")
	await get_tree().create_timer(0.5).timeout
	check(d.flecks.visible and d.flecks.modulate.a > 0.5, "Motes show with the bust")
	check(d.flecks.motes.size() == DialogueBox.ShardFlecks.COUNT, "Motes spawned")
	var text_left := d.text_lbl.get_global_rect().position.x
	check(d.flecks.get_global_rect().end.x <= text_left, "Motes stay clear of the text column")
	var p0: Vector2 = d.flecks.motes[0].pos
	await frames(10)
	check(d.flecks.motes[0].pos != p0, "Motes float")
	# normal close
	await d.close()
	check(not d.flecks.visible and d.flecks.modulate.a < 0.01, "Motes hidden after close")
	await frames(5)
	check(not d.flecks.visible, "Motes stay hidden after close")
	# the layer hidden mid-dialogue (cutscene interrupt)
	await d.open(false)
	await d.show_speaker("tomas", "neutral", "Tomas")
	await get_tree().create_timer(0.4).timeout
	check(d.flecks.visible, "Motes back on reopen")
	d.visible = false
	await frames(2)
	check(not d.flecks.visible, "Motes hidden with the layer")
	d.visible = true
	# dialogue ended without the close tween (is_open dropped, e.g. aborted scene)
	d.is_open = false
	await get_tree().create_timer(0.3).timeout
	check(not d.flecks.visible, "Motes fade out when no dialogue is active")
	d.queue_free()

func test_dialogue_punctuation_pauses() -> void:
	check(DialogueBox.pause_after("Wait, pilgrim.", 4) > 0.0)
	near(DialogueBox.pause_after("3.14", 1), 0.0, 0.001)
	near(DialogueBox.pause_after("End.", 3), 0.0, 0.001)
	check(DialogueBox.reveal_time("Wait. Here!") > 11.0 / DialogueBox.CPS)

func test_menu_contract_and_tabs() -> void:
	var path := "res://scripts/ui/manuscript_menu.gd"
	check(ResourceLoader.exists(path), "Manuscript menu implementation exists")
	if not ResourceLoader.exists(path):
		return
	var script: GDScript = load(path)
	var menu: Control = script.new()
	add_child(menu)
	menu.call("present", null)
	for title in ["Map", "Equipment", "Relics", "Real History", "Lore", "System"]:
		check(title in menu.get("TABS"), "Menu has " + title)
	menu.queue_free()
