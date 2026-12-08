extends TestCase
## v0.5 anti-jitter (Jared: "the fights ... show him acting jittery"). Plays the Corrado fight
## the way a person does (held direction, paced attacks, walking into him) and traces every
## frame with JitterTrace. A fight must not flip facing back and forth at close range, must not
## restart or ping-pong animation clips, must not pop positions, and bodies must stay apart.

var level: Node


func before_each() -> void:
	super.before_each()
	level = load("res://scenes/slice/slice_level.tscn").instantiate()
	get_tree().root.add_child(level)
	await frames(20)


func after_each() -> void:
	for a in ["move_left", "move_right", "attack", "guard"]:
		Input.action_release(a)
	if is_instance_valid(level):
		level.queue_free()
	await frames(2)
	super.after_each()


func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _tap(a: String) -> void:
	Input.action_press(a)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(a)


func _setup(side: float) -> Enemy:
	if level.dialogue:
		level.dialogue.close()
	level.busy = false
	var p: Player = level.player
	p.set_cutscene(false)
	p.max_hp = 99.0
	p.hp = 99.0
	var pu := 209.0 if side > 0 else 214.0
	p.u = pu
	p.y = level.ground_at(pu, 0.0, 0.0)
	p.global_position = p.rail().pos(pu, 0.0, p.y + 0.06)
	level.cam_u = pu
	level.cam_y = p.y
	var idx := -1
	for i in level.ENCOUNTERS.size():
		if level.ENCOUNTERS[i].id == "corrado":
			idx = i
	level._start_encounter(idx)
	await frames(5)
	if level.dialogue:
		level.dialogue.close()
	level.busy = false
	p.set_cutscene(false)
	var e: Enemy = level.boss
	if side < 0:
		e.u = 205.0
		e.y = level.ground_at(205.0, 0.0, 0.0)
		e.global_position = e.rail().pos(205.0, 0.0, e.y + 0.06)
		e.facing = 1.0
	e.max_hp = 999.0
	e.hp = 999.0
	return e


func test_fight_has_no_jitter_either_side() -> void:
	for side in [1.0, -1.0]:
		var e := await _setup(side)
		var p: Player = level.player
		var jt = preload("res://scripts/debug/jitter_trace.gd").new()
		add_child(jt)
		jt.begin("side%d" % int(side), level)
		var min_gap := 99.0
		var t := 0.0
		while t < 9.0:
			if level.busy:
				if level.dialogue:
					level.dialogue.close()
				level.busy = false
				p.set_cutscene(false)
			var du: float = e.u - p.u
			var toward := "move_right" if du > 0 else "move_left"
			Input.action_release("move_left")
			Input.action_release("move_right")
			if t < 3.0 or absf(du) > 1.6:
				# walk into him and keep pushing (overlap pressure), as players do
				Input.action_press(toward)
				await _secs(0.4)
				t += 0.4
			else:
				await _tap("attack")
				await _secs(0.33)
				t += 0.36
			if e.state not in ["yield", "gone"] and p.state != "roll":
				min_gap = minf(min_gap, absf(e.u - p.u))
		Input.action_release("move_left")
		Input.action_release("move_right")
		var m: Dictionary = jt.end()
		jt.queue_free()
		var tag := "side %s" % ("L->R" if side > 0 else "R->L")
		check(m.flips_close_per_s <= 1.0, "%s facing flips at close range %.2f/s <= 1/s (%s)" % [tag, m.flips_close_per_s, m.worst])
		check(m.anim_restarts == 0, "%s no clip restarts within 150 ms (%d, %s)" % [tag, m.anim_restarts, m.worst])
		var boss_pp := 0
		for k in m.worst:
			if str(k).begins_with("corrado:pingpong"):
				boss_pp += int(m.worst[k])
		check(boss_pp <= 1, "%s Corrado clip ping-pong (A-B-A < 250 ms) %d <= 1 (%s)" % [tag, boss_pp, m.worst])
		check(m.steps_over_25cm == 0 and m.max_step < 0.25, "%s no positional pops (max step %.3f m/frame)" % [tag, m.max_step])
		check(m.yaw_reversals <= 2, "%s no turn wobble (%d yaw reversals)" % [tag, m.yaw_reversals])
		check(min_gap >= 0.6, "%s bodies stay apart while pushing (min gap %.2f m)" % [tag, min_gap])
		check(m.cam_jerk <= 2, "%s camera follow without jerks (%d, %s)" % [tag, m.cam_jerk, m.worst])
		for en in level.enemies:
			if is_instance_valid(en):
				en.queue_free()
		level.enemies.clear()
		level.boss = null
		level.active_enc = -1
		level.lock = Vector2(-1, -1)
		await frames(5)
