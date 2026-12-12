extends Node
## Scripted smoke run (launch with `-- autotest`): drives the real input actions through the slice,
## takes screenshots to docs/shots/, logs FPS and frame times, then quits. Used for export
## verification and regression shots; never active in normal play.

var level: Node
var t := 0.0
var step := 0
var shots_dir := "res://docs/shots/"
var log_lines: PackedStringArray = []
var frame_ms: Array = []
var held: Array = []
var last_usec := 0
var body_checks := 0
var penetrations := 0
var visibility_checks := 0
var opaque_failures := 0
var check_tick := 0
var stable_targets := {}
var blocked_since := {}

func _physics_process(_dt: float) -> void:
	check_tick += 1
	if check_tick % 15 != 0 or t < 2.0:
		return
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var actors: Array = level.enemies.duplicate()
	actors.append(level.player)
	for actor in actors:
		if not is_instance_valid(actor) or not actor.placed or actor.state == "gone":
			continue
		var shape := CapsuleShape3D.new()
		shape.radius = 0.26
		shape.height = 1.56
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.collision_mask = 1
		q.transform = Transform3D(Basis.IDENTITY, actor.global_position + Vector3.UP * 0.86)
		body_checks += 1
		if not space.intersect_shape(q, 1).is_empty():
			penetrations += 1
			if penetrations < 6:
				print("PHYSICS_FAIL ", actor.name, " u=", actor.u, " pos=", actor.global_position)
	var seen_positions: Dictionary = {}
	for p in level.occlusion.targets():
		var k: Vector3 = p.snapped(Vector3.ONE)
		seen_positions[k] = true
		if not stable_targets.has(k):
			stable_targets[k] = t
		elif t - float(stable_targets[k]) > 0.4:
			visibility_checks += 1
			if level.occlusion.opaque_blockers_for(p) > 0:
				if not blocked_since.has(k):
					blocked_since[k] = t
				elif t - float(blocked_since[k]) > 0.4:
					print("OPAQUE_FAIL position=",p," camera=",level.camera.global_position)
					opaque_failures += 1
			else:
				blocked_since.erase(k)
	# A departed target cannot remain continuously blocked at its old snapped position.
	for k in blocked_since.keys():
		if not seen_positions.has(k):blocked_since.erase(k)


## Wall-clock phase probes (v0.5 perf): process phase (first..last _process), physics phase, per second.
class PhaseProbe extends Node:
	var first := false
	var owner_at: Node
	func _process(_d: float) -> void:
		owner_at._probe(false, first)
	func _physics_process(_d: float) -> void:
		owner_at._probe(true, first)

var _pt0 := 0
var _pf0 := 0
var _pw := 0.0
var _fw := 0.0
var _pn := 0
var _ptick := 0


func _probe(phys: bool, first: bool) -> void:
	var now := Time.get_ticks_usec()
	if phys:
		if first:
			_pf0 = now
		else:
			_fw += (now - _pf0) / 1000.0
		return
	if first:
		_pt0 = now
		return
	_pw += (now - _pt0) / 1000.0
	_pn += 1
	if now - _ptick > 1000000:
		var fik = load("res://scripts/actors/foot_ik.gd")
		var alr = load("res://scripts/actors/anim_layer.gd")
		print("PHASETICK u=%.0f frames=%d proc_wall=%.2f phys_wall=%.2f enem=%d footik=%.2f/%d animlayer=%.2f/%d" % [level.player.u if level.player else -1.0, _pn, _pw / maxi(_pn, 1), _fw / maxi(_pn, 1), level.enemies.size(), fik.perf_us / 1000.0 / maxi(_pn, 1), fik.perf_calls / maxi(_pn, 1), alr.perf_us / 1000.0 / maxi(_pn, 1), alr.perf_calls / maxi(_pn, 1)])
		fik.perf_us = 0
		fik.perf_calls = 0
		alr.perf_us = 0
		alr.perf_calls = 0
		_ptick = now
		_pw = 0.0
		_fw = 0.0
		_pn = 0


