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
	# encounters clamp the player to their arena; skip them unless the fights are wanted (fights=1)
	if not level.args.has("fights"):
		for enc in level.ENCOUNTERS:
			StoryState.set_flag("enc_" + enc.id)
	for s in at:
		var u := float(s)
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		var p = level.player
		p.set_cutscene(false)
		p.u = u
		p.y = level.ground_at(u, 0.0, 0.0)
		p.vy = 0.0
		p._place()   # Actor re-derives u from global_position every step: move the body too
		p.reset_physics_interpolation()
		level.cam_u = u
		level.cam_y = p.y
		level.busy = false
		if level.args.has("mood") and level.mood:
			level.mood.set_layer("beat", String(level.args["mood"]), 0.01)
		_toggle(String(level.args.get("toggle", "")))
		await get_tree().create_timer(2.0).timeout
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path: String = dir.path_join("slice_st_%03d.png" % int(u))
		img.save_png(path)
		print("STATION ", u, " -> ", path, " mood=", level.mood.current if level.mood else "", " proj=", level.cam.projection, " size=", level.cam.size, " fov=", level.cam.fov, " voff=", level.cam.v_offset, " pdist=", level.cam.global_position.distance_to(level.player.global_position))
		# seq=N: N more frames 1 s apart at this station (cloud / smoke motion checks)
		for k in int(level.args.get("seq", "0")):
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("slice_st_%03d_t%02d.png" % [int(u), k + 1]))
	print("STATIONS done")
	get_tree().quit()


## Lighting diagnosis (demo-gaps 2026-12-11): switch ONE suspect off before the capture.
## noomni = hide every Omni/SpotLight3D; noshadow = all light shadows off; nosun = hide directional
## lights; nofx = hide fire/particle/billboard FX; scale1 = 3D scaling 1.0 bilinear off.
func _toggle(t: String) -> void:
	for pat in String(level.args.get("hide", "")).split(",", false):
		for n in get_tree().root.find_children(pat, "Node3D", true, false):
			n.visible = false
			print("HIDE ", n.get_path())
	if t == "":
		return
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		match t:
			"noomni":
				if n is OmniLight3D or n is SpotLight3D:
					n.visible = false
			"noshadow":
				if n is Light3D:
					n.shadow_enabled = false
			"nosun":
				if n is DirectionalLight3D:
					n.visible = false
			"nofx":
				if n is GPUParticles3D or n is CPUParticles3D or String(n.name).begins_with("Fire_") or String(n.name).begins_with("RaidFire"):
					n.visible = false
	if t == "lights" or t == "none":
		var cam := get_viewport().get_camera_3d()
		for l in get_tree().root.find_children("*", "Light3D", true, false):
			if l is DirectionalLight3D or not l.is_visible_in_tree():
				continue
			var dd: float = cam.global_position.distance_to(l.global_position) if cam else -1.0
			var rr: float = l.omni_range if l is OmniLight3D else l.spot_range
			if dd < rr + 30.0:
				print("LIGHT %s d=%.1f range=%.1f e=%.2f shadow=%s path=%s" % [l.get_class(), dd, rr, l.light_energy, l.shadow_enabled, l.get_path()])
	if t == "far500":
		preload("res://scripts/camera/side_on_frame.gd").dev_far = 500.0
	if t == "near05":
		preload("res://scripts/camera/side_on_frame.gd").dev_near = 0.5
	if t == "scale1":
		get_viewport().scaling_3d_scale = 1.0
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	print("TOGGLE ", t)
