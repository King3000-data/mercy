extends SceneTree
## Dev-only visual-profiler dump (the data behind Godot's Visual Profiler): per-pass GPU/CPU ms.
##   godot --path . --fullscreen --disable-vsync -s res://scripts/debug/gpu_passes.gd -- [--quality=1] [--scale=0.77] [--st=piazza,boss]
## Prints "PASS <station> <gpu ms> <cpu ms> <name>" for every capture region, averaged over 60 frames.

const STATIONS := {"gate": 8.0, "street": 47.0, "piazza": 92.0, "lane": 165.0, "wall": 205.0, "boss": 214.0}
var level: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var q := 1
	var sts := ["piazza", "boss"]
	var sc := 0.77
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			q = int(a.substr(10))
		if a.begins_with("--st="):
			sts = Array(a.substr(5).split(","))
		if a.begins_with("--scale="):
			sc = float(a.substr(8))
	root.get_node("Settings").set_quality(q, false)
	level = (load("res://scenes/slice/slice_level.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i in 120:
		await process_frame
	root.get_viewport().scaling_3d_scale = sc
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--off="):
			var env: Environment = level.world_env.environment
			for o in a.substr(6).split(","):
				match o:
					"glow": env.glow_enabled = false
					"aa": root.get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
					"adj":
						env.adjustment_enabled = false
						if level.mood:
							level.mood.set_process(false)
					"grade":
						if level.mood and level.mood.grade:
							level.mood.grade.visible = false
					"fog": env.volumetric_fog_enabled = false
					"ssao": env.ssao_enabled = false
					"filter": root.get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			print("OFF ", a)
	print("VP aa=", root.get_viewport().screen_space_aa, " scale=", root.get_viewport().scaling_3d_scale, " mode=", root.get_viewport().scaling_3d_mode, " glow=", level.world_env.environment.glow_enabled)
	for st in sts:
		var u: float = STATIONS[st]
		level.player.u = u
		level.player.y = level.ground_at(u, 0.0, 0.0)
		level.cam_u = u
		for i in 150:
			await process_frame
		var rd := RenderingServer.get_rendering_device()
		var acc := {}
		var cnt := 0
		for i in 60:
			await process_frame
			var n: int = rd.get_captured_timestamps_count()
			if n < 2:
				continue
			cnt += 1
			var prev_g: int = rd.get_captured_timestamp_gpu_time(0)
			var prev_c: int = rd.get_captured_timestamp_cpu_time(0)
			for k in range(1, n):
				var nm: String = rd.get_captured_timestamp_name(k)
				var g: int = rd.get_captured_timestamp_gpu_time(k)
				var c: int = rd.get_captured_timestamp_cpu_time(k)
				var key := "%02d %s" % [k, nm]
				if not acc.has(key):
					acc[key] = [0.0, 0.0]
				acc[key][0] += (g - prev_g) / 1000000.0
				acc[key][1] += (c - prev_c) / 1000.0
				prev_g = g
				prev_c = c
		print("PASSES %s frames=%d" % [st, cnt])
		var keys := acc.keys()
		keys.sort()
		for key in keys:
			var g: float = acc[key][0] / maxi(cnt, 1)
			if g > 0.05:
				print("PASS %-7s gpu=%6.2f cpu=%6.2f  %s" % [st, g, acc[key][1] / maxi(cnt, 1), key])
	quit(0)
