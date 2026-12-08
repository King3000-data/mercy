extends TestCase
## 1295 gate (Jared's Corrado redesign). Phase 1 'Outmatched' cannot kill Elias: the death guard
## triggers THE TURN instead (both facings); Corrado's HP floor holds in phase 1; the mercy beat's
## strike / wait branch sets the right flags; phase 2 'Wounded' lets hits land and ends in a yield.

var level: Node


func before_each() -> void:
	super.before_each()
	StoryState.reset()
	level = load("res://scenes/slice/slice_level.tscn").instantiate()
	get_tree().root.add_child(level)
	await frames(20)


func after_each() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(level):
		level.queue_free()
	await frames(2)
	super.after_each()


func _boss(f: float) -> Enemy:
	var p: Player = level.player
	var e := Enemy.new()
	level.add_child(e)
	e.setup_enemy(level, "corrado", p.u + 1.6 * f, 0.0)
	e.set_physics_process(false)
	level.boss = e
	level.enemies.append(e)   # keep the encounter live (else it clears and the guard disarms)
	for i in level.ENCOUNTERS.size():
		if level.ENCOUNTERS[i].id == "corrado":
			level.active_enc = i
	return e


func test_phase_data_is_fair() -> void:
	for ph in [1, 2]:
		for a in Enemy.attack_table("corrado", ph):
			check(float(a.windup) >= 0.45, "telegraph >= 0.45 s: %s" % a.name)
			check(float(a.recover) >= 0.5, "punish window >= 0.5 s: %s" % a.name)
			if a.get("unblockable", false):
				check(float(a.windup) >= 0.7, "unblockable wind-up >= 0.7 s: %s" % a.name)


func test_hp_floor_and_deflects_phase1() -> void:
	var e := _boss(1.0)
	var landed := 0
	for i in 200:
		e.state = "approach"
		e.poise_t = 0.0
		if e.take_damage(1.0, 1.0, 0.1, i % 5 == 0):
			landed += 1
	check(e.hp >= e.max_hp * 0.65 - 0.001, "phase-1 HP floor holds (%.1f / %.1f)" % [e.hp, e.max_hp])
	check(e.deflects > 100, "he turns most blows aside (%d deflects)" % e.deflects)
	check(landed > 10, "some blows still land (%d)" % landed)
	eq(e.phase, 1, "no HP-based phase change: only THE TURN ends phase 1")


func test_death_guard_both_facings() -> void:
	for f in [1.0, -1.0]:
		StoryState.reset()
		var p: Player = level.player
		p.dead = false
		p.state = "idle"
		p.iframes = 0.0
		p.facing = f
		var e := _boss(f)
		level.turn_running = false
		p.hp = 0.5
		p.take_hit(3.0, e.u, e, true)
		check(not p.dead, "Elias does not die in phase 1 (facing %s)" % f)
		await frames(2)
		check(level.turn_running or StoryState.flag("corrado_turn"), "THE TURN started (facing %s)" % f)
		level.mercy_choice_override = "wait"
		var t := 0
		while level.turn_running and t < 900:
			await frames(1)
			t += 1
		check(not level.turn_running, "turn cutscene finishes (facing %s)" % f)
		eq(e.phase, 2, "phase 2 after the turn (facing %s)" % f)
		check(e.turned, "Corrado is wounded (facing %s)" % f)
		check(is_instance_valid(level.nuccio), "Nuccio present at the gate")
		e.queue_free()
		await frames(2)


func test_strike_and_wait_flags() -> void:
	var e := _boss(1.0)
	e.wound(0.5)
	level.resolve_mercy_beat(e, true)
	check(StoryState.flag("corrado_struck_back"), "strike flag")
	check(StoryState.flag("nuccio_hatred"), "Nuccio's hatred seeded")
	near(e.hp, e.max_hp * 0.3, 0.01, "strike: phase 2 starts lower")
	StoryState.reset()
	var e2 := _boss(-1.0)
	e2.wound(0.5)
	level.resolve_mercy_beat(e2, false)
	check(StoryState.flag("corrado_waited"), "wait flag")
	check(not StoryState.flag("nuccio_hatred"), "no hatred when Elias waits")
	near(e2.hp, e2.max_hp * 0.5, 0.01, "wait: phase 2 starts at half")


func test_phase2_hits_land_and_yield() -> void:
	var e := _boss(1.0)
	e.wound(0.5)
	var n := 0
	while e.state != "yield" and n < 100:
		e.state = "approach"
		e.poise_t = 0.0
		check(e.take_damage(1.0, 1.0, 0.1, false), "phase-2 hit lands")
		n += 1
	eq(e.state, "yield", "Corrado yields at 0 HP (spare / bind / execute applies)")
	eq(e.deflects, 0, "no auto-deflect while wounded")


## HUD faces (sa hurt faces) react to the phase-1 punishment: strained -> distressed -> critical.
func test_hud_faces_escalate_in_phase1() -> void:
	var p: Player = level.player
	var e := _boss(1.0)
	var vit: Array = level.find_children("*", "ManuscriptVitals", true, false)
	check(vit.size() > 0, "HUD vitals present")
	if vit.is_empty():
		return
	var v = vit[0]
	var seen := {}
	p.hp = p.max_hp
	for i in 12:
		if level.turn_running:
			break
		p.iframes = 0.0
		p.state = "idle"
		p.take_hit(1.0, e.u, e, true)
		await frames(2)
		seen[v.face_tier] = true
	check(seen.has("distressed"), "face reaches distressed (%s)" % [seen.keys()])
	check(seen.has("critical"), "face reaches critical before the turn (%s)" % [seen.keys()])
	check(not p.dead, "the guard keeps him alive")
	level.mercy_choice_override = "wait"
	var t := 0
	while level.turn_running and t < 900:   # let the turn coroutine finish before teardown
		await frames(1)
		t += 1
