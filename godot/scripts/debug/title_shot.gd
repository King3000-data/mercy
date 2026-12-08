extends SceneTree
## Off-screen title screen capture: -s res://scripts/debug/title_shot.gd -- out=<png>

func _initialize() -> void:
	var out := "user://title.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var menu: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out)
	print("TITLESHOT ", out, " ", img.get_size())
	quit()
