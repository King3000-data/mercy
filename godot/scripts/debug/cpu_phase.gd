extends SceneTree
## Dev-only main-thread timing: wall time of the process phase (first -> last priority probe), the
## physics phase, and the rest (render submit + GPU wait + present) per frame at stations.
##   godot --path . --fullscreen --disable-vsync -s res://scripts/debug/cpu_phase.gd -- --st=piazza,boss

const STATIONS := {"gate": 8.0, "street": 47.0, "piazza": 92.0, "lane": 165.0, "wall": 205.0, "boss": 214.0}
var level: Node
var t_first := 0
var t_last := 0
var pf_first := 0
var pf_last := 0
var proc_acc := 0.0
var phys_acc := 0.0


class Probe extends Node:
	var cb: Callable
	func _process(_d: float) -> void:
		cb.call(false)
	func _physics_process(_d: float) -> void:
		cb.call(true)


func _initialize() -> void:
	_run.call_deferred()


func _mk(prio: int, first: bool) -> void:
	var p := Probe.new()
	p.process_priority = prio
	p.process_physics_priority = prio
	p.cb = func(phys: bool):
		var now := Time.get_ticks_usec()
		if phys:
			if first:
				pf_first = now
			else:
				phys_acc += (now - pf_first) / 1000.0
		else:
			if first:
				t_first = now
			else:
				proc_acc += (now - t_first) / 1000.0
	root.add_child(p)


func _run() -> void:
	var sts := ["piazza", "boss"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--st="):
			sts = Array(a.substr(5).split(","))
	root.get_node("Settings").set_quality(1, false)
	level = (load("res://scenes/slice/slice_level.tscn") as PackedScene).instantiate()
	root.add_child(level)
	_mk(-100000, true)
	_mk(100000, false)
	for i in 120:
		await process_frame
	for st in sts:
		var u: float = STATIONS[st]
		level.player.u = u
		level.player.y = level.ground_at(u, 0.0, 0.0)
		level.cam_u = u
		for i in 150:
			await process_frame
		proc_acc = 0.0
		phys_acc = 0.0
		var n := 120
		var t0 := Time.get_ticks_usec()
		for i in n:
			await process_frame
		var fr := (Time.get_ticks_usec() - t0) / 1000.0 / n
		var vp := root.get_viewport_rid()
		print("PHASE %-7s frame=%.2f process=%.2f physics=%.2f rest=%.2f rgpu=%.2f nodes=%d" % [st, fr, proc_acc / n, phys_acc / n, fr - proc_acc / n - phys_acc / n, RenderingServer.viewport_get_measured_render_time_gpu(vp), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	quit(0)
