extends SceneTree
## Dev probe: engine capabilities + imported asset structure. Run:
##   godot --headless --path . --script res://scripts/debug/probe.gd

func _init() -> void:
	for c in ["TwoBoneIK3D", "SkeletonIK3D", "LookAtModifier3D", "ChainIK3D", "FABRIK3D", "CCDIK3D", "BoneConstraint3D", "CopyTransformModifier3D"]:
		print("class ", c, " = ", ClassDB.class_exists(c))
	for f in ["anims", "male_peasant", "ual2"]:
		var ps: PackedScene = load("res://assets/characters/ual/%s.glb" % f)
		var n := ps.instantiate()
		print("== ", f)
		_dump(n, 0)
		var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
		if ap:
			var a := ap.get_animation(ap.get_animation_list()[0])
			print("  anim0 ", ap.get_animation_list()[0], " tracks ", a.get_track_count(), " t0 path ", a.track_get_path(0), " len ", a.length)
			for i in range(min(4, a.get_track_count())):
				print("   ", a.track_get_path(i), " type ", a.track_get_type(i))
		n.free()
	var e := Expression.new()
	e.parse("karma.mercy >= 3 and alive(\"x\")", ["karma"])
	print("expr: ", e.execute([{"mercy": 4}], self), " err ", e.get_error_text())
	quit()


func alive(_x: String) -> bool:
	return true


func _dump(n: Node, d: int) -> void:
	if d > 3:
		return
	var extra := ""
	if n is Skeleton3D:
		extra = " bones=%d b0=%s" % [n.get_bone_count(), n.get_bone_name(0)]
	print("  ".repeat(d + 1), n.name, " <", n.get_class(), ">", extra)
	var i := 0
	for c in n.get_children():
		if i > 6:
			print("  ".repeat(d + 2), "...")
			break
		_dump(c, d + 1)
		i += 1
