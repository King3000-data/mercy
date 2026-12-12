extends SceneTree
## Diagnostic: what material/texture each imported env prop GLB carries (env-assets helper).
func _init() -> void:
	for p in ["church_altar", "church_stoup", "church_madonna", "church_bench", "church_chair", "church_lamp"]:
		var ps: PackedScene = load("res://assets/env/church/%s.glb" % p)
		var n := ps.instantiate()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = mi.mesh
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i)
				var t = m.albedo_texture if m is BaseMaterial3D else null
				print("DIAG ", p, " mat=", m, " cls=", m.get_class() if m else "-", " tex=", t, " path=", t.resource_path if t else "-", " size=", t.get_size() if t else Vector2.ZERO)
		n.free()
	quit()
