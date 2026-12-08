extends SceneTree
## Dev probe (v0.4b): run left vs right in the real slice and measure ground speed, u-rate,
## animation rate and planted-foot slide.
##   godot --path . --position 10000,10000 -s res://scripts/debug/run_probe.gd -- warp=<u>

var level: Node
var p: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	level = load("res://scenes/slice/slice_level.tscn").instantiate()
	root.add_child(level)
	for i in 200:
		await process_frame
	p = level.player
	level.busy = false
	for dir in ["move_right", "move_left", "move_right", "move_left"]:
		await _leg(dir)
	quit(0)


func _leg(action: String) -> void:
	Input.action_press(action)
	var t := 0.0
	var samples := []
	var prev := Vector3.INF
	var prev_u := 0.0
	var prev_sole := {"l": Vector3.INF, "r": Vector3.INF}
	var slide := []
	var u0: float = p.u
	var prev_sp := Vector2.ZERO
	while t < 2.6:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		var gp: Vector3 = p.global_position
		if t > 0.6 and prev != Vector3.INF:
			var h := Vector3(gp.x - prev.x, 0, gp.z - prev.z).length() / dt
			var cam: Camera3D = root.get_viewport().get_camera_3d()
			var sp := cam.unproject_position(gp)
			samples.append([h, (p.u - prev_u) / dt, p.visual.anim.speed_scale, p.vu, (sp - prev_sp).length() / dt, cam.global_position.distance_to(gp)])
			prev_sp = sp
			var f = p.visual.foot
			if f and f.ready_soles:
				var lowest := INF
				var lc := Vector3.ZERO
				var ls := ""
				for side in ["l", "r"]:
					var pts: PackedVector3Array = f.sole_points(side)
					if pts.is_empty():
						continue
					var c := Vector3.ZERO
					var low := INF
					for q in pts:
						c += q
						low = minf(low, q.y)
					c /= pts.size()
					if low < lowest:
						lowest = low
						lc = c
						ls = side
				# planted foot = the lower one; its world speed is the slide
				if ls != "" and prev_sole[ls] != Vector3.INF:
					var ps: Vector3 = prev_sole[ls]
					slide.append(Vector3(lc.x - ps.x, 0, lc.z - ps.z).length() / dt)
				for side in ["l", "r"]:
					var pts2: PackedVector3Array = f.sole_points(side)
					if pts2.is_empty():
						continue
					var c2 := Vector3.ZERO
					for q in pts2:
						c2 += q
					prev_sole[side] = c2 / pts2.size()
		prev = gp
		prev_u = p.u
	Input.action_release(action)
	var hs := 0.0
	var us := 0.0
	var an := 0.0
	var scr := 0.0
	var cd := 0.0
	for s in samples:
		scr += s[4]
		cd += s[5]
		hs += s[0]
		us += s[1]
		an += s[2]
	var n := maxf(samples.size(), 1)
	slide.sort()
	var med: float = slide[slide.size() / 2] if slide.size() > 0 else -1.0
	print("RUNPROBE %s u0=%.1f u1=%.1f ground=%.3f m/s urate=%.3f anim=%.3f clip=%s facing=%s rotY=%.2f planted_slide_med=%.3f screen_px_s=%.1f camdist=%.2f n=%d" % [
		action, u0, p.u, hs / n, us / n, an / n, p.visual.current, p.facing, p.visual.rotation.y, med, scr / n, cd / n, slide.size()])
	for i in 40:
		await physics_frame
