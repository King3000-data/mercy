extends SceneTree
## Dev-only per-script CPU cost: groups every processing node in the slice by script (or class),
## turns off _process/_physics_process for one group at a time and measures TIME_PROCESS.
##   godot --path . --fullscreen -s res://scripts/debug/cpu_bench.gd -- [--quality=1] [--u=92]

var level: Node


func _avg(n: int) -> Dictionary:
	var p: Array = []
	var ph := 0.0
	var f := 0.0
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		f += (now - last) / 1000.0
		if level and level.player:
			level.player.hp = level.player.max_hp
		last = now
		p.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	p.sort()
	return {"proc": f / n, "phys": ph / n, "frame": f / n}   # proc := real frame ms (TIME_PROCESS is unreliable here)


func _avg_restored(ns: Array, st: Array) -> Dictionary:
	for i in ns.size():
		if is_instance_valid(ns[i]):
			ns[i].set_process(st[i][0])
			ns[i].set_physics_process(st[i][1])
	await process_frame
	var r := await _avg(120)
	for n in ns:
		if is_instance_valid(n):
			n.set_process(false)
			n.set_physics_process(false)
	return r


func _initialize() -> void:
	_run.call_deferred()


func _key(n: Node) -> String:
	var s: Script = n.get_script()
	if s and s.resource_path != "":
		return s.resource_path.get_file()
	if s:
		return "inline:" + n.get_class()
	return n.get_class()


func _run() -> void:
	var q := 1
	var u := 92.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			q = int(a.substr(10))
		if a.begins_with("--u="):
			u = float(a.substr(4))
	root.get_node("Settings").set_quality(q, false)
	level = (load("res://scenes/slice/slice_level.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i in 120:
		await process_frame
	level.player.u = u
	level.player.y = level.ground_at(u, 0.0, 0.0)
	level.cam_u = u
	for i in 200:
		await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--enc="):
			level._start_encounter(int(a.substr(6)))
			for i in 200:
				await process_frame
				level.player.hp = level.player.max_hp
				if level.dialogue and level.dialogue.has_method("close"):
					level.dialogue.close()
			print("CPU encounter enemies=", level.enemies.size())
	var groups := {}
	var by_class := OS.get_cmdline_user_args().has("--classes")
	for n in root.find_children("*", "", true, false):
		if by_class:
			var k := n.get_class()
			if k in ["AnimationPlayer", "AnimationTree", "CPUParticles3D", "GPUParticles3D", "Skeleton3D", "SkeletonIK3D", "LookAtModifier3D", "TwoBoneIK3D", "CCDIK3D", "FABRIK3D", "BoneAttachment3D", "Timer", "NavigationAgent3D", "AudioStreamPlayer3D", "OmniLight3D", "SubViewport", "MultiMeshInstance3D"] or n is SkeletonModifier3D:
				if not groups.has(k):
					groups[k] = []
				groups[k].append(n)
		elif n.is_processing() or n.is_physics_processing():
			var k := _key(n)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(n)
	# ceiling: everything off
	var allst := []
	for k in ([] if by_class else groups):
		for n in groups[k]:
			allst.append([n, n.is_processing(), n.is_physics_processing()])
			n.set_process(false)
			n.set_physics_process(false)
	var off := await _avg(150)
	for e in allst:
		e[0].set_process(e[1])
		e[0].set_physics_process(e[2])
	for i in 30:
		await process_frame
	print("CPU all_scripts_off frame=%.2f phys=%.2f" % [off.frame, off.phys])
	var b := await _avg(150)
	print("CPU base proc(median)=%.2f phys=%.2f frame=%.2f groups=%d" % [b.proc, b.phys, b.frame, groups.size()])
	var rows := []
	for k in groups:
		var ns: Array = groups[k]
		var st := []
		for n in ns:
			st.append([n.is_processing(), n.is_physics_processing(), n.process_mode])
			n.set_process(false)
			n.set_physics_process(false)
			if by_class:
				n.process_mode = Node.PROCESS_MODE_DISABLED
				if n is Skeleton3D or n is SkeletonModifier3D:
					if n is SkeletonModifier3D:
						n.active = false
		await process_frame
		var r := await _avg(120)
		if by_class:
			for i in ns.size():
				if is_instance_valid(ns[i]):
					ns[i].process_mode = st[i][2]
					if ns[i] is SkeletonModifier3D:
						ns[i].active = true
		var bb := await _avg_restored(ns, st)
		if by_class:
			for i in ns.size():
				if is_instance_valid(ns[i]):
					ns[i].process_mode = st[i][2]
		r.proc = r.proc - bb.frame + b.frame   # de-drift against a fresh base
		for i in ns.size():
			if is_instance_valid(ns[i]):
				ns[i].set_process(st[i][0])
				ns[i].set_physics_process(st[i][1])
		await process_frame
		rows.append([b.proc - r.proc, b.phys - r.phys, k, ns.size()])
	var b2 := await _avg(150)
	print("CPU base2 proc(median)=%.2f phys=%.2f frame=%.2f" % [b2.proc, b2.phys, b2.frame])
	rows.sort_custom(func(x, y): return x[0] + x[1] > y[0] + y[1])
	for r in rows.slice(0, 25):
		print("CPU save_frame=%6.2f save_phys=%6.2f  %s x%d" % r)
	quit(0)
