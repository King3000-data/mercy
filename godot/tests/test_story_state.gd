extends TestCase
## StoryState: flags, permadeath, relationships, factions, consequence log, conditions,
## variants, endings, soul model, amends, serialization.

func before_each() -> void:
	StoryState.reset()
	SaveSystem.state = SaveSystem.fresh_state("normal", 0)


func test_flags_and_conditions() -> void:
	check(not StoryState.check("flag(church_burned)"), "unset flag false")
	StoryState.set_flag("church_burned", true)
	StoryState.set_flag("bells_rung", 3)
	check(StoryState.check("flag(church_burned)"))
	check(StoryState.check("flagv(bells_rung) == 3"))
	check(StoryState.check(""), "empty = true")
	check(StoryState.check(null), "null = true")
	check(not StoryState.check("this is ((not valid"), "parse error = false")


func test_permadeath_and_log() -> void:
	check(StoryState.alive("tomas"))
	StoryState.kill("tomas", "slain by demons", "church")
	check(StoryState.dead("tomas"))
	check(not StoryState.alive("tomas"))
	StoryState.kill("tomas", "again", "x") # no double death entry
	var deaths := StoryState.log.filter(func(e): return e.t == "death")
	eq(deaths.size(), 1, "one death logged")
	eq(StoryState.fate("tomas"), "slain by demons")
	check(StoryState.check("dead(tomas) and alive(mira)"))


func test_karma_condition_example() -> void:
	StoryState.meet("mira")
	StoryState.change_rel("mira", 2)
	for i in 3:
		StoryState.record_mercy("soldier_%d" % i, "soldier", "coward", "road", "spared")
	check(StoryState.check("alive(mira) and karma.mercy >= 3"))
	check(StoryState.check("rel(mira) > 6 and met(mira)"), "rel starts 5 + 2")
	eq(StoryState.outcome_of("soldier_1"), "mercy")
	StoryState.annotate_followed("soldier_1", "returned to warn the village")
	eq(StoryState.log[1].followed, "returned to warn the village")


func test_execution_of_named_character_kills() -> void:
	StoryState.record_execution("widow", "civilian", "", "road")
	check(StoryState.dead("widow"))
	eq(int(StoryState.karma.exec), 1)


func test_factions() -> void:
	StoryState.change_faction("village", 3, "grateful")
	check(StoryState.check("faction_standing(village) == 3 and faction_state(village) == 'grateful'"))


func test_variants() -> void:
	var vs := [{"when": "dead(anselm)", "scene": "church_empty"}, {"when": "flag(church_burned)", "scene": "church_ruin"}, {"scene": "church_default"}]
	eq(StoryState.pick_variant(vs).scene, "church_default")
	StoryState.set_flag("church_burned")
	eq(StoryState.pick_variant(vs).scene, "church_ruin")
	StoryState.kill("anselm", "martyred")
	eq(StoryState.pick_variant(vs).scene, "church_empty", "first matching wins")


func test_endings() -> void:
	StoryState.set_endings([
		{"id": "a", "priority": 0, "condition": ""},
		{"id": "b", "priority": 5, "condition": "karma.mercy >= 2"},
		{"id": "c", "priority": 9, "condition": "karma.mercy >= 2 and alive(mira)"},
	])
	eq(StoryState.evaluate_ending().id, "a")
	StoryState.record_mercy("x", "s", "", "", "spared")
	StoryState.record_mercy("y", "s", "", "", "spared")
	eq(StoryState.evaluate_ending().id, "c")
	StoryState.kill("mira", "lost")
	eq(StoryState.evaluate_ending().id, "b")
	StoryState._load_registries()


func test_soul_grace_and_holy_aid() -> void:
	check(StoryState.in_grace())
	var a0 := StoryState.holy_aid()
	near(a0, 1.0, 0.001, "base aid")
	StoryState.fall_from_grace("test")
	var a1 := StoryState.holy_aid()
	check(a1 < a0 * 0.5, "mortal sin weakens aid")
	check(a1 > 0.0, "never zero")
	StoryState.add_vice(100)
	check(StoryState.holy_aid() >= float(StoryState.soul_cfg.holy_aid.floor) - 0.0001, "floor holds")
	StoryState.restore_grace()
	check(StoryState.in_grace())
	check(StoryState.check("in_grace() and holy_aid() > 0.1"))


func test_vice_temptation_resistance() -> void:
	var t0 := StoryState.temptation()
	var r0 := StoryState.resistance()
	StoryState.add_vice(40)
	check(StoryState.temptation() > t0, "vice raises temptation")
	check(StoryState.resistance() < r0, "vice lowers resistance")
	StoryState.add_virtue("fortitude", 70)
	check(StoryState.virtue("fortitude") == 70.0)
	check(StoryState.check("virtue(fortitude) >= 70"))


func test_meter_direction() -> void:
	var m0 := StoryState.meter()
	StoryState.record_mercy("a", "s", "", "", "spared")
	StoryState.add_virtue("charity", 30)
	var m1 := StoryState.meter()
	check(m1 > m0, "mercy+virtue -> good")
	StoryState.record_execution("b", "s", "", "")
	StoryState.record_execution("c", "s", "", "")
	StoryState.add_vice(60)
	StoryState.fall_from_grace("x")
	check(StoryState.meter() < m1, "evil acts -> lower")
	check(StoryState.meter() >= -1.0 and StoryState.meter() <= 1.0, "clamped")


func test_amends_ledger() -> void:
	StoryState.open_amends("stole_bread", "stole bread", "baker", "repay_baker")
	StoryState.open_amends("killed_guard", "killed a guard", "guard_1", "", true)
	eq(StoryState.amends_open(), 1)
	check(StoryState.check("amends_state(stole_bread) == 'open'"))
	check(not StoryState.close_amends("killed_guard"), "permanent cannot close")
	check(StoryState.close_amends("stole_bread", "paid twice over"))
	eq(StoryState.amends_open(), 0)
	eq(StoryState.amends_state("stole_bread"), "closed")
	check(not StoryState.close_amends("stole_bread"), "cannot close twice")
	var s := StoryState.soul_summary()
	check(s.has("meter") and s.has("holy_aid") and s.amends.size() == 2)


func test_serialization_roundtrip() -> void:
	StoryState.set_flag("x", 4)
	StoryState.kill("anselm", "martyred", "church")
	StoryState.change_rel("mira", -2)
	StoryState.add_virtue("hope", 12)
	StoryState.fall_from_grace("y")
	StoryState.open_amends("h", "harm", "v", "q")
	StoryState.endings_seen.append("e1")
	var d := StoryState.to_dict()
	var json := JSON.stringify(d)
	StoryState.reset()
	check(StoryState.alive("anselm"))
	StoryState.from_dict(JSON.parse_string(json))
	check(StoryState.dead("anselm"))
	eq(StoryState.rel("mira"), 3)
	eq(int(StoryState.flagv("x")), 4)
	near(StoryState.virtue("hope"), 12.0, 0.001)
	check(not StoryState.in_grace())
	eq(StoryState.amends_open(), 1)
	check(StoryState.seen_ending("e1"))
