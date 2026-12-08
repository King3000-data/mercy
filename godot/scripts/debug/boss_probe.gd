extends Node
## v0.5 boss QA (lead review #4). Plays the Corrado fight many times with different player
## strategies, from both sides of the boss, and measures what a player would see as glitches:
## body overlap (clipping), sliding (moving while an idle clip plays), snapping (per-frame jumps
## in position / heading), stuck states, out-of-arena positions, whiffs / phantom hits (hit
## distance vs sword reach), telegraph lengths, repeats, camera framing.
## Works in the exported build:  MERCY.exe -- bossprobe runs=12 [shots=<dir>]

var level: Node
var held: Array = []
var runs := 12
var shots_dir := ""
var report: Array = []


func _ready() -> void:
	level = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	runs = int(level.args.get("runs", "12"))
	shots_dir = str(level.args.get("shots", ""))
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
	seed(int(level.args.get("seed", "1300")))
	run.call_deferred()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _press(a: String) -> void:
	if not held.has(a):
		Input.action_press(a)
		held.append(a)


func _release(a: String) -> void:
	if held.has(a):
		Input.action_release(a)
		held.erase(a)


func _release_all() -> void:
	for a in held:
		Input.action_release(a)
	held.clear()


func _tap(a: String) -> void:
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ev = InputEventAction.new()
	ev.action = a
	ev.pressed = false
	Input.parse_input_event(ev)


func _shot(name: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	var p := shots_dir.path_join("boss_%s.png" % name)
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(p))
	print("SHOT ", p)


func _corrado_index() -> int:
	for i in level.ENCOUNTERS.size():
		if level.ENCOUNTERS[i].id == "corrado":
			return i
	return -1


func _clear_enemies() -> void:
	for e in level.enemies:
		if is_instance_valid(e):
			e.queue_free()
	level.enemies.clear()
	level.boss = null
	level.active_enc = -1
	level.lock = Vector2(-1, -1)


func run() -> void:
	await _wait(1.0)
	while level.busy:
		if level.dialogue:
			level.dialogue.close()
		level.busy = false
	await _wait(0.3)
	var strategies: Array = str(level.args.get("strats", "guard,parry,roll,aggro,mixed,passive")).split(",")
	for r in runs:
		var strat: String = strategies[r % strategies.size()]
		var side := "left" if (r / strategies.size()) % 2 == 0 else "right"
		await _one_fight(r, strat, side)
	var tot := {}
	for rep in report:
		for k in rep:
			if typeof(rep[k]) in [TYPE_INT, TYPE_FLOAT] and k != "run":
				tot[k] = tot.get(k, 0.0) + float(rep[k])
	print("BOSSPROBE_TOTAL ", JSON.stringify(tot))
	get_tree().quit(0)