func _ready() -> void:
	for f in [true, false]:
		var pp := PhaseProbe.new()
		pp.first = f
		pp.owner_at = self
		pp.process_mode = Node.PROCESS_MODE_ALWAYS
		pp.process_priority = -100000 if f else 100000
		pp.process_physics_priority = -100000 if f else 100000
		get_tree().root.add_child.call_deferred(pp)
	level = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	shots_dir = level.args.get("shots", shots_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if level.args.has("quality"):   # v0.5 perf: measure a preset (0 Low, 1 Medium, 2 High, 3 Ultra)
		Settings.set_quality(int(level.args["quality"]), false)
		if level.world_env:
			Settings.apply_environment(level.world_env.environment)
		for l in level.find_children("*", "Light3D", true, false):
			Settings.apply_light(l)
		print("AUTOTEST quality=", Settings.preset().name)
	# helper #6: the autotest used to force scale 1.0 here, so its FPS numbers measured a native-res
	# render no player ever sees. Now it keeps the active preset's scale + FSR mode (Settings), and
	# only an explicit `scale=` arg overrides it.
	if level.args.has("scale"):
		get_viewport().scaling_3d_scale = float(level.args["scale"])
	else:
		Settings.set_quality(Settings.quality, false)
	print("AUTOTEST render quality=", Settings.preset().name, " scale=", get_viewport().scaling_3d_scale, " mode=", get_viewport().scaling_3d_mode)
	seed(13000310)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
	run.call_deferred()


func _release(a: String) -> void:
	Input.action_release(a)


func _press(a: String) -> void:
	Input.action_press(a)
	held.append(a)


func _release_all() -> void:
	for a in held:
		Input.action_release(a)
	held.clear()


func _tap(a: String) -> void:
	var event := InputEventAction.new()
	event.action = a
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().create_timer(0.08, true, false, true).timeout
	event = InputEventAction.new()
	event.action = a
	event.pressed = false
	Input.parse_input_event(event)


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	_skip_frames = 2   # the GPU readback below stalls the frame; it is QA cost, not game cost
	var img := get_viewport().get_texture().get_image()
	var p := shots_dir + "slice_%s.png" % name
	img.save_png(ProjectSettings.globalize_path(p))
	print("SHOT ", ProjectSettings.globalize_path(p))


var _skip_frames := 0
var _sec_t0 := 0.0
var _sec_n := 0
var _sec_slow := 0
var _sec_max := 0.0
var _added: Array = []
var _last_pipes := Vector4.ZERO

func _pipes() -> Vector4:
	return Vector4(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION))

func _enter_tree() -> void:
	get_tree().node_added.connect(func(n: Node):
		if _added.size() < 40:
			_added.append("%s:%s" % [n.get_class(), n.name]))

