extends SceneTree
## Off-screen title screen capture: -s res://scripts/debug/title_shot.gd -- out=<png> [wait=3.2] [end=1]
## end=1 captures the SliceHud end card instead of the menu.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://title.png"
	var wait := 3.2
	var end := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("wait="):
			wait = float(a.substr(5))
		elif a == "end=1":
			end = true
	if end:
		var hud: Node = load("res://scripts/ui/slice_hud.gd").new()
		root.add_child(hud)
		await process_frame
		hud.end_card("End of the demo", "Corrado lives, and owes you a son.", 8.0)
	else:
		var menu: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(menu)
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out)
	print("TITLESHOT ", out, " ", img.get_size())
	quit()