func _one_fight(r: int, strat: String, side: String) -> void:
	_release_all()
	_clear_enemies()
	await _wait(0.2)
	var p: Player = level.player
	p.heal_full()
	p.max_hp = 99.0
	p.hp = 99.0
	p.dead = false
	p.last_defense = ""
	p.set_cutscene(false)
	# The real arena: lock [199, 219], Corrado spawns at 216. "right" = Elias starts on the far
	# side so the boss fights facing left.
	var pu := 209.0 if side == "left" else 214.0
	p.u = pu
	p.y = level.ground_at(pu, 0.0, 0.0)
	p.global_position = p.rail().pos(pu, 0.0, p.y + 0.06)
	level.cam_u = pu
	level.cam_y = p.y
	p.reset_physics_interpolation()
	p.facing = 1.0 if side == "left" else -1.0
	await _wait(0.3)
	level._start_encounter(_corrado_index())
	var e: Enemy = level.boss
	if side == "right":
		e.u = 204.0
		e.y = level.ground_at(204.0, 0.0, 0.0)
		e.global_position = e.rail().pos(204.0, 0.0, e.y + 0.06)
		e.reset_physics_interpolation()
		e.facing = 1.0
	# skip the intro lines
	for i in 60:
		if not level.busy:
			break
		await _tap("attack")
		await _wait(0.12)
	if level.busy:
		if level.dialogue:
			level.dialogue.close()
		level.busy = false
		p.set_cutscene(false)
	var m := {"run": r, "strategy": strat, "side": side, "frames": 0, "overlap_frames": 0,
		"slide_frames_boss": 0, "slide_frames_player": 0, "snap_pos": 0, "snap_yaw": 0,
		"out_of_arena": 0, "stuck_boss": 0, "stuck_player": 0, "attacks": 0, "hits_landed": 0,
		"blocked": 0, "parried": 0, "unblockable_hits": 0, "whiff_in_reach": 0,
		"hit_dist_max": 0.0, "hit_dist_min": 99.0, "min_windup": 99.0, "repeats3": 0,
		"offscreen_frames": 0, "boss_behind_on_hit": 0, "result": "timeout", "secs": 0.0}
	var t := 0.0
	var prev_bpos: Vector3 = e.global_position
	var prev_ppos: Vector3 = p.global_position
	var prev_byaw: float = e.visual.global_rotation.y
	var prev_state: String = e.state
	var state_t := 0.0
	var pstate_t := 0.0
	var prev_pstate: String = p.state
	var moves: Array = []
	var windup_t := 0.0
	var hp_prev: float = p.hp
	var shot_done := false
	var think := 0.0
	var dt := 1.0 / Engine.physics_ticks_per_second
	while t < 70.0:
		await get_tree().physics_frame
		t += dt
		if not is_instance_valid(e) or e.state in ["yield", "gone"]:
			m.result = "yield"
			break
		if level.busy:
			# phase-change lines: skip
			await _tap("attack")
			continue
		m.frames += 1
		if level.args.has("verbose") and m.frames % 60 == 0:
			print("BPV t=%.1f p.u=%.2f e.u=%.2f pst=%s est=%s ctl=%s sword=%s php=%.1f ehp=%.1f lock=%s pf=%s ef=%s" % [t, p.u, e.u, p.state, e.state, p.control, p.has_sword, p.hp, e.hp, level.lock, p.facing, e.facing])
		var du: float = e.u - p.u
		var bpos: Vector3 = e.global_position
		var ppos: Vector3 = p.global_position
		# --- metrics ---
		if absf(du) < 0.55 and p.state != "roll" and e.state not in ["yield", "broken"]:
			m.overlap_frames += 1
		var bclip: String = str(e.visual.current)
		var bspeed := Vector3(bpos.x - prev_bpos.x, 0, bpos.z - prev_bpos.z).length() / dt
		if bspeed > 0.9 and bclip in ["Sword_Idle", "Idle"] and e.state == "approach":
			m.slide_frames_boss += 1
		var pspeed := Vector3(ppos.x - prev_ppos.x, 0, ppos.z - prev_ppos.z).length() / dt
		if pspeed > 0.9 and str(p.visual.current) in ["Sword_Idle", "Idle"] and p.state in ["idle", "guard"] and p.on_ground:
			m.slide_frames_player += 1
		if bpos.distance_to(prev_bpos) > 0.45 or ppos.distance_to(prev_ppos) > 0.45:
			m.snap_pos += 1
		var yaw: float = e.visual.global_rotation.y
		if absf(wrapf(yaw - prev_byaw, -PI, PI)) > 0.7:
			m.snap_yaw += 1
		if e.u < 198.9 or e.u > 219.1 or p.u < 198.9 or p.u > 219.1:
			m.out_of_arena += 1
		if e.state == prev_state:
			state_t += dt
		else:
			if prev_state == "windup" and e.state == "attack":
				m.min_windup = minf(m.min_windup, windup_t)
			state_t = 0.0
			if e.state == "windup":
				m.attacks += 1
				moves.append(str(e.atk.get("name", "?")))
				if moves.size() >= 3 and moves[-1] == moves[-2] and moves[-2] == moves[-3]:
					m.repeats3 += 1
				windup_t = 0.0
		if e.state == "windup":
			windup_t += dt
		if state_t > 5.0 and e.state not in ["idle", "approach"]:
			m.stuck_boss += 1
			state_t = 0.0
		if e.state == "approach" and state_t > 9.0:
			m.stuck_boss += 1
			state_t = 0.0
		if p.state == prev_pstate:
			pstate_t += dt
		else:
			pstate_t = 0.0
		if pstate_t > 4.0 and p.state not in ["idle", "run", "guard", "jump"]:
			m.stuck_player += 1
			pstate_t = 0.0
		prev_pstate = p.state
		prev_state = e.state
		# outcomes of every blow that reached Elias (read from the player, so parries that turn
		# the attacker into "stagger" on the same frame are counted too)
		if p.last_defense != "":
			var hd := absf(du)
			m.hit_dist_max = maxf(m.hit_dist_max, hd)
			m.hit_dist_min = minf(m.hit_dist_min, hd)
			match p.last_defense:
				"parry":
					m.parried += 1
				"block":
					m.blocked += 1
				"unblockable":
					m.unblockable_hits += 1
				_:
					m.hits_landed += 1
			if signf(-du) != e.facing:
				m.boss_behind_on_hit += 1
			p.last_defense = ""
		if e.state == "recover" and not e.atk_hit and absf(du) < float(e.atk.get("reach", 2.0)) - 0.3 and p.state not in ["roll"] and state_t < dt * 1.5:
			m.whiff_in_reach += 1
		var cam := get_viewport().get_camera_3d()
		if cam:
			var vp := get_viewport().get_visible_rect().size
			for q in [ppos + Vector3.UP, bpos + Vector3.UP]:
				var sp := cam.unproject_position(q)
				if cam.is_position_behind(q) or sp.x < 0.04 * vp.x or sp.x > 0.96 * vp.x or sp.y < 0.0 or sp.y > vp.y:
					m.offscreen_frames += 1
					break
		prev_bpos = bpos
		prev_ppos = ppos
		prev_byaw = yaw
		hp_prev = p.hp
		if not shot_done and t > 6.0 and e.state == "windup" and e.atk.get("unblockable", false):
			shot_done = true
			await _shot("%02d_%s_%s_redflash" % [r, strat, side])
		# --- player bot ---
		think -= dt
		if think > 0.0:
			continue
		think = 0.05
		_drive(strat, p, e, du)
	_release_all()
	m.secs = snappedf(t, 0.1)
	m.boss_hp_left = snappedf(e.hp if is_instance_valid(e) else 0.0, 0.1)
	m.player_hp_lost = snappedf(99.0 - p.hp, 0.1)
	m.moves = ",".join(moves)
	report.append(m)
	print("BOSSPROBE ", JSON.stringify(m))
	await _shot("%02d_%s_%s_end" % [r, strat, side])


