extends SceneTree
## Optional off-screen visual audit: actual ManuscriptVitals renderer, not a mock portrait layout.
## godot --path godot --position 10000,10000 --script res://tests/hud_faces_visual.gd -- output=C:/.../hud_render.png
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1600, 900)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.13, 0.17)
	bg.size = Vector2(1600, 900)
	root.add_child(bg)
	var ratios := [1.0, 0.55, 0.25, 0.10]
	for row in 4:
		for col in 8:
			var slot := Control.new()
			slot.position = Vector2(col * 200, row * 225)
			slot.size = Vector2(200, 200)
			slot.clip_contents = true
			root.add_child(slot)
			var v := ManuscriptVitals.new()
			v.path_override = EliasFaces.PATHS[row]
			slot.add_child(v)
			v.set_values(ratios[col / 2] * 100, 100, 1.0, 3, 3)
			if col % 2:
				v.damage_fx(0.1)
				v.shake = 0.0
				v.flash = 0.0
				v._tint = 0.0
				v._update_face(0.0)
			else:
				v._process(0.3)
			v.set_process(false)
			var label := Label.new()
			label.text = "%s %s%s" % [v.face_look, v.face_tier, " OUCH" if col % 2 else ""]
			label.position = Vector2(col * 200 + 8, row * 225 + 184)
			label.add_theme_font_size_override("font_size", 13)
			root.add_child(label)
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var output := "user://hud_faces_render.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("output="):
			output = arg.trim_prefix("output=")
	var result := root.get_texture().get_image().save_png(output)
	print("HUD_VISUAL path=", output, " error=", result)
	quit(result)
