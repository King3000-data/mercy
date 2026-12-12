extends Node
## v0.5 prologue smoke run (`-- autotest` or `-- churchtest`): drives the real input actions through
## the church prologue (Mass, Mira, Tomas, confession, prayer, bell, thieves, door), screenshots each
## beat, then the scene change hands over to the street slice (whose own autotest continues).

var level: Node
var t := 0.0
var shots_dir := "res://docs/shots/"
var held: Array = []
var _mira_done0 := 0   # drama.done size before the last Mira talk (retry when the talk did not open)
var _mira_tries := 0


func _ready() -> void:
	level = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	shots_dir = level.args.get("shots", shots_dir)
	if level.args.has("scale"):
		get_viewport().scaling_3d_scale = float(level.args.get("scale", "1.0"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
	seed(13000310)
	run.call_deferred()


var _last_progress := 0.0
var _stalled := false


## Watchdog (music-helper bug: the prologue hung after "DRAMA rising"): if no beat lands for
## `stall=` seconds (default 180) the run prints where it stuck and quits with code 3.
func _process(delta: float) -> void:
	t += delta
	if not _stalled and t - _last_progress > float(level.args.get("stall", "180")):
		_stalled = true
		var d = level.drama
		print("CHURCHTEST STALL t=%.1f last_beats=%s level.stage=%s drama.stage=%s waiting=%s busy=%s u=%.2f" % [t, str(_beats.slice(-3)), level.stage, d.stage if d else "?", d.waiting if d else "?", level.busy, level.player.u])
		print("CHURCHTEST STALL done=%s player.state=%s cutscene=%s" % [str(d.done.keys()) if d else "?", level.player.state, level.player.get("cutscene")])
		_release_all()
		get_tree().quit(3)
	if level.player and not level.player.dead:
		level.player.hp = level.player.max_hp


func _press(a: String) -> void:
	Input.action_press(a)
	held.append(a)


func _release_all() -> void:
	for a in held:
		Input.action_release(a)
	held.clear()


func _tap(a: String) -> void:
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.08, true, false, true).timeout
	ev = InputEventAction.new()
	ev.action = a
	ev.pressed = false
	Input.parse_input_event(ev)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func shot(name: String) -> void:
	# captures are 16:9 1080p: Windows sometimes maximises the off-screen window mid-run (2560x1369)
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED or DisplayServer.window_get_size() != Vector2i(1920, 1080):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1920, 1080))
		for i in 3:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var p := shots_dir + "church_%s.png" % name
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(p))
	print("SHOT ", ProjectSettings.globalize_path(p))


func _advance(timeout := 60.0) -> void:
	var t0 := t
	while level.busy and t - t0 < timeout:
		await _tap("jump")  # advances lines and picks the focused choice
		await _wait(0.25)


func _walk_to(u: float, timeout := 20.0) -> void:
	var t0 := t
	var p: Player = level.player
	while absf(p.u - u) > 0.35 and t - t0 < timeout:
		_release_all()
		_press("move_right" if u > p.u else "move_left")
		await _wait(0.05)
	_release_all()
	await _wait(0.3)


