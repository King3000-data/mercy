extends SceneTree
func _init() -> void:
	for p in ["res://assets/characters/ual/anims.glb", "res://assets/characters/elias/elias.glb", "res://assets/characters/tomas/tomas.glb", "res://assets/characters/ual/male_ranger.glb"]:
		if not ResourceLoader.exists(p):
			print("MISSING ", p); continue
		var n: Node = (load(p) as PackedScene).instantiate()
		print("== ", p)
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0] if n.find_children("*", "Skeleton3D", true, false).size() > 0 else null
		if sk:
			print(" skel path ", n.get_path_to(sk), " bones ", sk.get_bone_count(), " b0..3 ", sk.get_bone_name(0), ",", sk.get_bone_name(1), ",", sk.get_bone_name(2))
			print(" pelvis rest ", sk.get_bone_rest(sk.find_bone("pelvis")), " upperarm_l rest ", sk.get_bone_rest(sk.find_bone("upperarm_l")).basis.get_rotation_quaternion())
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
		if ap:
			print(" anims ", ap.get_animation_list())
			var a := ap.get_animation(ap.get_animation_list()[0])
			for i in range(min(3, a.get_track_count())):
				print("   ", a.track_get_path(i), " type ", a.track_get_type(i))
		var aabb := AABB()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			print("  mesh ", m.name)
		n.free()
	quit()
