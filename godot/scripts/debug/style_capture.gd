extends Node
## Captures the real playable slice, not a stand-alone beauty scene.
var level: Node
func _ready() -> void:
	level = get_parent()
	run.call_deferred()
func run() -> void:
	level.busy = true
	level.player.set_cutscene(true)
	level.clock.set_meta("frozen", true)
	await get_tree().create_timer(5.0).timeout
	level.hud.card_root.modulate.a = 0.0
	level.hud.toast_lbl.text = ""
	var u := float(level.args.get("warp", "25"))
	if level.args.has("wallshot"):
		level.style_fork.enter()
		u = float(level.args.wallshot)
	level.player.u = u
	level.player.y = level.ground_at(u, 0, 0)
	level.player._place()
	if not level.args.has("combat"):
		level.player.visual.hold(level.args.get("pose", "Jog_Fwd"), 0.25)
	level.cam_u = u
	if level.args.has("spawn"):
		# style QA: place one actor of the given kind in front of Elias (e.g. spawn=larva)
		var e := Enemy.new()
		level.add_child(e)
		e.setup_enemy(level, str(level.args.spawn), u + 2.6)
		e.passive = true
		e.facing = -1.0
	if level.args.has("combat"):
		# Real encounter: release control so the trigger fires and the Remnant engage, then freeze
		# the moment with Elias on guard.
		level.busy = false
		level.player.set_cutscene(false)
		var t_end := Time.get_ticks_msec() + int(float(level.args.combat) * 1000.0)
		while Time.get_ticks_msec() < t_end:
			Input.action_press("attack")
			await get_tree().create_timer(0.08).timeout
			Input.action_release("attack")
			await get_tree().create_timer(0.5).timeout
		Input.action_press("attack")
		await get_tree().create_timer(0.12).timeout
		Input.action_release("attack")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if level.args.has("scale"):
		get_viewport().scaling_3d_scale = float(level.args.scale)
	for matlabel in ["wood", "foliage", "earth", "stone"]:
		var mat := preload("res://scripts/world/style_world.gd").material(matlabel)
		print("STYLE_MATERIAL ",matlabel," family=",mat.get_shader_parameter("family")," pigment=",mat.get_shader_parameter("pigment"))
	print("STYLE_SETTINGS quality=",Settings.quality," scale=",get_viewport().scaling_3d_scale," sky=",level.world_env.environment.sky.sky_material," fog=",level.world_env.environment.volumetric_fog_enabled)
	for i in (6 if level.args.has("combat") else 90):
		await get_tree().process_frame
	var samples: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in 180:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		samples.append((now-last)/1000.0)
		last = now
	await RenderingServer.frame_post_draw
	if level.args.has("dbgfam"):
		RenderingServer.global_shader_parameter_set("mercy_debug", 1.0)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path: String = level.args.get("styleout", "res://docs/shots/style_probe.png")
	image.save_png(ProjectSettings.globalize_path(path))
	# Round 3: ambient-motion proof -- N extra frames 0.25 s apart (path_f0..f7.png)
	if level.args.has("seqframes"):
		for f in int(level.args.seqframes):
			await get_tree().create_timer(0.25).timeout
			await RenderingServer.frame_post_draw
			var fi := get_viewport().get_texture().get_image()
			fi.save_png(ProjectSettings.globalize_path(path.get_basename() + "_f%d.png" % f))
		print("STYLE_SEQ frames=", level.args.seqframes)
	samples.sort()
	print("STYLE_CAPTURE ",path," size=",image.get_size()," p50_ms=",samples[90]," p90_ms=",samples[162]," p99_ms=",samples[178]," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prims=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