## `diag`: lighting toggle-one-at-a-time at fixed views (sanctuary 30.5, nave 13). Each variant
## restores the previous before the next, so every capture differs from `base` by one factor.
func diag_check() -> void:
	await _wait(4.0)
	var e: Environment = level.world_env.environment
	var lights: Array = level.find_children("*", "Light3D", true, false)
	var variants := ["base", "no_shadows", "no_omni", "no_spot", "no_dir", "drawn_off", "no_ssao", "no_glow", "no_fog", "no_grade", "no_cards", "scale_1", "shadow_hard"]
	for u in [30.5, 13.0]:
		level.player.u = u
		level.player.y = level.ground_at(u, 0, 0)
		level.cam_u = u
		await _wait(1.5)
		for v in variants:
			var undo: Array = []
			match v:
				"no_shadows":
					for l in lights:
						undo.append([l, "shadow_enabled", l.shadow_enabled])
						l.shadow_enabled = false
				"no_omni", "no_spot", "no_dir":
					var cls: String = {"no_omni": "OmniLight3D", "no_spot": "SpotLight3D", "no_dir": "DirectionalLight3D"}[v]
					for l in lights:
						if l.is_class(cls):
							undo.append([l, "visible", l.visible])
							l.visible = false
				"drawn_off":
					RenderingServer.global_shader_parameter_set("mercy_drawn_world", 0.0)
				"no_ssao":
					undo.append([e, "ssao_enabled", e.ssao_enabled])
					e.ssao_enabled = false
				"no_glow":
					undo.append([e, "glow_enabled", e.glow_enabled])
					e.glow_enabled = false
				"no_fog":
					undo.append([e, "fog_enabled", e.fog_enabled])
					undo.append([e, "volumetric_fog_enabled", e.volumetric_fog_enabled])
					e.fog_enabled = false
					e.volumetric_fog_enabled = false
				"no_grade":
					for n in level.find_children("*", "CanvasLayer", true, false):
						if n.name.to_lower().contains("grade") or n.name.to_lower().contains("mood"):
							undo.append([n, "visible", n.visible])
							n.visible = false
				"no_cards":
					for n in level.find_children("*", "MeshInstance3D", true, false):
						var nm := String(n.name)
						if nm.begins_with("MoonShaft") or nm.contains("Beam") or nm.contains("Halo") or nm.contains("Mote"):
							undo.append([n, "visible", n.visible])
							n.visible = false
				"scale_1":
					var vp := get_viewport()
					undo.append([vp, "scaling_3d_scale", vp.scaling_3d_scale])
					vp.scaling_3d_scale = 1.0
				"shadow_hard":
					RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
					RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			await _wait(0.6)
			await shot("diag_u%04.1f_%s" % [u, v])
			for r in undo:
				r[0].set(r[1], r[2])
			if v == "drawn_off":
				RenderingServer.global_shader_parameter_set("mercy_drawn_world", 1.0)
			if v == "shadow_hard":
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
				RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	print("CHURCHTEST diag done scale=", get_viewport().scaling_3d_scale, " mode=", get_viewport().scaling_3d_mode, " fogvol=", e.volumetric_fog_enabled, " drawn=", RenderingServer.global_shader_parameter_get("mercy_drawn_world"), " lights=", lights.size())
	get_tree().quit()


## `paintcheck`: gameplay-camera shots along the nave for wall-painting placement review, then quit.
func paint_check() -> void:
	await _wait(4.0)
	var us: Array = [0.6, 2.5, 6.0, 9.5, 13.0, 16.5, 20.0, 23.5, 27.0, 30.5, 33.0, 33.8]
	if level.args.has("us"):
		us = Array(String(level.args.us).split(",")).map(func(x): return float(x))
	for u in us:
		level.player.u = u
		level.player.y = level.ground_at(u, 0, 0)
		level.player.placed = false   # move the body too (physics re-derives u from it)
		level.cam_u = u
		await _wait(1.6)
		await shot("paint_u%04.1f" % u)
		var pl = level.player
		print("CHURCHTEST face u=%.1f facing=%.0f roty=%.2f side=%s basisz=%s cam=%s pos=%s state=%s" % [u, pl.facing, pl.visual.rotation.y, pl.rail().side(u), pl.visual.global_transform.basis.z, get_viewport().get_camera_3d().global_position, pl.global_position, pl.state])
	for nm in ["church_candlestick_n", "church_candlestick_s", "church_altar", "AltarCross", "Dossal", "church_pricket_w"]:
		var nd := level.find_child(nm, true, false) as Node3D
		print("CHURCHTEST node %s %s" % [nm, (str(nd.global_position) + " vis=" + str(nd.is_visible_in_tree()) + " scale=" + str(nd.global_transform.basis.get_scale())) if nd else "MISSING"])
	if level.args.has("closeups"):
		await _closeups()
	print("CHURCHTEST paintcheck done")
	get_tree().quit()


