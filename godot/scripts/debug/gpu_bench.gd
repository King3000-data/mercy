extends SceneTree
## Dev-only GPU/CPU bench for the slice. Off-screen, real window:
##   godot --path . --position 10000,10000 --resolution 1600x900 -s res://scripts/debug/gpu_bench.gd -- [--quality=N] [--ab=list]
## Teleports the player to fixed stations (gate, street, piazza, fight lanes, wall-walk), settles,
## then averages measured render CPU/GPU ms over 90 frames per station for each A/B variant:
##   base, noshadow, noglow, nooutline, nofoliage, nosky, nolip, scale77, nofog
## Prints "BENCH <variant> <station> gpu=.. rcpu=.. frame=.. draws=.. prims=..".

const STATIONS := {"gate": 8.0, "street": 47.0, "tomas": 70.0, "piazza": 92.0, "fight1": 118.0, "lane": 165.0, "wall": 205.0, "boss": 214.0}
var variants := ["base"]
var level: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ab="):
			variants = Array(a.substr(5).split(","))
	_run.call_deferred()


func _avg(n: int) -> Dictionary:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var g := 0.0
	var c := 0.0
	var f := 0.0
	var worst := 0.0
	_last_us = Time.get_ticks_usec()
	var over := 0
	for i in n:
		await process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		c += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		var ft := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		ft = (Time.get_ticks_usec() - _last_us) / 1000.0 if _last_us > 0 else ft
		_last_us = Time.get_ticks_usec()
		f += ft
		worst = maxf(worst, ft)
		if ft > 18.0:
			over += 1
	return {"gpu": g / n, "rcpu": c / n, "frame": f / n, "worst": worst, "over": over,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"prims": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}


var _saved := {}
var _last_us := 0

func _apply(v: String, on: bool) -> void:
	var vp := root.get_viewport()
	match v:
		"noshadow":
			for l in level.find_children("*", "DirectionalLight3D", true, false):
				if on:
					_saved[l] = l.shadow_enabled
					l.shadow_enabled = false
				else:
					l.shadow_enabled = _saved.get(l, l.shadow_enabled)
		"noglow":
			var e: Environment = level.world_env.environment
			e.glow_enabled = not on
		"nofog":
			var e: Environment = level.world_env.environment
			e.fog_enabled = not on
		"nooutline":
			for mi in level.find_children("*", "MeshInstance3D", true, false):
				for s in mi.get_surface_override_material_count():
					var m = mi.get_surface_override_material(s)
					if m and m.next_pass:
						if on:
							_saved[[mi, s]] = m.next_pass
							m.next_pass = null
					elif m and not on and _saved.has([mi, s]):
						m.next_pass = _saved[[mi, s]]
		"nofoliage", "nolip", "nomm":
			for n in level.find_children("*", "MultiMeshInstance3D", true, false):
				var nm := str(n.name)
				var hit := false
				if v == "nofoliage":
					hit = nm.contains("grass") or nm.contains("shrub") or nm.contains("oak") or nm.contains("cypress") or nm.contains("olive") or nm.contains("chestnut") or nm.contains("pine") or nm.contains("canopy") or nm.contains("ivy")
				elif v == "nolip":
					hit = nm.begins_with("lip_")
				else:
					hit = true
				if hit:
					n.visible = not on
		"nosky":
			var e: Environment = level.world_env.environment
			e.background_mode = Environment.BG_COLOR if on else Environment.BG_SKY
		"scale77":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if on else Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.77 if on else 1.0
		"scale85":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if on else Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.85 if on else 1.0
		"nofxaa":
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if on else Viewport.SCREEN_SPACE_AA_FXAA
		"shadow2k":
			RenderingServer.directional_shadow_atlas_set_size(2048 if on else 4096, true)
		"split1":
			for l in level.find_children("*", "DirectionalLight3D", true, false):
				l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if on else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		"clockoff":
			level.clock.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
		"norefl":
			var e: Environment = level.world_env.environment
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if on else Environment.REFLECTION_SOURCE_BG
		"rad32":
			var e: Environment = level.world_env.environment
			e.sky.radiance_size = Sky.RADIANCE_SIZE_32 if on else Sky.RADIANCE_SIZE_256
		"shd40", "shd30":
			for l in level.find_children("*", "DirectionalLight3D", true, false):
				if on:
					_saved[[l, "d"]] = l.directional_shadow_max_distance
					l.directional_shadow_max_distance = 40.0 if v == "shd40" else 30.0
				else:
					l.directional_shadow_max_distance = _saved.get([l, "d"], 60.0)
		"bilinear":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if on else Viewport.SCALING_3D_MODE_FSR
		"notreesh":
			for n in level.find_children("*", "MultiMeshInstance3D", true, false):
				if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or n.has_meta("bench_sh"):
					if on:
						n.set_meta("bench_sh", n.cast_shadow)
						n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					else:
						n.cast_shadow = n.get_meta("bench_sh")
						n.remove_meta("bench_sh")
		"novol":
			var e: Environment = level.world_env.environment
			e.volumetric_fog_enabled = not on
		"nochar":
			for a in level.find_children("*", "CharacterModel", true, false):
				a.visible = not on
		"scale60", "scale50":
			vp.scaling_3d_scale = (0.6 if v == "scale60" else 0.5) if on else 0.77
		"nopost":   # AA + glow + mood grade all off: the full-res 2D/post cost
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if on else Viewport.SCREEN_SPACE_AA_FXAA
			level.world_env.environment.glow_enabled = not on
			if level.mood and level.mood.grade:
				level.mood.grade.visible = not on
		"smaa":
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if on else Viewport.SCREEN_SPACE_AA_FXAA
		"fxaa":   # v0.5: SMAA (default) vs FXAA
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if on else Viewport.SCREEN_SPACE_AA_SMAA
		"noaa":
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if on else Viewport.SCREEN_SPACE_AA_FXAA
		"nomood":   # full-screen mood grade ColorRect + mood particles
			if level.mood:
				if level.mood.grade:
					level.mood.grade.visible = not on
				if level.mood.particles:
					level.mood.particles.visible = not on
		"nograde":
			if level.mood and level.mood.grade:
				level.mood.grade.visible = not on
		"nohud":
			if level.hud:
				level.hud.visible = not on
		"noparts":
			for n in level.find_children("*", "GPUParticles3D", true, false) + level.find_children("*", "CPUParticles3D", true, false):
				n.visible = not on
		"noomni":
			for n in level.find_children("*", "OmniLight3D", true, false) + level.find_children("*", "SpotLight3D", true, false):
				if on:
					_saved[[n, "v"]] = n.visible
					n.visible = false
				else:
					n.visible = _saved.get([n, "v"], true)
		"noomnish":
			for n in level.find_children("*", "OmniLight3D", true, false) + level.find_children("*", "SpotLight3D", true, false):
				if on:
					_saved[[n, "s"]] = n.shadow_enabled
					n.shadow_enabled = false
				else:
					n.shadow_enabled = _saved.get([n, "s"], false)
		"nossao":
			var e: Environment = level.world_env.environment
			if on:
				_saved["ssao"] = [e.ssao_enabled, e.ssil_enabled]
				e.ssao_enabled = false
				e.ssil_enabled = false
			else:
				e.ssao_enabled = _saved["ssao"][0]
				e.ssil_enabled = _saved["ssao"][1]
		"noplayer":
			level.player.visible = not on
		"nobackdrop":
			for n in level.find_children("*", "MeshInstance3D", true, false):
				var m = n.material_override
				if m is ShaderMaterial and m.shader and (m.shader.resource_path.contains("backdrop") or m.shader.resource_path.contains("vista") or m.shader.resource_path.contains("sky_ribbon")):
					n.visible = not on


