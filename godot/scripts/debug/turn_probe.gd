extends Node
## Dev: THE TURN probe. `turnprobe shots=<dir> [nolight] [noglow] [noemit] [noparts]` starts the
## Corrado encounter, fires THE TURN directly and captures it at fixed times. Diagnoses the beam's
## lighting/glow. Never active in normal play.

var level


func _ready() -> void:
	level = get_parent()
	await get_tree().create_timer(1.5).timeout
	var dir: String = level.args.get("shots", "user://turnprobe/")
	DirAccess.make_dir_recursive_absolute(dir)
	var p = level.player
	p.set_cutscene(false)
	level.busy = false
	p.u = 214.0
	p.vy = 0.0
	p.y = level.ground_at(p.u, 0.0, 0.0)
	p._place()   # e1: without this the Actor re-derived u from its old body position (u=4.8)
	p.reset_physics_interpolation()
	level.cam_u = p.u
	level.cam_y = p.y
	await get_tree().create_timer(0.5).timeout
	for i in level.ENCOUNTERS.size():
		if level.ENCOUNTERS[i].id == "corrado":
			level._start_encounter(i)
	var t := 0.0
	while not is_instance_valid(level.boss) and t < 15.0:
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		await get_tree().process_frame
		t += get_process_delta_time()
	for i in 40:
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		await get_tree().process_frame
	print("TURNPROBE boss=", is_instance_valid(level.boss), " u=", p.u, " boss_u=", level.boss.u if is_instance_valid(level.boss) else -1.0)
	if not is_instance_valid(level.boss):
		get_tree().quit(1)
		return
	level.busy = false
	level.mercy_choice_override = "wait"
	level._start_turn()
	var a: Array = level.args.keys()
	var at := [1.5, 3.5, 5.5, 8.0, 12.0, 16.0, 20.0]
	var last := 0.0
	for k in at.size():
		await get_tree().create_timer(at[k] - last).timeout
		last = at[k]
		if is_instance_valid(level.beam_root):
			for c in level.beam_root.get_children():
				if c is OmniLight3D and a.has("nolight"):
					c.visible = false
				if c is MeshInstance3D and a.has("noemit"):
					(c.material_override as StandardMaterial3D).emission_enabled = false
				if c is CPUParticles3D and a.has("noparts"):
					c.visible = false
		if a.has("noglow") and level.world_env:
			level.world_env.environment.glow_enabled = false
		await RenderingServer.frame_post_draw
		var path: String = dir.path_join("turn_%02d.png" % k)
		get_viewport().get_texture().get_image().save_png(path)
		print("TURNSHOT ", at[k], " running=", level.turn_running, " mood=", level.mood.current if level.mood else "")
	print("TURNPROBE done")
	get_tree().quit()
