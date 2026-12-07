extends Node
## Dev only (arg `spawnprobe`): times Enemy.setup_enemy parts per kind after the level prewarm, then quits.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var level := get_parent()
	for i in 30:
		await get_tree().process_frame
	for pass_i in 2:
		for k in ["spearman", "crossbow", "larva", "corrado"]:
			var t0 := Time.get_ticks_usec()
			var cm := CharacterModel.new()
			level.add_child(cm)
			cm.setup(Enemy.MODELS[k])
			var t1 := Time.get_ticks_usec()
			preload("res://scripts/actors/style_cast.gd").dress(cm, k)
			var t2 := Time.get_ticks_usec()
			preload("res://scripts/actors/style_figure.gd").outline(cm, 0.012)
			var t3 := Time.get_ticks_usec()
			cm.queue_free()
			var e := Enemy.new()
			level.add_child(e)
			var t4 := Time.get_ticks_usec()
			e.setup_enemy(level, k, level.player.u + 3.0, 0.0)
			var t5 := Time.get_ticks_usec()
			await get_tree().process_frame
			var t6 := Time.get_ticks_usec()
			await get_tree().process_frame
			var t7 := Time.get_ticks_usec()
			e.queue_free()
			print("SPAWN pass=%d %-8s setup=%.1f dress=%.1f outline=%.1f | full=%.1f frame1=%.1f frame2=%.1f" % [pass_i, k, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t5 - t4) / 1000.0, (t6 - t5) / 1000.0, (t7 - t6) / 1000.0])
	get_tree().quit(0)