## v0.6c review shots (`closeups`): the croce + titulus, the closed west portal, the doors swung
## open on the piazza, and Fra Ugolino's tonsure. Uses the drama's cinematic camera.
func _closeups() -> void:
	var d: ChurchDrama = level.drama
	var plan := [["cross", 25.2, 1.6, 2.6], ["cross_wide", 25.0, 0.9, 0.8], ["doors_closed", 2.2, 0.6, 1.2]]
	for p in plan:
		d.cam_to(p[1], p[2], p[3], true)
		await _wait(1.8)
		await shot("cu_" + p[0])
	# open the doors as P6 leaves them, the outer GLB leaves gone, the bar against the wall
	for lf in d._door_leaves():
		lf.rotation.y = (1.0 if lf.name == "LeafS" else -1.0) * 1.68
	var bar := level.env.find_child("DoorBar", true, false) as Node3D
	if bar:
		bar.transform = Transform3D(Basis(Vector3.FORWARD, -1.2), Vector3(2.45, 1.2, 0.4))
	preload("res://scripts/level/church_ends.gd").portal_broken(level.env)
	if d.outside_glow:
		d.outside_glow.light_energy = 1.4   # as P6 leaves it after the break
	for p in [["doors_open", 2.2, 0.6, 1.2], ["doors_open_close", 1.4, 1.0, 2.4], ["doors_open_wide", 3.5, 0.6, 0.0]]:
		d.cam_to(p[1], p[2], p[3], true)
		await _wait(1.8)
		await shot("cu_" + p[0])
	# Ugolino's tonsure, standing in the nave
	var ug: StageActor = d._spawn("res://assets/characters/anselm/anselm.glb", "ugolino", 6.0, 0.7, Color(0.38, 0.38, 0.36, 0.5))
	d._tonsure(ug)
	ug.visible = true
	ug.face(-1.0, 0.1)
	d.cam_to(6.0, 0.3, 3.2, true)
	await _wait(2.0)
	await shot("cu_ugolino")
	# v0.6d: a true close-up of the tonsure - a temporary camera above and in front of his head
	var ton := ug.find_child("Tonsure", true, false) as Node3D
	if ton:
		var hc := Camera3D.new()
		hc.fov = 35.0
		level.add_child(hc)
		var head := ton.global_position + Vector3(0, -0.05, 0)
		var fwd: Vector3 = ug.model.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0, 0, 1)
		hc.global_position = head + fwd * 0.6 + Vector3(0, 0.5, 0)
		hc.look_at(head, Vector3.UP)
		var prev := get_viewport().get_camera_3d()
		hc.make_current()
		await _wait(0.6)
		await shot("cu_ugolino_tonsure")
		hc.global_position = head + fwd * 0.3 + Vector3(0, 0.8, 0)
		hc.look_at(head, Vector3.UP)
		await _wait(0.3)
		await shot("cu_ugolino_tonsure_top")
		if prev:
			prev.make_current()
		hc.queue_free()
	print("CHURCHTEST closeups done")


var _shot_n := 0
var _beats: Array = []


## Waits (polling each frame) until `cond` holds, then captures `n` frames `dt` apart for frame-step
## review of one-off motion (tweens, falls, exits).
func _seq_watch(tag: String, cond: Callable, n: int, dt: float) -> void:
	while not bool(cond.call()):
		await get_tree().process_frame
	for i in n:
		await shot("seq_%s_%02d" % [tag, i])
		await _wait(dt)


func _on_beat(n: String) -> void:
	_beats.append(n)
	_last_progress = t
	_shot_n += 1
	var tag := "%02d_%s" % [_shot_n, n]
	await _wait(1.1)          # let the eased camera and blends settle: what a player sees
	await shot(tag)


func _hold(a: String, s: float) -> void:
	_press(a)
	await _wait(s)
	_release_all()


func _nearest_enemy() -> Node:
	var best: Node = null
	for e in level.enemies:
		if is_instance_valid(e) and e.state != "gone":
			if best == null or absf(e.u - level.player.u) < absf(best.u - level.player.u):
				best = e
	return best


