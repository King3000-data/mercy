extends SceneTree
## Dev probe (v0.5): close-up of Elias's buckler in idle / guard / run, facing right and left.
##   godot --path . -s res://scripts/debug/buckler_shot.gd -- out=<dir>

func _initialize() -> void:
	_run.call_deferred()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)


func _run() -> void:
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var level: Node = load("res://scenes/slice/slice_level.tscn").instantiate()
	root.add_child(level)
	for i in 720:
		await process_frame
	var p = level.player
	p.control = false
	var cam := Camera3D.new()
	cam.fov = 40.0
	level.add_child(cam)
	for f in [1.0, -1.0]:
		for mode in ["idle", "guard"]:
			p.facing = f
			if mode == "guard":
				p._start_guard()
			else:
				p._to_free()
			for i in 40:
				if mode == "guard":
					p.state = "guard"
					p.st_t = 0.5
				await physics_frame
			var c: Vector3 = p.center() + Vector3.UP * 0.15
			if p.buckler:
				var fy: Vector3 = p.buckler.global_transform.basis.y.normalized()
				var bp: Vector3 = p.buckler.global_position
				print("BUCKLER %s f=%d face.dot(fwd)=%.2f face.y=%.2f fwd_off=%.2f up_off=%.2f lat_off=%.2f" % [mode, int(p.facing), fy.dot(p.world_dir()), fy.y, (bp - p.center()).dot(p.world_dir()), bp.y - p.center().y, (bp - p.center()).dot(p.level.rail.side(p.u))])
			var side: Vector3 = p.level.rail.side(p.u) if p.level.has_method("get") and p.level.get("rail") else Vector3.BACK
			cam.global_position = c + side * -3.0 + Vector3.UP * 0.2
			cam.look_at(c, Vector3.UP)
			cam.make_current()
			await process_frame
			await _shot("%s/buckler_%s_%s.png" % [out, mode, "R" if f > 0 else "L"])
			# second angle from the camera side opposite
			cam.global_position = c + p.world_dir() * 2.6 + side * 1.2 + Vector3.UP * 0.2
			cam.look_at(c, Vector3.UP)
			await process_frame
			await _shot("%s/buckler_%s_%s_back.png" % [out, mode, "R" if f > 0 else "L"])
	print("BUCKLERSHOT done")
	quit(0)
