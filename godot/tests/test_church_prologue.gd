extends TestCase
## v0.5 church prologue: builds, carries the Lent-1300 furniture (violet frontal, crucifix with
## corpus and INRI titulus, aumbry lamp, no veiled images before Passiontide), and all its dialogue
## scenes exist. New game opens it.

var level: Node


func after_each() -> void:
	if is_instance_valid(level):
		level.queue_free()
	await frames(2)
	super.after_each()


func test_church_builds_with_lenten_furniture() -> void:
	level = load("res://scenes/church/church_level.tscn").instantiate()
	get_tree().root.add_child(level)
	await frames(20)
	check(level.player != null, "Elias spawned in the church")
	var altar: Node = level.find_child("Altar", true, false)
	check(altar != null, "altar present")
	var ant := altar.find_child("Antependium", true, false) as MeshInstance3D
	check(ant != null and (ant.material_override as StandardMaterial3D).albedo_color.b > (ant.material_override as StandardMaterial3D).albedo_color.g, "altar frontal is Lenten violet")
	var cross: Node = level.find_child("AltarCrucifix", true, false)
	check(cross != null, "hanging crucifix above the altar")
	check(cross.find_child("Titulus", true, false) != null, "INRI titulus")
	check(cross.get_child_count() >= 4, "crucifix carries a corpus")
	check(level.find_child("MasonMark", true, false) != null, "Tomas's mason's mark on the aumbry")
	for n in level.find_children("*", "Node3D", true, false):
		check(not String(n.name).to_lower().contains("veil"), "no veiled images before Passiontide: %s" % n.name)
	for k in ["pro.vespers", "pro.mira", "pro.tomas", "pro.confess_ask", "pro.confess", "pro.pray", "pro.bell", "pro.after"]:
		check(not DialogueBox.lines_for(k).is_empty(), "dialogue scene %s exists" % k)
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	check(src.contains("church_level.tscn"), "new game opens the prologue")