## v0.5 drama pass: plays the whole prologue (P2-P13) through the real input actions and the
## ChurchDrama `waiting` hooks, with a capture at every staged beat (drama.beat signal).
func run() -> void:
	if level.args.has("diag"):
		await diag_check()
		return
	if level.args.has("paintcheck"):
		await paint_check()
		return
	print("CHURCHTEST start")
	var d: ChurchDrama = level.drama
	d.beat.connect(_on_beat)
	if level.args.has("seq"):   # v0.6b frame-step review: the bead scatter, the truss fall, Anselm's exit
		_seq_watch("beads", func(): return _beats.has("p8_cord"), 12, 0.07)
		_seq_watch("truss", func(): return d.truss != null, 14, 0.06)
	await _wait(1.0)
	await shot("00_title")
	var plan := ["mira", "mira", "mira", "mira", "tomas", "confess", "leave_anselm", "pray"]
	var t_end := t + float(level.args.get("budget", "1500"))
	var fight_shot := false
	while t < t_end:
		var p: Player = level.player
		if d.stage == "leave" and level.stage == "after":
			if level.busy or (level.dialogue and level.dialogue.panel and level.dialogue.panel.visible):
				await _tap("jump")   # bead memory lines (was walking to the next bead mid-dialogue: stall)
				await _wait(0.3)
				continue
			if d.beads.size() > 0:
				await _walk_to(float(d.beads[0].def.u))
				await _tap("interact")
				await _wait(1.0)
				continue
			break
		match d.waiting:
			"hold_pray":
				await _hold("pray", 6.6)
				continue
			"knock":
				await _walk_to(d.waiting_u)
				await _tap("interact")
				await _wait(0.5)
				continue
			"hold_or_attack":
				await _hold("guard", 3.4)
				continue
			"lamp", "candle":
				await _walk_to(d.waiting_u)
				await _tap("interact")
				await _wait(0.5)
				continue
			"cecco":
				await _walk_to(d.waiting_u)
				await _hold("interact", 3.0)
				continue
		if level.busy or (level.dialogue and level.dialogue.panel and level.dialogue.panel.visible):
			await _tap("jump")    # advances lines and picks the focused choice
			await _wait(0.3)
			continue
		if level.stage == "fight" or level.stage == "legion":
			var e := _nearest_enemy()
			if e == null:
				_release_all()
				await _wait(0.1)
				continue
			var du: float = e.u - p.u
			if absf(du) > 1.2:
				_release_all()
				_press("move_right" if du > 0 else "move_left")
				await _wait(0.08)
			else:
				_release_all()
				p.facing = signf(du) if du != 0 else 1.0
				if e.state == "windup":
					await _hold("guard", 0.4)
					if not fight_shot:
						fight_shot = true
						await shot("fight_buckler")
				elif e.state == "yield":
					await _hold("pray", 1.4)
				else:
					await _tap("attack")
					await _wait(0.15)
			continue
		if d.stage == "vigil" and not plan.is_empty():
			var goal: String = plan[0]
			print("CHURCHTEST plan %s u=%.2f done=%s" % [goal, p.u, str(d.done.keys())])
			match goal:
				"mira":
					await _walk_to(d.mira.u + 0.8)
				"tomas":
					await _walk_to(d.tomas.u + 0.5)   # 0.8 overshot the 1.0 m talk radius
				"confess":
					await _walk_to(d.anselm.u - 0.8)
				"leave_anselm":
					await _walk_to(level.ANSELM_U - 5.0)
					plan.pop_front()
					await _wait(1.0)
					continue
				"pray":
					await _walk_to(level.PRAY_U)
					await _hold("pray", 1.8)
					await _wait(1.0)
					if d.stage == "vigil":
						continue
					plan.pop_front()
					continue
			await _tap("interact")
			await _wait(0.8)
			if goal == "confess":
				await _tap("ui_accept")
			if goal == "tomas" and not d.done.has("tomas"):
				continue   # retry the talk until P4 starts
			if goal == "mira" and not d.mira_asleep and d.done.size() == _mira_done0 and _mira_tries < 6:
				_mira_tries += 1
				continue   # she was still walking back from the knock game: try again (p3_song was skipped)
			_mira_done0 = d.done.size()
			_mira_tries = 0
			plan.pop_front()
			continue
		await _wait(0.2)
	_release_all()
	print("CHURCHTEST beats=", _beats)
	print("CHURCHTEST flags let_go=", SaveSystem.state.get("let_go"), " beads=", SaveSystem.state.get("beads", 0), " stage=", level.stage, "/", d.stage)
	await shot("99_end")
	await _walk_to(level.DOOR_U, 30.0)
	print("CHURCHTEST done stage=", level.stage)
	if not level.args.has("stay"):
		await _wait(1.0)
		get_tree().quit(0)
