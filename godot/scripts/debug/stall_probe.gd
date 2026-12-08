extends SceneTree
## Dev probe: why does Elias not move / stall at some u? Prints state each 0.25 s while running.
##   -s res://scripts/debug/stall_probe.gd -- u=<u> dir=right|left secs=2

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	var level: Node = load("res://scenes/slice/slice_level.tscn").instantiate()
	root.add_child(level)
	for i in 30:
		await process_frame
	var p = level.player
	p.u = float(a.get("u", "30"))
	if level.dialogue: level.dialogue.close()
	p.set_cutscene(false)
	p.placed = false
	for i in 10:
		await physics_frame
	var act := "move_" + str(a.get("dir", "right"))
	Input.action_press(act)
	for i in int(float(a.get("secs", "2")) * 60):
		level.lock = Vector2(-1, -1)
		level.busy = false
		if p.state == "cutscene":
			p.set_cutscene(false)
		await physics_frame
		if i % 15 == 0:
			var col := ""
			var c = p.get_last_slide_collision()
			if c:
				col = "%s n=%s" % [c.get_collider().name if c.get_collider() else "?", c.get_normal()]
			print("STALL i=%d u=%.2f vu=%.2f state=%s control=%s on_ground=%s y=%.2f ground=%.2f busy=%s dlg=%s col=%s" % [i, p.u, p.vu, p.state, p.control, p.on_ground, p.global_position.y, p.ground_y(), level.busy, level.dialogue.visible if level.dialogue else "-", col])
	quit(0)
