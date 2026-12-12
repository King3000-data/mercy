extends SceneTree
## One-off probe (church helper v0.6b): which UAL GLBs carry a head mesh.
func _init() -> void:
	for f in ["male_peasant", "male_ranger", "female_peasant", "ual2", "anims"]:
		var ps: PackedScene = load("res://assets/characters/ual/%s.glb" % f)
		var n := ps.instantiate()
		var out := []
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var bb := mi.get_aabb()
			out.append("%s[%.2f..%.2f]" % [mi.name, bb.position.y, bb.end.y])
		print("UAL ", f, " ", out)
		n.free()
	quit()