func _run() -> void:
	var settings_node = root.get_node("Settings")
	if OS.get_cmdline_user_args().has("--exclusive"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			settings_node.set_quality(int(a.substr(10)), false)
	var packed: PackedScene = load("res://scenes/slice/slice_level.tscn")
	level = packed.instantiate()
	root.add_child(level)
	for i in 120:
		await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scale="):
			root.get_viewport().scaling_3d_scale = float(a.substr(8))
	print("BENCH_INFO aa=", root.get_viewport().screen_space_aa, " quality=", root.get_node("Settings").quality, " scale=", root.get_viewport().scaling_3d_scale, " adapter=", RenderingServer.get_video_adapter_name(), " size=", root.get_viewport().get_visible_rect().size)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--st="):
			only = a.substr(5)
	print("BENCH_SKY radiance=", level.world_env.environment.sky.radiance_size, " pm=", level.world_env.environment.sky.process_mode, " refl=", level.world_env.environment.reflected_light_source)
	for st in STATIONS:
		if only != "" and not only.split(",").has(st):
			continue
		var u: float = STATIONS[st]
		level.player.u = u
		level.player.y = level.ground_at(u, 0.0, 0.0)
		level.cam_u = u
		for i in 90:
			await process_frame
		for v in variants:
			if v != "base":
				_apply(v, true)
			for i in 8:
				await process_frame
			var r := await _avg(150)
			print("BENCH %-9s %-7s gpu=%.2f rcpu=%.2f frame=%.2f worst=%.1f over18=%d draws=%d prims=%dk" % [v, st, r.gpu, r.rcpu, r.frame, r.worst, r.over, r.draws, int(r.prims / 1000)])
			if v != "base":
				_apply(v, false)
				for i in 4:
					await process_frame
	quit(0)
