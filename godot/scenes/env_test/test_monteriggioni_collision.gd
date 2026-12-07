extends Node3D
## Headless collision test for monteriggioni_1300.tscn (agent ENVIRONMENT).
## Run: Godot --headless --path godot res://scenes/env_test/test_monteriggioni_collision.tscn
## Checks along the MainLane: ground found under every point (down ray), and the lane is not blocked
## at knee (0.5 m) and chest (1.3 m) height between consecutive points. Prints ENV_COLLISION_* lines, exits 0/1.

var frames := 0
var village: Node3D


func _ready() -> void:
	village = (load("res://scenes/env_test/monteriggioni_1300.tscn") as PackedScene).instantiate()
	village.set("add_lighting", false)
	village.set("build_vegetation", false)
	village.set("build_backdrop", false)
	add_child(village)


func _physics_process(_d: float) -> void:
	frames += 1
	if frames != 10:
		return
	var lane := village.get_node("MainLane") as Path3D
	var space := get_world_3d().direct_space_state
	var pts := lane.curve.get_baked_points() if false else PackedVector3Array()
	for i in lane.curve.point_count:
		pts.append(lane.curve.get_point_position(i))
	var no_ground := 0
	var blocked := []
	var max_step := 0.0
	var prev_y := INF
	for i in pts.size():
		var p := pts[i]
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 30.0)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			no_ground += 1
			continue
		var gy: float = hit["position"].y
		if prev_y != INF:
			max_step = maxf(max_step, absf(gy - prev_y))
		prev_y = gy
		if i + 1 < pts.size():
			var n := pts[i + 1]
			for h in [0.5, 1.3]:
				var a := Vector3(p.x, gy + h, p.z)
				var b := Vector3(n.x, gy + h + (n.y - p.y), n.z)
				var hq := PhysicsRayQueryParameters3D.create(a, b)
				var hh := space.intersect_ray(hq)
				if not hh.is_empty():
					blocked.append([i, h, str(hh["collider"].get_parent().name if hh["collider"].get_parent() else hh["collider"].name)])
	print("ENV_COLLISION_POINTS ", pts.size(), " no_ground=", no_ground, " max_step_between_2m_points=", snappedf(max_step, 0.01))
	print("ENV_COLLISION_BLOCKED ", blocked.size(), " ", blocked.slice(0, 12))
	get_tree().quit(0 if no_ground == 0 and blocked.is_empty() else 1)