func _drive(strat: String, p: Player, e: Enemy, du: float) -> void:
	var dist := absf(du)
	var toward := "move_right" if du > 0 else "move_left"
	var away := "move_left" if du > 0 else "move_right"
	var unbl: bool = e.state == "windup" and e.atk.get("unblockable", false)
	var wt: float = float(e.atk.get("windup", 0.5)) if e.state == "windup" else 0.0
	var left_in_windup: float = wt - e.st_t
	_release(toward)
	_release(away)
	var s := strat
	if s == "mixed":
		s = ["guard", "parry", "roll", "aggro"][randi() % 4]
	if s == "passive":
		# stand still holding guard: does the boss ever get stuck or clip into a static player?
		if not unbl:
			_press("guard")
		else:
			_release("guard")
			if left_in_windup < 0.3:
				_tap("roll")
		return
	if dist > 2.0:
		_release("guard")
		_press(toward)
		return
	match s:
		"aggro":
			_release("guard")
			if p.state in ["idle", "run", "attack"]:
				_tap("attack")
		"guard":
			if e.state in ["windup", "attack"] and not unbl:
				_press("guard")
			elif unbl and left_in_windup < 0.35:
				_release("guard")
				_press(toward)
				_tap("roll")
			else:
				_release("guard")
				if e.state in ["recover", "stagger"] and p.state in ["idle", "run"]:
					_tap("attack")
		"parry":
			if e.state == "windup" and not unbl and left_in_windup < 0.12:
				_press("guard")
			elif unbl and left_in_windup < 0.3:
				_release("guard")
				_press(toward)
				_tap("roll")
			elif e.state not in ["windup", "attack"]:
				_release("guard")
				if e.state in ["recover", "stagger"] and p.state in ["idle", "run"]:
					_tap("attack")
		"roll":
			_release("guard")
			if e.state == "windup" and left_in_windup < 0.3:
				_press(toward)
				_tap("roll")
			elif e.state in ["recover", "stagger"] and p.state in ["idle", "run"]:
				_tap("attack")
