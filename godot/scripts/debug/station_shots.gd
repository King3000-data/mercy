extends Node
## Dev: station capture. `stations shots=<dir> [at=12,60,100,160,205] [mood=<name>]` warps Elias to
## each rail position, lets lights/moods settle, saves slice_st_<u>.png, quits. Used for
## perspective-vs-ortho and mood lookdev comparisons. Never active in normal play.

var level


func _ready() -> void:
	level = get_parent()
	await get_tree().create_timer(1.5).timeout
	var dir: String = level.args.get("shots", "user://stations/")
	DirAccess.make_dir_recursive_absolute(dir if dir.contains(":") else ProjectSettings.globalize_path(dir))
	var at := String(level.args.get("at", "12,60,100,160,205")).split(",")
	for s in at:
		var u := float(s)
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		var p = level.player
		p.set_cutscene(false)
		p.u = u
		p.y = level.ground_at(u, 0.0, 0.0)
		p.vy = 0.0
		level.cam_u = u
		level.cam_y = p.y
		level.busy = false
		if level.args.has("mood") and level.mood:
			level.mood.set_layer("beat", String(level.args["mood"]), 0.01)
		await get_tree().create_timer(2.0).timeout
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path: String = dir.path_join("slice_st_%03d.png" % int(u))
		img.save_png(path)
		print("STATION ", u, " -> ", path, " mood=", level.mood.current if level.mood else "", " proj=", level.cam.projection, " size=", level.cam.size, " fov=", level.cam.fov, " voff=", level.cam.v_offset, " pdist=", level.cam.global_position.distance_to(level.player.global_position))
	print("STATIONS done")
	get_tree().quit()
