extends TestCase
## Elias's HUD medallion faces: health tier, moral look folder, ouch flash and missing-file fallback.
## Logic tests run against tiny fixture faces (tests/fixtures/hud) so they don't depend on the art;
## Production-art completeness is checked here and by tools/hud_faces/verify_assets.py.
const FIXTURES := "res://tests/fixtures/hud/%s/%s.png"
var _saved_root := ""


func before_each() -> void:
	_saved_root = EliasFaces.root
	EliasFaces.root = FIXTURES


func after_each() -> void:
	EliasFaces.root = _saved_root


func _vitals(look := "neutral") -> ManuscriptVitals:
	var v := ManuscriptVitals.new()
	v.path_override = look
	add_child(v)
	v.set_values(100, 100, 1.0, 3, 3)
	v._process(0.3)
	return v


func test_hud_tier_from_hp_thresholds() -> void:
	var cases := {1.0: "healthy", 0.71: "healthy", 0.70: "strained", 0.55: "strained", 0.40: "strained",
		0.39: "distressed", 0.15: "distressed", 0.14: "critical", 0.0: "critical"}
	for r in cases:
		eq(EliasFaces.tier_for(r), cases[r], "ratio %.2f" % r)
	var v := _vitals()
	for hp in [100, 60, 30, 10]:
		v.set_values(hp, 100, 1.0, 3, 3)
		v._process(0.4)   # let the ouch frame expire
		v._process(0.3)
		var want: String = EliasFaces.tier_for(hp / 100.0)
		eq(v.face_tier, want, "hp %d" % hp)
		check(v.face_path.ends_with("/neutral/%s.png" % want), "hp %d shows %s" % [hp, v.face_path])
	v.queue_free()
	await frames(1)


func test_hud_ouch_flashes_on_damage_then_returns() -> void:
	var v := _vitals()
	check(v.face_path.ends_with("/hud/neutral/healthy.png"), "starts healthy: " + v.face_path)
	v.set_values(85, 100, 1.0, 3, 3)
	check(v.showing_ouch(), "ouch on damage")
	check(v.face_path.ends_with("/hud/neutral/healthy_ouch.png"), "ouch frame of the tier: " + v.face_path)
	check(not v.face_b.visible, "ouch snaps in, no cross-fade")
	check(v.shake > 0.0 and v._tint > 0.0, "medallion shake + red tint")
	v._process(0.2)
	check(v.showing_ouch(), "still flashing at 0.2 s")
	v._process(0.2)
	check(not v.showing_ouch(), "ouch over after ~0.35 s")
	check(v.face_path.ends_with("/hud/neutral/healthy.png"), "back to the tier face: " + v.face_path)
	check(v.face_b.visible and v._xfade < 1.0, "returns with a cross-fade")
	v._process(0.3)
	check(not v.face_b.visible and is_equal_approx(v._xfade, 1.0), "cross-fade done in ~0.25 s")
	# a hit that drops the tier shows the NEW tier's ouch, then settles on that tier
	v.set_values(30, 100, 1.0, 3, 3)
	check(v.face_path.ends_with("/hud/neutral/distressed_ouch.png"), "tier-drop ouch: " + v.face_path)
	v._process(0.4)
	v._process(0.3)
	check(v.face_path.ends_with("/hud/neutral/distressed.png"), "settles on distressed: " + v.face_path)
	v._process(1.0)
	near(v._tint, 0.0, 0.001, "red tint fades out")
	# healing never triggers an ouch
	v.set_values(90, 100, 1.0, 3, 3)
	check(not v.showing_ouch(), "no ouch on heal")
	v.queue_free()
	await frames(1)


func test_hud_path_switch_picks_folder() -> void:
	eq(EliasFaces.path_for(0.6), "light")
	eq(EliasFaces.path_for(0.0), "neutral")
	eq(EliasFaces.path_for(-0.6), "dark")
	eq(EliasFaces.path_for(-0.6, true), "penitent")
	eq(EliasFaces.path_for(0.6, true), "penitent")
	var v := _vitals()
	for look in EliasFaces.PATHS:
		v.path_override = look
		v._process(0.3)
		eq(v.face_look, look)
		check(v.face_path.contains("/hud/%s/" % look), "%s -> %s" % [look, v.face_path])
		v.set_values(10, 100, 1.0, 3, 3)
		check(v.face_path.ends_with("/hud/%s/critical_ouch.png" % look), "%s critical ouch -> %s" % [look, v.face_path])
		v._process(0.4)
		v.set_values(100, 100, 1.0, 3, 3)
		v._process(0.3)
	# live look from StoryState (authored flag wins; "returning" = penitent)
	v.path_override = ""
	StoryState.set_flag("path", "returning")
	v._process(0.6)
	eq(v.face_look, "penitent", "StoryState path flag")
	StoryState.set_flag("path", "dark")
	v._process(0.6)
	eq(v.face_look, "dark")
	check(v.face_path.contains("/hud/dark/"), v.face_path)
	StoryState.flags.erase("path")
	v._process(0.6)
	eq(v.face_look, EliasFaces.path_for(StoryState.meter(), StoryState.flag("turned_back")))
	v.queue_free()
	await frames(1)