func _process(delta: float) -> void:
	t += delta
	if level.player and not level.player.dead:
		level.player.hp = level.player.max_hp
	var now := Time.get_ticks_usec()
	if last_usec > 0:
		var ms := (now - last_usec) / 1000.0
		if _skip_frames > 0:
			_skip_frames -= 1
		else:
			frame_ms.append(ms)
			_sec_n += 1
			if ms > 18.0:
				_sec_slow += 1
			_sec_max = maxf(_sec_max, ms)
			if t - _sec_t0 >= 1.0:
				if _sec_slow > 0:
					print("FTSEC u=%.0f t=%.0f frames=%d slow=%d max=%.1f proc=%.1f phys=%.1f" % [level.player.u if level.player else -1.0, t, _sec_n, _sec_slow, _sec_max, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
				_sec_t0 = t
				_sec_n = 0
				_sec_slow = 0
				_sec_max = 0.0
			if ms > 40.0:
				var pc := _pipes()
				print("HITCH ms=%.1f u=%.1f t=%.1f enemies=%d proc=%.1f phys=%.1f pipes+%s added=%d %s" % [ms, level.player.u if level.player else -1.0, t, level.enemies.size(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, str(pc - _last_pipes), _added.size(), str(_added.slice(0, 6))])
			_last_pipes = _pipes()
	_added.clear()
	last_usec = now


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _p() -> Player:
	return level.player


## Walk right until cond() is true or timeout.
func _walk_until(cond: Callable, timeout: float) -> bool:
	var t0 := t
	_press("move_right")
	while not cond.call() and t - t0 < timeout:
		await get_tree().process_frame
	_release_all()
	if not cond.call():
		print("WALK_BLOCKED pos=", _p().global_position, " u=", _p().u)
		for i in _p().get_slide_collision_count():
			var c := _p().get_slide_collision(i)
			print("COLLIDER ", c.get_collider().get_path(), " normal=", c.get_normal(), " point=", c.get_position())
	return cond.call()


func _advance_dialogue(timeout := 40.0) -> void:
	var t0 := t
	while level.busy and t - t0 < timeout:
		await _tap("attack")
		await _wait(0.25)


func _nearest_enemy() -> Node:
	var best: Node = null
	var bd := 1e9
	for e in level.enemies:
		if is_instance_valid(e) and e.state != "gone":
			var d: float = absf(e.u - _p().u)
			if d < bd:
				bd = d
				best = e
	return best


## Fight the current encounter. mercy: "spare" or "execute" for yielding men.
var _strip_done := false


## clip-strip for before/after comparisons: 16 frames, one every 4 physics frames (~1.07 s)
func _strip_run() -> void:
	for i in 16:
		for k in 4:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var sp := str(level.args.get("strip")).path_join("strip_%02d.png" % i)
		get_viewport().get_texture().get_image().save_png(sp)


## helper #6: the lone/paired roamers (slice_level.ROAMERS) hold the open lane between set pieces and
## are solid, so the walk loop must fight them like a player does (it used to walk into the u9.5
## spearman forever: AUTOTEST stuck u=3.68, 0/7 encounters).
func _roamer_ahead() -> Node:
	for e in level.enemies:
		if not is_instance_valid(e) or not e.has_meta("roamer") or e.state in ["gone", "yield"]:
			continue
		var du: float = e.u - _p().u
		# in the way (ahead, near), or close behind and already fighting him
		if (du > -1.0 and du < 4.5) or (du <= -1.0 and du > -3.0 and e.state in ["windup", "attack"]):
			return e
	return null


func _fight(mercy: String, timeout: float, shot_name := "", demon_shot := "", roamer: Node = null) -> void:
	var t0 := t
	var shot_done := shot_name == ""
	var dshot_done := demon_shot == ""
	var encounter: int = level.active_enc
	var roamer_id := roamer.get_instance_id() if roamer != null else 0
	var target_alive := func() -> bool:
		if roamer_id == 0:
			return level.active_enc == encounter
		# a roamer fight ends when he falls / yields and is dealt with, or a set piece starts
		# (looked up by id: a captured freed Object spams "Lambda capture was freed")
		var r = instance_from_id(roamer_id)
		return r != null and is_instance_valid(r) and r.state != "gone" and level.active_enc < 0 and not level.busy
	var jt: Node = null
	if level.args.has("jitter"):
		jt = preload("res://scripts/debug/jitter_trace.gd").new()
		add_child(jt)
		var csvp := ""
		if str(level.args.get("jitter")) != "" and str(level.args.get("jitter")) != "true":
			csvp = str(level.args.get("jitter")).path_join("fight_%d.csv" % encounter)
		jt.begin("fight_%d" % encounter, level, csvp)
	var strip_left := 12 if (level.args.has("strip") and not _strip_done) else 0
	while target_alive.call() and t - t0 < timeout:
		if strip_left > 0 and _nearest_enemy() != null and str(_nearest_enemy().get("kind")) == "corrado" and absf(_nearest_enemy().u - _p().u) < 2.4 and t - t0 > 4.0:
			_strip_done = true
			strip_left = 0
			_strip_run()
		var e = instance_from_id(roamer_id) if roamer_id != 0 else _nearest_enemy()
		if roamer_id != 0 and (e == null or not is_instance_valid(e)):
			break
		if e == null:
			await _wait(0.1)
			continue
		var du: float = e.u - _p().u
		if e.state in ["yield", "broken"]:
			if not dshot_done and e.state == "broken":
				dshot_done = true
				await shot(demon_shot)
			if absf(du) > 1.8:
				_release_all()
				_press("move_right" if du > 0 else "move_left")
				await _wait(0.1)
				continue
			_release_all()
			if mercy == "execute" and e.state == "yield":
				_p().facing = signf(du) if du != 0 else 1.0
				await _wait(1.1)
				_press("heavy")
				await _wait(0.4)
				_release_all()
				await _wait(1.6)
			else:
				_press("pray")
				await _wait(1.4)
				_release_all()
			continue
		if absf(du) > 1.9:
			# walk in and keep walking for a human-length beat (no 80 ms start/stop pulses)
			var dir_a := "move_right" if du > 0 else "move_left"
			var other := "move_left" if du > 0 else "move_right"
			_release(other)
			_release("guard")
			_press(dir_a)
			await _wait(0.25)
		else:
			_release_all()
			if signf(du) != _p().facing and absf(du) > 0.4:
				# turn round the way a player does: a short tap toward the enemy
				_press("move_right" if du > 0 else "move_left")
				await _wait(0.1)
				_release_all()
			if e.state == "windup" and bool((e.get("atk") as Dictionary).get("unblockable", false)):
				# red-flash blow: roll through it like a player (guarding it is a knockdown)
				await _tap("roll")
				await _wait(0.5)
			elif e.state == "windup" and randf() < 0.5:
				_press("guard")
				await _wait(0.35)
				_release_all()
			else:
				await _tap("attack")
				await _wait(0.3)
				if randf() < (0.6 if str(e.get("kind")) == "shieldbearer" else 0.15):
					await _tap("heavy")
					await _wait(0.3)
			if not shot_done and t - t0 > 2.0:
				shot_done = true
				await shot(shot_name)
	_release_all()
	if jt:
		print("JITTER ", JSON.stringify(jt.end()))
		jt.queue_free()
	print("FIGHT done active_enc=", level.active_enc, " t=", snappedf(t - t0, 0.1), " hp=", _p().hp)


func run() -> void:
	_p().max_hp = 6.0 # scripted smoke replenishes health; this is not a difficulty acceptance run
	_p().heal_full()
	print("AUTOTEST start u=", _p().u)
	await _wait(0.5)
	while level.busy:
		await _wait(0.2)
	await _wait(0.6)
	await shot("01_porta_franca")
	# demo-gaps 2026-12-11: generic walk through the gauntlet (any number of encounters / waves):
	# walk right; stop for the Tomas scene, the cistern shrine and every encounter, in route order.
	var n_enc := 0
	var shrine_done := false
	var t_start := Time.get_ticks_msec()
	var n_roam := 0
	while not level.ended and (Time.get_ticks_msec() - t_start) < 900000:
		var ok := await _walk_until(func(): return level.busy or level.active_enc >= 0 or level.ended or (not shrine_done and absf(_p().u - 134.0) < 1.0) or _roamer_ahead() != null, 60.0)
		if not ok:
			print("AUTOTEST stuck u=", _p().u)
			break
		if level.ended:
			break
		var rm: Node = _roamer_ahead()
		if rm != null and level.active_enc < 0 and not level.busy:
			n_roam += 1
			print("ROAMER ", n_roam, " ", rm.kind, " at u=", snappedf(rm.u, 0.1), " elias u=", snappedf(_p().u, 0.1))
			await _fight("spare", 45.0, "", "", rm)
			if is_instance_valid(rm) and rm.state not in ["gone"]:
				print("ROAMER_UNRESOLVED ", rm.kind, " state=", rm.state, " u=", snappedf(rm.u, 0.1))
				if rm.state == "yield":
					continue
				# a real player can always pass: roll through it (rolls are not solid)
				_tap("roll")
				await _wait(0.6)
			continue
		if not shrine_done and absf(_p().u - 134.0) < 1.0 and level.active_enc < 0 and not level.busy:
			shrine_done = true
			_press("pray")
			await _wait(1.7)
			await shot("06_shrine_save")
			_release_all()
			print("SHRINE saved checkpoint=", SaveSystem.state.get("checkpoint", {}))
			continue
		if level.busy and level.active_enc < 0:
			if not StoryState.flag("slice_tomas_done"):
				print("TOMAS reached u=", _p().u)
				await _wait(3.8)
				await shot("02_tomas_dialogue")
				await _tap("attack")
				await _wait(1.2)
				await _tap("attack")
				await _wait(1.8)
				await shot("03_tomas_portrait2")
				await _advance_dialogue()
				await _wait(0.8)
				await shot("04_sword_card")
			else:
				await _advance_dialogue()
			continue
		if level.active_enc >= 0:
			var id: String = level.ENCOUNTERS[level.active_enc].id
			n_enc += 1
			print("ENC ", n_enc, " ", id, " started u=", snappedf(_p().u, 0.1), " hp=", _p().hp)
			_p().heal_full()   # QA walkthrough, not a difficulty run
			if id == "captain":
				_captain_shots()
				await _advance_dialogue()
				await _wait(0.5)
				await _fight("spare", 240.0, "11_captain")
				print("BOSS captain knockdowns=", level.gate_captain.knockdowns if is_instance_valid(level.gate_captain) else -1, " enc_done=", StoryState.flag("enc_captain"))
				await shot("12_after_boss")
				continue
			if id == "corrado":
				await _advance_dialogue()
				await _wait(0.5)
				_turn_shots()
				await _fight("spare", 220.0, "11_corrado")   # phase 1 (<=60 s) + THE TURN + phase 2
				print("BOSS flags spared=", StoryState.flag("corrado_spared"), " executed=", StoryState.flag("corrado_executed"))
				await shot("12_after_boss")
				continue
			var demon: bool = level.ENCOUNTERS[level.active_enc].get("demon", false)
			if demon:
				await _wait(1.5)
				await shot("07_demon_manifestation")
			await _fight("execute" if id == "remnant_lane" else "spare", 150.0, "05_%02d_%s" % [n_enc, id], "08_demon_broken" if demon else "")
			if demon:
				await _wait(0.4)
				await shot("09_expulsus")
	print("ENCOUNTERS fought=", n_enc, " of ", level.ENCOUNTERS.filter(func(x): return not x.get("mill", false)).size(), " roamers=", n_roam)
	await _wait(2.5)
	await shot("13_end_card")
	_report()
	get_tree().quit(0 if level.ended and penetrations == 0 and opaque_failures == 0 and visibility_checks > 0 else 1)


func _report() -> void:
	var fr: Array = frame_ms.duplicate()
	fr.sort()
	var n := fr.size()
	var avg := 0.0
	for f in fr:
		avg += f
	avg /= maxf(1, n)
	print("PERF frames=%d avg_ms=%.2f p50=%.2f p95=%.2f p99=%.2f max=%.2f fps_log=%s" % [n, avg, fr[n / 2], fr[int(n * 0.95)], fr[int(n * 0.99)], fr[n - 1], str(level.fps_log)])
	print("PHYSICS checks=%d penetrations=%d; OCCLUSION checks=%d opaque_failures=%d" % [body_checks, penetrations, visibility_checks, opaque_failures])
	print("COMPLETE=", level.ended, " boss=", StoryState.flag("enc_captain"), " corrado_mill_untouched=", not StoryState.flag("enc_corrado"))
	print("KARMA ", StoryState.karma, " meter=", StoryState.meter(), " aid=", StoryState.holy_aid())


## Captures THE TURN (beam, Nuccio) and the wounded phase 2 while the boss fight runs.
func _turn_shots() -> void:
	var t := 0.0
	while not level.turn_running and t < 120.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	if not level.turn_running:
		print("TURN never started")
		return
	print("TURN started t=", snappedf(t, 0.1), " hp=", _p().hp)
	await _wait(3.2)
	await shot("11b_turn_beam")
	await _wait(2.6)
	await shot("11c_turn_nuccio")
	while level.turn_running:
		await get_tree().process_frame
	print("TURN done phase=", level.boss.phase if is_instance_valid(level.boss) else -1, " struck=", StoryState.flag("corrado_struck_back"), " waited=", StoryState.flag("corrado_waited"))
	await _wait(4.0)
	await shot("11d_phase2_wounded")


## helper #6: captain fight captures - Corrado's hesitation, the fight, each knockdown (down and
## rising), the final beat at the gate.
func _captain_shots() -> void:
	var gc = level.gate_captain
	if not is_instance_valid(gc):
		print("CAPTAIN no controller")
		return
	var w := 0.0
	while is_instance_valid(gc) and gc.staging and w < 30.0:
		if is_instance_valid(gc.corrado) and gc.corrado.visual.current == "Sword_Attack":
			await _wait(0.9)
			await shot("11a_corrado_hesitates")
			break
		await get_tree().process_frame
		w += get_process_delta_time()
	await _wait(3.0)
	await shot("11b_captain_fight")
	var seen := 0
	var pass_shot := false
	var kd_shot := false
	while is_instance_valid(gc) and not gc.done and w < 260.0:
		# helper #7: a mounted gallop pass mid-charge, and Elias thrown flat / getting up
		if not pass_shot and is_instance_valid(gc.boss) and gc.boss.has_meta("mounted") and gc.boss.state == "attack" and gc.boss.atk.get("name", "") == "ride_down":
			pass_shot = true
			await _wait(0.2)
			await shot("11b2_gallop_pass")
		if not kd_shot and _p().state == "down":
			kd_shot = true
			await _wait(1.0)
			await shot("11b3_elias_down")
			await _wait(0.9)
			await shot("11b4_elias_getup")
		if gc.knockdowns > seen:
			seen = gc.knockdowns
			await _wait(1.0)
			await shot("11c_captain_down_%d" % seen)
			await _wait(1.25)
			await shot("11d_captain_rising_%d" % seen)
		await get_tree().process_frame
		w += get_process_delta_time()
	if is_instance_valid(gc) and gc.done:
		var g := 0.0
		while is_instance_valid(gc) and (gc.grey == null or not gc.grey.arrived()) and g < 10.0:
			await get_tree().process_frame
			g += get_process_delta_time()
		await shot("11e0_grey_mira_gate")
		await _wait(0.8)
		await shot("11e1_grey_wheels")
		await _wait(2.4)
		await shot("11e_captain_final")
