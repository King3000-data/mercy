extends SceneTree
func _init() -> void:
	for p in ["res://assets/characters/elias/elias.glb", "res://assets/characters/ual/anims.glb"]:
		var n: Node = (load(p) as PackedScene).instantiate()
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var names := []
		for i in sk.get_bone_count(): names.append(sk.get_bone_name(i))
		print(p, " ", n.get_path_to(sk), " ", names)
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
		if ap: print(ap.get_animation_list())
	quit()
