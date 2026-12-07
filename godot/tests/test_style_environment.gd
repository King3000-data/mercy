extends "res://tests/test_case.gd"
func test_painted_environment_stays_free_of_volume_and_ssil() -> void:
	var e := Environment.new()
	e.set_meta("painted_style", true)
	Settings.apply_environment(e)
	eq(e.volumetric_fog_enabled, false, "preset must not re-enable volume over painted sky")
	eq(e.ssao_enabled, false, "painted light does not use SSAO")
	eq(e.ssil_enabled, false, "painted light does not use SSIL")
