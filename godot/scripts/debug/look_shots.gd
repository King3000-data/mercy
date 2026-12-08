extends SceneTree
## Dev-only look capture: teleports through fixed stations and saves 1600x900 frames.
##   godot --path . --position 10000,10000 --resolution 1600x900 -s res://scripts/debug/look_shots.gd -- out=<dir> [world=painted]
## Stations: Porta Franca gate, street, Piazza, Tomas yard, fight lane, wall-walk.

const STATIONS := {"a_gate": 8.0, "b_porta": 30.0, "c_street": 47.0, "d_tomas": 70.0, "e_piazza": 92.0, "f_lane": 165.0, "g_wall": 205.0}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://look/"
	var shot := "shot"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		if a.begins_with("lookname="):
			shot = a.substr(9)
	DirAccess.make_dir_recursive_absolute(out)
	var level: Node = load("res://scenes/slice/slice_level.tscn").instantiate()
	root.add_child(level)
	for i in 200:
		await process_frame
	if level.get("hud"):
		level.hud.visible = false
	for i in 3:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(shot + ".png"))
	print("LOOKSHOT ", shot, " u=", level.player.u, " ", img.get_size())
	if "probe_top" in OS.get_cmdline_user_args():
		_probe_top(root.get_viewport().get_camera_3d())
	quit(0)


## Which geometry projects into the top 12% of the frame between x 35% and 95%? (debug: floating slabs)
func _probe_top(cam: Camera3D) -> void:
	var vp := cam.get_viewport().get_visible_rect().size
	var hits := {}
	for mi in root.find_children("*", "GeometryInstance3D", true, false):
		var g := mi as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var ab: AABB = g.global_transform * g.get_aabb()
		if ab.size.length() > 400.0:
			continue
		var cnt := 0
		for k in 8:
			var c := ab.get_endpoint(k)
			if cam.is_position_behind(c):
				continue
			var s := cam.unproject_position(c)
			if s.y < vp.y * 0.12 and s.x > vp.x * 0.02 and s.x < vp.x * 0.98:
				cnt += 1
		if cnt > 0 and (cam.global_position.distance_to(ab.get_center()) < 40.0):
			var key := "%s <- %s" % [g.get_meta("key", g.name), g.get_parent().name]
			hits[key] = "%s pos=%s size=%s d=%.1f" % [g.get_class(), ab.position.snapped(Vector3.ONE * 0.1), ab.size.snapped(Vector3.ONE * 0.1), cam.global_position.distance_to(ab.get_center())]
	for k in hits:
		print("PROBE_TOP ", k, " ", hits[k])
