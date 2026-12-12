extends TestCase
## Church prologue (v0.6 env set): it builds and carries the Lent-1300 furniture. That means the env
## altar with a Lenten-violet antependium (the frontal is painted in the GLB texture), the Vigoroso
## dossal set back behind the mensa, two gilt candlesticks low and symmetric, iron tripod prickets,
## and the crucifix with corpus and INRI titulus. Nothing else on the altar (no flowers: liturgy doc
## 13) and no veiled images before Passiontide (doc 13: Passion Sunday use). All its dialogue scenes
## exist, and New game opens the prologue.

var level: Node


func after_each() -> void:
	if is_instance_valid(level):
		level.queue_free()
	await frames(2)
	super.after_each()


## Share of texels in the prop's albedo that read as Lenten violet (red and blue both well above
## green, not bright).
func _violet_share(prop: Node) -> float:
	for mi in prop.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).get_surface_override_material(0)
		if not (m is ShaderMaterial):
			continue
		var tex: Texture2D = (m as ShaderMaterial).get_shader_parameter("albedo_tex")
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null:
			continue
		if img.is_compressed():
			img.decompress()
		img.resize(64, 64)
		var hits := 0
		for y in 64:
			for x in 64:
				var c := img.get_pixel(x, y)
				if c.r > c.g + 0.08 and c.b > c.g + 0.08 and c.v < 0.7:
					hits += 1
		return hits / 4096.0
	return 0.0


func test_church_builds_with_lenten_furniture() -> void:
	level = load("res://scenes/church/church_level.tscn").instantiate()
	get_tree().root.add_child(level)
	await frames(20)
	check(level.player != null, "Elias spawned in the church")
	# altar: the env set's stone altar, visible; the old box frontal is gone
	var altar := level.find_child("church_altar", true, false) as Node3D
	check(altar != null and altar.is_visible_in_tree(), "env altar present and visible")
	if altar == null:
		return
	var violet := _violet_share(altar)
	check(violet > 0.02, "altar frontal is Lenten violet (violet texels %.3f)" % violet)
	var old_box: Node = level.find_child("Antependium", true, false)
	check(old_box == null or not (old_box as Node3D).is_visible_in_tree(), "old box frontal is not shown")
	# the dossal stands behind the mensa (further from the camera at +z), above the mensa top
	var dossal := level.find_child("Dossal", true, false) as Node3D
	check(dossal != null, "Sienese dossal present")
	if dossal:
		check(altar.to_local(dossal.global_position).z < -0.3, "dossal set back behind the mensa (altar-local z %.2f)" % altar.to_local(dossal.global_position).z)
		check(dossal.global_position.y > altar.global_position.y + 1.0, "dossal stands on the mensa's back edge")
	# two gilt candlesticks, low and symmetric about the altar axis
	var furn := level.find_child("AltarFurnishing", true, false) as Node3D
	check(furn != null, "altar furnishing (cross, candles) present")
	if furn:
		var sticks: Array = furn.find_children("church_candlestick*", "", false, false)
		check(sticks.size() == 2, "two altar candlesticks (got %d)" % sticks.size())
		if sticks.size() == 2:
			var a: Vector3 = (sticks[0] as Node3D).position
			var b: Vector3 = (sticks[1] as Node3D).position
			check(absf(a.x + b.x) < 0.01 and absf(a.y - b.y) < 0.01 and absf(a.z - b.z) < 0.01, "candlesticks symmetric")
			if dossal:
				check((sticks[0] as Node3D).global_position.y < dossal.global_position.y + 0.6, "candles low, clear of the dossal's faces")
	# iron prickets on tripod feet either side of the altar (env GLB, or the scripted stand-in)
	var prickets: Array = level.find_children("church_pricket*", "", true, false) + level.find_children("Pricket", "", true, false)
	check(prickets.size() >= 2, "two floor prickets (got %d)" % prickets.size())
	var cross: Node = level.find_child("AltarCrucifix", true, false)
	check(cross != null, "hanging crucifix above the altar")
	if cross:
		# v0.6d: the croce is a real Tuscan croce dipinta (Coppo di Marcovaldo, Christus patiens), its
		# corpus and IHS NAZARENUS REX IUDEORUM titulus painted on the panel
		var painted := cross.find_child("CrocePainted", true, false) as MeshInstance3D
		check(painted != null, "painted croce (Christus patiens) on the hanging crucifix")
		if painted:
			var pm := painted.material_override as StandardMaterial3D
			check(pm != null and pm.albedo_texture != null and pm.albedo_texture.resource_path.ends_with("croce_coppo.png"), "croce carries the Coppo di Marcovaldo painted crucifix")
		check(cross.find_child("CrossChain", true, false) != null, "croce hung on its chain")
	check(level.find_child("MasonMark", true, false) != null, "Tomas's mason's mark on the aumbry")
	check(level.find_child("church_aumbry", true, false) != null, "env aumbry present")
	# nothing that Lent 1300 forbids
	for n in level.find_children("*", "Node3D", true, false):
		var nm := String(n.name).to_lower()
		check(not nm.contains("veil"), "no veiled images before Passiontide: %s" % n.name)
		check(not (nm.contains("flower") or nm.contains("lily") or nm.contains("bouquet")), "no flowers in Lent: %s" % n.name)
	for k in ["pro.vespers", "pro.mira", "pro.tomas", "pro.confess_ask", "pro.confess", "pro.pray", "pro.bell", "pro.after"]:
		check(not DialogueBox.lines_for(k).is_empty(), "dialogue scene %s exists" % k)
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	check(src.contains("church_level.tscn"), "new game opens the prologue")
