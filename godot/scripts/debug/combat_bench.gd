extends SceneTree
## Dev-only combat perf A/B: starts an encounter, keeps Elias alive, measures real frame ms,
## GPU ms and draw calls with features toggled on the live enemies.
##   godot --path . --fullscreen --disable-vsync -s res://scripts/debug/combat_bench.gd -- [--enc=N] [--ab=base,novis,...]

var level: Node


func _measure(n: int) -> Dictionary:
	var vp := root.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var fs: Array = []
	var g := 0.0
	var d := 0.0
	var tp := 0.0
	var tph := 0.0
	FootIK.perf_us = 0
	AnimLayer.perf_us = 0
	FootIK.perf_calls = 0
	FootIK.perf_rays = 0
	FootIK.perf_verify_us = 0
	FootIK.perf_flat = 0
	FootIK.perf_sides = 0
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		fs.append((now - last) / 1000.0)
		last = now
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		d += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tp += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		tph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		if level.player:
			level.player.hp = level.player.max_hp
	fs.sort()
	var s := 0.0
	for f in fs:
		s += f
	return {"avg": s / n, "p95": fs[int(n * 0.95)], "gpu": g / n, "draws": d / n, "tp": tp / n, "tph": tph / n, "fik": FootIK.perf_us / 1000.0 / n, "fikc": FootIK.perf_calls / float(n), "rays": FootIK.perf_rays / float(n), "ver": FootIK.perf_verify_us / 1000.0 / n, "al": AnimLayer.perf_us / 1000.0 / n}


func _initialize() -> void:
	_run.call_deferred()


func _tog(v: String, on: bool) -> void:
	for e in level.enemies:
		if not is_instance_valid(e):
			continue
		match v:
			"novis":
				e.visible = not on
			"noproc":
				e.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
			"noeye":
				if e.get("eye_light"):
					e.eye_light.visible = not on
			"noparts":
				for p in e.find_children("*", "GPUParticles3D", true, false) + e.find_children("*", "CPUParticles3D", true, false):
					p.visible = not on
			"noanim":
				for a in e.find_children("*", "AnimationPlayer", true, false) + e.find_children("*", "AnimationTree", true, false):
					a.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
			"noik", "nolayer", "nomods":
				for m in e.find_children("*", "SkeletonModifier3D", true, false):
					var sp: String = m.get_script().resource_path if m.get_script() else m.get_class()
					if v == "nomods" or (v == "noik" and sp.contains("foot_ik")) or (v == "nolayer" and sp.contains("anim_layer")):
						m.active = not on
			"noskel":
				for k in e.find_children("*", "Skeleton3D", true, false):
					k.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
			"noai":
				e.set_physics_process(not on)
			"noshadow":
				for m in e.find_children("*", "GeometryInstance3D", true, false):
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if v == "nofx":
		Fx.off = on
	if v == "nohitstop":
		Engine.time_scale = 1.0
	if v == "noink":
		for m in level.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null:
				continue
			for i in m.mesh.get_surface_count():
				var mat = m.get_surface_override_material(i)
				if mat == null:
					mat = m.mesh.surface_get_material(i)
				if mat and mat.next_pass:
					if on:
						m.set_meta("_np%d" % i, mat.next_pass)
						mat.next_pass = null
		if not on:
			for m in level.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null:
					continue
				for i in m.mesh.get_surface_count():
					if m.has_meta("_np%d" % i):
						var mat = m.get_surface_override_material(i)
						if mat == null:
							mat = m.mesh.surface_get_material(i)
						mat.next_pass = m.get_meta("_np%d" % i)


func _run() -> void:
	var enc := 0
	var vs := ["base", "novis", "noproc", "noeye", "noparts", "noanim", "noshadow", "base"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--enc="):
			enc = int(a.substr(6))
		if a.begins_with("--ab="):
			vs = Array(a.substr(5).split(","))
	root.get_node("Settings").set_quality(1, false)
	level = (load("res://scenes/slice/slice_level.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i in 120:
		await process_frame
	root.get_viewport().scaling_3d_scale = 0.77
	var e0 = level.ENCOUNTERS[enc]
	var u: float = float(e0.trigger) + 2.0
	level.player.u = u
	level.player.y = level.ground_at(u, 0.0, 0.0)
	level.cam_u = u
	for i in 30:
		await process_frame
	level._start_encounter(enc)
	for i in 240:
		await process_frame
		level.player.hp = level.player.max_hp
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
	print("COMBAT enc=%d enemies=%d u=%.1f" % [enc, level.enemies.size(), level.player.u])
	for v in vs:
		if v != "base":
			_tog(v, true)
		for i in 10:
			await process_frame
		var r := await _measure(180)
		if v != "base":
			_tog(v, false)
		print("COMBAT footik=%.2fms (verify %.2f) x%.1f rays/frame=%.0f flat=%d/%d animlayer=%.2fms" % [r.fik, r.ver, r.fikc, r.rays, FootIK.perf_flat, FootIK.perf_sides, r.al])
		print("COMBAT %-9s avg=%.2f p95=%.2f gpu=%.2f tproc=%.2f tphys=%.2f draws=%.0f nodes=%d objs=%d lights=%d" % [v, r.avg, r.p95, r.gpu, r.tp, r.tph, r.draws, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), level.find_children("*", "OmniLight3D", true, false).size()])
	quit(0)
