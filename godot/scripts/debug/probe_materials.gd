extends SceneTree
func _initialize() -> void:
	var model: Node = load("res://assets/characters/ual/male_ranger.glb").instantiate()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var m: Material = mesh.get_active_material(i)
			if m is BaseMaterial3D:
				print(mesh.name, " / ", m.resource_name, " color=", m.albedo_color, " tex=", m.albedo_texture)
	model.free()
	quit()
