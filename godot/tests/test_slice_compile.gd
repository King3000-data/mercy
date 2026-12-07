extends TestCase
func test_slice_scripts_compile_with_real_autoloads() -> void:
	for path in ["res://scripts/level/slice_level.gd", "res://scripts/level/occluder_fade.gd", "res://scripts/ui/main_menu.gd", "res://scripts/ui/dialogue_box.gd", "res://scripts/debug/slice_autotest.gd"]:
		var script: GDScript = load(path)
		check(script != null and script.can_instantiate(), path)
func test_finisher_input_has_distinct_binding() -> void:
	check(InputMap.has_action("interact"), "Bind action registered")
	check(not InputMap.action_get_events("interact").is_empty(), "Bind action has bindings")
	var previous: String = Devices.device
	Devices.device = Devices.XBOX
	check(Devices.glyph("interact") != Devices.glyph("pray"), "Bind prompt must not alias Spare")
	Devices.device = previous
