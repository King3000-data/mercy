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
	quit(0)