class HealthSource extends Node:
	signal hp_changed(hp: float, max_hp: float)
	var hp := 100.0
	var max_hp := 100.0


func test_hud_hp_signal_selects_face_immediately() -> void:
	var v := _vitals()
	var source := HealthSource.new()
	add_child(source)
	v.bind_health_source(source)
	source.hp = 30.0
	source.hp_changed.emit(source.hp, source.max_hp)
	check(v.showing_ouch(), "damage signal is handled without waiting for HUD polling")
	eq(v.face_tier, "distressed")
	v._process(0.2)
	var remaining := v._ouch_t
	v.set_values(30, 100, 1.0, 3, 3)
	near(v._ouch_t, remaining, 0.0001, "the next poll must not restart the same hit")
	v.queue_free()
	source.queue_free()
	await frames(1)


func test_hud_repeated_damage_restarts_flash() -> void:
	var v := _vitals()
	v.set_values(90, 100, 1.0, 3, 3)
	v._process(0.25)
	v.set_values(85, 100, 1.0, 3, 3)
	v._process(0.2)
	check(v.showing_ouch(), "second damage restarts the 0.35s timer")
	v._process(0.2)
	check(not v.showing_ouch(), "second flash returns")
	v.queue_free()
	await frames(1)


func test_hud_age_folder_defaults_to_young() -> void:
	EliasFaces.root = EliasFaces.ROOT
	eq(EliasFaces.candidates("dark", "critical")[0], "res://assets/portraits/elias/hud/young/dark/critical.png")


func test_hud_production_matrix_complete() -> void:
	for look in EliasFaces.PATHS:
		for tier in EliasFaces.TIERS:
			for suffix in ["", "_ouch"]:
				var p := EliasFaces.ROOT % [look, tier + suffix]
				check(ResourceLoader.exists(p), p)
				if ResourceLoader.exists(p):
					var tex: Texture2D = load(p)
					eq(tex.get_size(), Vector2(256, 256), p)


func test_hud_fixture_matrix_complete() -> void:
	# Fixtures are coloured squares, not deliverable portrait art.
	for look in EliasFaces.PATHS:
		for tier in EliasFaces.TIERS:
			for suf in ["", "_ouch"]:
				var p := FIXTURES % [look, tier + suf]
				check(ResourceLoader.exists(p), "missing fixture " + p)
				if ResourceLoader.exists(p):
					var t: Texture2D = load(p)
					eq(t.get_size(), Vector2(16, 16), p)


func test_hud_missing_image_fallback() -> void:
	# order: same look nearest tier -> neutral look -> legacy hud.png
	var c := EliasFaces.candidates("dark", "distressed")
	eq(c[0], FIXTURES % ["dark", "distressed"])
	eq(c[1], FIXTURES % ["dark", "strained"])
	check(c.has(FIXTURES % ["neutral", "distressed"]))
	eq(c[-1], EliasFaces.LEGACY)
	eq(EliasFaces.candidates("bogus", "nope")[0], FIXTURES % ["neutral", "healthy"], "unknown look/tier -> neutral healthy")
	var o := EliasFaces.candidates("light", "critical", true)
	eq(o[0], FIXTURES % ["light", "critical_ouch"])
	check(o.find(EliasFaces.LEGACY_HURT) < o.find(EliasFaces.LEGACY), "ouch falls back to hud_hurt before hud")
	# partial set: nearest tier of the same look, then the neutral look, ouch -> legacy hurt frame
	var part := "res://tests/fixtures/hud_partial/%s/%s.png"
	EliasFaces.root = part
	eq(EliasFaces.resolve("dark", "distressed"), part % ["dark", "strained"])
	eq(EliasFaces.resolve("dark", "healthy"), part % ["dark", "strained"])
	eq(EliasFaces.resolve("light", "critical"), part % ["neutral", "healthy"])
	eq(EliasFaces.resolve("dark", "critical", true), EliasFaces.LEGACY_HURT)
	# whole set missing: the medallion still shows the legacy faces, never an empty texture
	EliasFaces.root = "res://assets/portraits/elias/hud_missing/%s/%s.png"
	var v := _vitals("dark")
	eq(v.face_path, EliasFaces.LEGACY)
	check(v.face.texture != null, "fallback texture shown")
	v.set_values(50, 100, 1.0, 3, 3)
	eq(v.face_path, EliasFaces.LEGACY_HURT)
	check(v.face.texture != null)
	v._process(0.4)
	eq(v.face_path, EliasFaces.LEGACY)
	v.queue_free()
	await frames(1)


func test_dialogue_portrait_respects_look() -> void:
	StoryState.set_flag("path", "dark")
	var p := DialogueBox.portrait_path("elias", "neutral")
	check(p.begins_with("res://assets/portraits/elias/"), p)
	if ResourceLoader.exists("res://assets/portraits/elias/dark/neutral.png"):
		eq(p, "res://assets/portraits/elias/dark/neutral.png")
	else:
		eq(p, "res://assets/portraits/elias/neutral.png", "no dark bust yet: keep neutral")
	StoryState.flags.erase("path")
	eq(DialogueBox.portrait_path("elias", "neutral"), "res://assets/portraits/elias/neutral.png")
