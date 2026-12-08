extends Node
## v0.5 prologue smoke run (`-- autotest` or `-- churchtest`): drives the real input actions through
## the church prologue (Mass, Mira, Tomas, confession, prayer, bell, thieves, door), screenshots each
## beat, then the scene change hands over to the street slice (whose own autotest continues).

var level: Node
var t := 0.0
var shots_dir := "res://docs/shots/"
var held: Array = []


func _ready() -> void:
	level = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	shots_dir = level.args.get("shots", shots_dir)
	if level.args.has("scale"):
		get_viewport().scaling_3d_scale = float(level.args.get("scale", "1.0"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
	seed(13000310)
	run.call_deferred()


func _process(delta: float) -> void:
	t += delta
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


func run() -> void:
	print("CHURCHTEST start")
	if level.args.has("nomods"):   # diag: render without procedural modifiers
		level.player.visual.layer.active = false
		if level.player.visual.foot:
			level.player.visual.foot.active = false
	if level.args.has("meshdump"):
		for mi in level.player.visual.find_children("*", "MeshInstance3D", true, false):
			print("MESH ", mi.name, " vis=", mi.is_visible_in_tree(), " aabb=", mi.get_aabb().size)
	await _wait(1.0)
	await shot("01_title")
	await _wait(3.6)
	await shot("02_mass")
	await _advance()
	await _walk_to(level.STOUP_U)
	await _tap("interact")
	await _wait(0.6)
	await _walk_to(level.MIRA_U + 0.6)
	await _tap("interact")
	await _wait(1.2)
	await shot("03_mira")
	await _advance()
	await _walk_to(level.TOMAS_AT + 0.6)
	await _tap("interact")
	await _wait(1.2)
	await shot("04_tomas")
	await _advance()
	await _walk_to(level.anselm.global_position.x - 0.8)
	await _tap("interact")
	await _wait(1.5)
	await _tap("ui_accept")
	await _wait(1.0)
	await shot("05_confession")
	await _advance()
	await _walk_to(level.PRAY_U)
	await shot("06_altar")
	print("CHURCH at_altar u=", level.player.u, " state=", level.player.state, " on_ground=", level.player.on_ground, " control=", level.player.control, " busy=", level.busy, " stage=", level.stage)
	_press("pray")
	for k in 8:
		await _wait(0.2)
		if level.args.has("verbose"):
			print("CHURCH praying state=", level.player.state, " hold=", level.player.pray_hold, " pressed=", Input.is_action_pressed("pray"), " ctl=", level.player.control, " clip=", level.player.visual.current)
	_release_all()
	await _wait(1.0)
	print("CHURCH after_pray state=", level.player.state, " hold=", level.player.pray_hold, " stage=", level.stage)
	await shot("07_prayer")
	await _advance()
	await _wait(1.0)
	# fight the thieves: guard on wind-up (buckler), strike otherwise
	var t0 := t
	var shot_done := false
	while level.stage == "fight" and t - t0 < 60.0:
		var best: Node = null
		for e in level.enemies:
			if is_instance_valid(e) and e.state != "gone":
				if best == null or absf(e.u - level.player.u) < absf(best.u - level.player.u):
					best = e
		if best == null:
			await _wait(0.1)
			continue
		var du: float = best.u - level.player.u
		if best.state == "yield":
			_release_all()
			_press("pray")
			await _wait(1.4)
			_release_all()
			continue
		if absf(du) > 1.7:
			_release_all()
			_press("move_right" if du > 0 else "move_left")
			await _wait(0.08)
		else:
			_release_all()
			level.player.facing = signf(du) if du != 0 else 1.0
			if best.state == "windup":
				_press("guard")
				await _wait(0.4)
				_release_all()
				if not shot_done:
					shot_done = true
					await shot("08_buckler")
			else:
				await _tap("attack")
				await _wait(0.15)
	_release_all()
	print("CHURCH fight stage=", level.stage, " t=", snappedf(t - t0, 0.1))
	await _wait(1.0)
	await _advance()
	await shot("09_after")
	await _walk_to(level.DOOR_U, 30.0)
	print("CHURCHTEST done stage=", level.stage, " confessed=", level.confessed, " talked=", level.talked.keys())
