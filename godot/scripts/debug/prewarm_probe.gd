extends SceneTree
## Dev: loads a level, captures frame 2 (veil should cover) and the frame after PREWARM, reports.
##   godot --path . --fullscreen -s res://scripts/debug/prewarm_probe.gd -- scene=res://... out=DIR

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var scene := "res://scenes/slice/slice_level.tscn"
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scene="):
			scene = a.substr(6)
		if a.begins_with("out="):
			out = a.substr(4)
	var lv: Node = (load(scene) as PackedScene).instantiate()
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	for i in 2:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/veil.png")
	var n := 0
	while not lv.prewarm_done and n < 600:
		await process_frame
		n += 1
	for i in 30:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/after.png")
	print("PROBE done=%s frames=%d ms=%d veil=%s" % [lv.prewarm_done, n, Time.get_ticks_msec() - t0, lv.has_node("LoadVeil")])
	quit(0)
