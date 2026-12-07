extends Node
## Test runner scene script. Discovers res://tests/test_*.gd, runs every test_* method, prints a
## report, writes user://test_report.txt and quits with the failure count as exit code.
## Filter: pass `-- --only=test_story` (substring of the file name) after the scene path.

func _ready() -> void:
	await get_tree().process_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	var files: PackedStringArray = []
	for f in DirAccess.get_files_at("res://tests"):
		var name := f.trim_suffix(".remap")
		if name.begins_with("test_") and name.ends_with(".gd") and name != "test_case.gd" and (only == "" or name.contains(only)):
			files.append(name)
	files.sort()
	var total := 0
	var failed := 0
	var asserts := 0
	var lines: PackedStringArray = []
	var t0 := Time.get_ticks_msec()
	for f in files:
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			lines.append("LOAD FAIL %s" % f)
			failed += 1
			continue
		var methods: PackedStringArray = []
		for m in script.get_script_method_list():
			if str(m.name).begins_with("test_") and not methods.has(m.name):
				methods.append(m.name)
		for m in methods:
			var inst: TestCase = script.new()
			inst.name = "%s_%s" % [f.get_basename(), m]
			add_child(inst)
			await inst.before_each()
			await inst.call(m)
			await inst.after_each()
			total += 1
			asserts += inst._asserts
			if inst._failures.is_empty():
				lines.append("  ok   %s::%s (%d)" % [f, m, inst._asserts])
			else:
				failed += 1
				lines.append("  FAIL %s::%s" % [f, m])
				for msg in inst._failures:
					lines.append("         - " + msg)
			inst.release_all()
			Engine.time_scale = 1.0
			get_tree().paused = false
			inst.queue_free()
			await get_tree().process_frame
	if total == 0:
		failed += 1
		lines.append("FAIL: no tests executed")
	lines.append("RESULT %d tests, %d failed, %d asserts, %.1f s" % [total, failed, asserts, (Time.get_ticks_msec() - t0) / 1000.0])
	var report := "\n".join(lines)
	print(report)
	var fa := FileAccess.open("user://test_report.txt", FileAccess.WRITE)
	if fa:
		fa.store_string(report)
	get_tree().quit(failed)
