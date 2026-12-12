extends TestCase
## v0.5 (Jared: "running too fast one way"). Elias must run at the same ground speed, the same
## rail speed, the same animation rate and a mirrored heading whether he runs left or right, on
## flat street, on cobbles with step-ups, and on the slope near the gate.

var level: Node


func before_each() -> void:
	super.before_each()
	level = load("res://scenes/slice/slice_level.tscn").instantiate()
	get_tree().root.add_child(level)
	await frames(20)


func after_each() -> void:
	for a in ["move_left", "move_right"]:
		Input.action_release(a)
	if is_instance_valid(level):
		level.queue_free()
	await frames(2)
	super.after_each()


func _leg(action: String, secs: float) -> Dictionary:
	var p: Player = level.player
	Input.action_press(action)
	var t := 0.0
	var n := 0
	var g := 0.0
	var ur := 0.0
	var an := 0.0
	var prev: Vector3 = p.global_position
	var prev_u: float = p.u
	var dt := 1.0 / Engine.physics_ticks_per_second
	while t < secs:
		level.lock = Vector2(-1, -1)
		level.busy = false
		if p.state == "cutscene" or not p.control:
			p.set_cutscene(false)
		await get_tree().physics_frame
		t += dt
		var gp: Vector3 = p.global_position
		if t > 0.5:
			g += Vector3(gp.x - prev.x, 0, gp.z - prev.z).length() / dt
			ur += absf(p.u - prev_u) / dt
			an += p.visual.anim.speed_scale
			n += 1
		prev = gp
		prev_u = p.u
	Input.action_release(action)
	var tan: Vector3 = p.rail().tangent(p.u) * p.facing
	var fwd := Vector3(sin(p.visual.rotation.y), 0, cos(p.visual.rotation.y))
	for i in 30:
		await get_tree().physics_frame
	return {"ground": g / n, "urate": ur / n, "anim": an / n, "head": fwd.dot(tan)}


func test_run_speed_and_anim_identical_left_and_right() -> void:
	var p: Player = level.player
	# TOWN-V06: enemies are solid to Elias now (body separation) and roamers hold the lane, so a run
	# into the gate spearman stops short. This test measures locomotion only: empty the lane.
	for enc in level.ENCOUNTERS:
		StoryState.set_flag("enc_" + String(enc.id))
	for r in level._roamers:
		if is_instance_valid(r[0]):
			r[0].queue_free()
	level._roamers.clear()
	for e in level.enemies:
		if is_instance_valid(e):
			e.queue_free()
	level.enemies.clear()
	for k in level._staged:
		for e in level._staged[k]:
			if is_instance_valid(e):
				e.queue_free()
	await frames(2)
	for u0 in [14.0, 30.0, 48.0]:
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		p.set_cutscene(false)
		p.u = u0
		p.vy = 0.0
		p.y = level.ground_at(u0, 0.0, 0.0)
		p.global_position = p.rail().pos(u0, 0.0, p.y + 0.06)
		p.placed = false
		p.vu = 0.0
		await frames(10)
		var r := await _leg("move_right", 1.6)
		var l := await _leg("move_left", 1.6)
		check(r.ground > 4.0 and l.ground > 4.0, "u=%.0f actually ran (R %.2f, L %.2f m/s)" % [u0, r.ground, l.ground])
		check(absf(r.ground - l.ground) / maxf(r.ground, 0.01) < 0.04, "u=%.0f ground speed R %.3f vs L %.3f within 4%%" % [u0, r.ground, l.ground])
		check(absf(r.urate - l.urate) / maxf(r.urate, 0.01) < 0.04, "u=%.0f rail speed R %.3f vs L %.3f within 4%%" % [u0, r.urate, l.urate])
		check(absf(r.anim - l.anim) < 0.03, "u=%.0f run animation rate R %.3f vs L %.3f" % [u0, r.anim, l.anim])
		check(r.head > 0.9 and l.head > 0.9, "u=%.0f faces the run direction both ways (R %.2f, L %.2f)" % [u0, r.head, l.head])
