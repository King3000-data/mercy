extends SceneTree
## Dev probe (v0.5 clouds): renders the sky with the v0.4 single-sheet shader (ref) and the new
## layered shader at several times, for colour-identity and seam checks.
##   -s res://scripts/debug/sky_probe.gd -- out=<dir> [ref=res://path/to/old.gdshader]

func _initialize() -> void:
	_run.call_deferred()


func _shot(p: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(p)
	print("SKYSHOT ", p)


func _run() -> void:
	var out := "user://"
	var ref := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("ref="):
			ref = a.substr(4)
	var level: Node = load("res://scenes/slice/slice_level.tscn").instantiate()
	root.add_child(level)
	for i in 240:
		await process_frame
	level.player.control = false
	level.hud.visible = false
	if level.dialogue:
		level.dialogue.visible = false
	var sky: MeshInstance3D = null
	for n in level.find_children("PaintedBackdrop_bd_sky", "MeshInstance3D", true, false):
		sky = n
	if sky == null:
		print("SKYSHOT no sky")
		quit(1)
		return
	for n in level.find_children("PaintedBackdrop_*", "MeshInstance3D", true, false):
		if n != sky:
			n.visible = false
	var m := sky.material_override as ShaderMaterial
	var cam := Camera3D.new()
	cam.far = 40000.0
	cam.fov = 60.0
	level.add_child(cam)
	cam.global_position = level.player.global_position + Vector3.UP * 2.0
	cam.rotation_degrees = Vector3(14, 180.0 - 175.0, 0)
	cam.make_current()
	for f in 8:
		await process_frame
	var new_shader := m.shader
	if ref != "":
		m.shader = load(ref)
		m.set_shader_parameter("scroll_mps", 0.0)
		for f in 4:
			await process_frame
		await _shot(out + "/sky_ref.png")
		m.shader = new_shader
		m.set_shader_parameter("scroll_mps", 6.0)
	for tt in [0.0, 120.0, 600.0, 1800.0]:
		m.set_shader_parameter("time_override", tt)
		for f in 3:
			await process_frame
		await _shot(out + "/sky_t%04d.png" % int(tt))
	quit(0)
