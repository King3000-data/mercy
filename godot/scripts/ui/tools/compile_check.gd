extends Node
## Compile gate: loads every .gd under res://scripts and res://tests and reports parse failures.
## Run: <godot> --headless --path godot res://scenes/ui/tools/compile_check.tscn   (exit code = failures)

var bad := 0
var n := 0


func _ready() -> void:
	for root in ["res://scripts", "res://tests"]:
		_walk(root)
	print("COMPILE_CHECK scripts=%d failed=%d" % [n, bad])
	get_tree().quit(bad)


func _walk(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_walk(dir.path_join(sub))
	for f in d.get_files():
		if f.ends_with(".gd") and f != "compile_check.gd":
			n += 1
			var s := load(dir.path_join(f)) as GDScript
			if s == null or not s.can_instantiate():
				bad += 1
				print("COMPILE_FAIL ", dir.path_join(f))
