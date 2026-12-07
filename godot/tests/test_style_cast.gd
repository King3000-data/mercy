extends TestCase
func test_remnant_uses_modular_period_character() -> void:
	for kind in ["spearman", "crossbow", "corrado", "larva"]:
		check(not "/ual/" in Enemy.MODELS[kind], kind+" must not ship the UAL placeholder")
		check(ResourceLoader.exists(Enemy.MODELS[kind]), "real model exists")

func test_full_override_replaces_surface_overrides() -> void:
	var model := CharacterModel.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.set_surface_override_material(0,StandardMaterial3D.new())
	model.add_child(mesh)
	model.meshes.append(mesh)
	var full := StandardMaterial3D.new()
	model.set_override(full)
	check(mesh.get_surface_override_material(0)==null,"full override clears stale surface RIDs")
	check(mesh.material_override==full,"replacement material remains owned")
	model.free()
