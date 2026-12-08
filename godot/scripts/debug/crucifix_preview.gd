extends SceneTree
## Close-up check renders of the wayside crucifix (scripts/world/crucifix.gd).
## godot --path . --position 10000,10000 --resolution 1200x1200 -s res://scripts/debug/crucifix_preview.gd -- out=<dir>

func _init() -> void:
	var out := "user://crucifix"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var cross: Node3D = preload("res://scripts/world/crucifix.gd").wayside(root, 3.2)
	root.add_child(cross)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var views := [["full", Vector3(0, 2.0, 5.2), Vector3(0, 1.85, 0), 40.0],
		["corpus", Vector3(0.0, 2.25, 2.3), Vector3(0, 2.15, 0), 36.0],
		["three_q", Vector3(1.9, 2.4, 1.9), Vector3(0, 2.2, 0), 34.0],
		["side", Vector3(2.6, 2.3, 0.0), Vector3(0, 2.2, 0), 34.0]]
	for v in views:
		cam.fov = v[3]
		await process_frame
		cam.look_at_from_position(v[1], v[2])
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png(out + "/crucifix_%s.png" % v[0])
		print("SAVED ", out + "/crucifix_%s.png" % v[0])
	quit()
