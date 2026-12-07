extends SceneTree
## Dev-only GPU/CPU bench for the slice. Off-screen, real window:
##   godot --path . --position 10000,10000 --resolution 1600x900 -s res://scripts/debug/gpu_bench.gd -- [--quality=N] [--ab=list]
## Teleports the player to fixed stations (gate, street, piazza, fight lanes, wall-walk), settles,
## then averages measured render CPU/GPU ms over 90 frames per station for each A/B variant:
##   base, noshadow, noglow, nooutline, nofoliage, nosky, nolip, scale77, nofog
## Prints "BENCH <variant> <station> gpu=.. rcpu=.. frame=.. draws=.. prims=..".

const STATIONS := {"gate": 8.0, "street": 47.0, "tomas": 70.0, "piazza": 92.0, "fight1": 118.0, "lane": 165.0, "wall": 205.0}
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
	for i in n:
		await process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		c += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		var ft := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		f += ft
		worst = maxf(worst, ft)
	return {"gpu": g / n, "rcpu": c / n, "frame": f / n, "worst": worst,
		"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"prims": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}


var _saved := {}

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


func _run() -> void:
	var packed: PackedScene = load("res://scenes/slice/slice_level.tscn")
	level = packed.instantiate()
	root.add_child(level)
	for i in 120:
		await process_frame
	print("BENCH_INFO quality=", root.get_node("Settings").quality, " scale=", root.get_viewport().scaling_3d_scale, " adapter=", RenderingServer.get_video_adapter_name(), " size=", root.get_viewport().get_visible_rect().size)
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
			print("BENCH %-9s %-7s gpu=%.2f rcpu=%.2f frame=%.2f worst=%.1f draws=%d prims=%dk" % [v, st, r.gpu, r.rcpu, r.frame, r.worst, r.draws, int(r.prims / 1000)])
			if v != "base":
				_apply(v, false)
				for i in 4:
					await process_frame
	quit(0)
