extends SceneTree
## Dev probe (v0.4b): natural ground speed of locomotion clips (in-place) from foot motion.
##   godot --headless --path . -s res://scripts/debug/stride_probe.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node = load("res://scenes/slice/slice_level.tscn").instantiate()
	root.add_child(level)
	for i in 120:
		await process_frame
	var p = level.player
	p.control = false
	p.set_physics_process(false)
	var vis = p.visual
	vis.foot.enabled_ik = false
	if vis.layer:
		vis.layer.influence = 0.0
	var skel: Skeleton3D = vis.skel
	var A: AnimationPlayer = vis.anim
	for clip in ["Jog_Fwd", "Walk", "Sprint", "Run", "Walk_Fwd"]:
		if not A.has_animation(clip):
			continue
		var anim := A.get_animation(clip)
		A.play(clip)
		A.speed_scale = 0.0
		var L := anim.length
		var N := 120
		var speeds := []
		var prev := {}
		for k in N + 1:
			A.seek(L * k / N, true)
			await process_frame
			var low_side := ""
			var low := INF
			var pos := {}
			for side in ["l", "r"]:
				var bi := skel.find_bone("ball_" + side)
				if bi < 0:
					bi = skel.find_bone("foot_" + side)
				var bp := skel.global_transform * skel.get_bone_global_pose(bi).origin
				var pts := PackedVector3Array([bp])
				var c := Vector3.ZERO
				var mn := INF
				for q in pts:
					c += q
					mn = minf(mn, q.y)
				pos[side] = skel.global_transform.affine_inverse() * (c / maxf(pts.size(), 1))
				if mn < low:
					low = mn
					low_side = side
			if prev.size() > 0:
				var d: Vector3 = pos[low_side] - prev[low_side]
				speeds.append(Vector2(d.x, d.z).length() / (L / N) * skel.global_transform.basis.get_scale().x)
			prev = pos
		speeds.sort()
		print("STRIDE %s len=%.3f median_planted_speed=%.3f m/s p75=%.3f" % [clip, L, speeds[speeds.size() / 2], speeds[speeds.size() * 3 / 4]])
	quit(0)
