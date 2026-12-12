extends Node
## Fire/smoke QA in the REAL levels (env-assets helper). Instances slice_level or church_level as a
## child, freezes the story, warps Elias to each station, measures frame time from the gameplay camera
## (vsync off, after warm-up, readback frames excluded) and saves the gameplay frame, then a zoom
## sequence on the nearest fire.
##   Godot --path godot --fullscreen res://scenes/env_test/fire_level_probe.tscn -- level=slice us=50,84,141 out=<dir>
const LEVELS := {"slice": "res://scenes/slice/slice_level.tscn", "church": "res://scenes/church/church_level.tscn"}
var args := {}
var level: Node
var out := "user://fire_level_probe"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() == 2 else "1"
	out = args.get("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	StoryState.set_flag("slice_intro_seen")
	StoryState.set_flag("slice_tomas_done")
	var which: String = args.get("level", "slice")
	level = (load(LEVELS[which]) as PackedScene).instantiate()
	add_child(level)
	_run.call_deferred(which)


func _hide_ui() -> void:
	for n in level.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false


func _count() -> String:
	var lights := 0
	var shadowed := 0
	for l in level.find_children("*", "OmniLight3D", true, false):
		if (l as OmniLight3D).is_visible_in_tree():
			lights += 1
			if (l as OmniLight3D).shadow_enabled:
				shadowed += 1
	var parts := 0
	var amount := 0
	for p in level.find_children("*", "GPUParticles3D", true, false):
		if (p as GPUParticles3D).is_visible_in_tree():
			parts += 1
			amount += (p as GPUParticles3D).amount
	var fires := level.find_children("RaidFire*", "", false, false).size()
	return "omni=%d shadowed=%d particle_systems=%d particles=%d raid_fires=%d" % [lights, shadowed, parts, amount, fires]


func _frames(n: int) -> Array:
	var s: Array = []
	var last := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		s.append((now - last) / 1000.0)
		last = now
	s.sort()
	return s


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")


func _warp(u: float) -> void:
	if "busy" in level:
		level.busy = true
	level.player.set_cutscene(true)
	level.player.u = u
	level.player.y = level.ground_at(u, 0, 0)
	level.player._place()
	level.cam_u = u


func _dump() -> void:
	var pat := RegEx.create_from_string("(?i)smoke|ribbon|sky|cloud|haze|fire|flame|shimmer|ash|ember|streak|wind")
	for gi in level.find_children("*", "GeometryInstance3D", true, false):
		var g := gi as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var paths: Array = []
		var mats: Array = [g.material_override]
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var mm := (g as MeshInstance3D).mesh
			for s in mm.get_surface_count():
				mats.append(mm.surface_get_material(s))
		if g is GPUParticles3D:
			mats.append((g as GPUParticles3D).process_material)
			if (g as GPUParticles3D).draw_pass_1:
				mats.append((g as GPUParticles3D).draw_pass_1.surface_get_material(0))
		for m in mats:
			if m is ShaderMaterial and (m as ShaderMaterial).shader:
				paths.append((m as ShaderMaterial).shader.resource_path.get_file())
		var key := str(g.get_path()) + " " + " ".join(paths)
		if pat.search(key):
			print("DUMP ", g.get_class(), " ", level.get_path_to(g), " shaders=", paths, " pos=", g.global_position.snapped(Vector3.ONE * 0.1), " aabb=", g.get_aabb().size.snapped(Vector3.ONE * 0.1))


func _run(which: String) -> void:
	await get_tree().create_timer(7.0).timeout
	if args.has("dump"):
		_dump()
	if args.has("hide"):
		for pat in str(args.hide).split(","):
			for n in level.find_children(pat, "", true, false):
				(n as Node3D).visible = false
				print("HID ", level.get_path_to(n))
	if level.get("clock"):
		level.clock.set_meta("frozen", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if args.has("scale"):
		get_viewport().scaling_3d_scale = float(args.scale)
	var gpu := RenderingServer.get_video_adapter_name()
	print("FIREPROBE level=", which, " gpu=", gpu, " res=", get_viewport().get_visible_rect().size, " scale=", get_viewport().scaling_3d_scale, " quality=", Settings.quality if Settings.get("quality") != null else "?")
	var us: PackedStringArray = str(args.get("us", "50,84,141" if which == "slice" else "10.5,27,29")).split(",")
	for su in us:
		var u := float(su)
		_warp(u)
		_hide_ui()
		for i in 120:
			await get_tree().process_frame
		var s: Array = await _frames(300)
		var med: float = s[s.size() / 2]
		var p90: float = s[int(s.size() * 0.9)]
		var p99: float = s[int(s.size() * 0.99)]
		print("FIREPERF u=%.1f median_ms=%.2f p90_ms=%.2f p99_ms=%.2f fps_med=%.1f %s" % [u, med, p90, p99, 1000.0 / med, _count()])
		await _save("%s_u%s_game" % [which, su])
	# zoom sequences on fires near the first station
	var targets: Array = []
	if which == "slice":
		for h in level.find_children("RaidFire*", "", false, false):
			targets.append(h)
	else:
		for f in level.get("flames"):
			targets.append(f)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var picked := 0
	for t in targets:
		if picked >= int(args.get("zooms", "3")):
			break
		var node := t as Node3D
		if node == null:
			continue
		var c := node.global_position
		var parts := node.find_children("*", "GPUParticles3D", true, false)
		var roof: Node3D = node.get_child(0) if node.get_child_count() > 0 else node
		if which == "slice":
			c = roof.global_position + Vector3.UP * 1.8
		var dist := 9.0 if which == "slice" else 0.9
		var side: Vector3 = level.rail.side(level.player.u) if which == "slice" else Vector3(0, 0, 1)
		_warp(level.rail.closest_u(c, level.player.u) if which == "slice" else level.player.u)
		cam.global_position = c + side.normalized() * dist + Vector3.UP * (1.0 if which == "slice" else 0.1)
		cam.look_at(c)
		cam.make_current()
		_hide_ui()
		for i in 60:
			await get_tree().process_frame
		for f in 6:
			await _save("%s_zoom%d_f%d" % [which, picked, f])
			await get_tree().create_timer(0.15).timeout
		print("FIREZOOM ", picked, " ", node.name, " at ", c, " parts=", parts.size())
		picked += 1
	get_tree().quit()
