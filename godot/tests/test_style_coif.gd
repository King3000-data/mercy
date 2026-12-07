extends TestCase
func test_coif_stays_inside_human_scale() -> void:
	var root := preload("res://assets/characters/elias/elias_modular.glb").instantiate()
	var coif: MeshInstance3D = root.find_child("elias_coif",true,false)
	check(coif != null,"mail coif exists")
	if coif:
		check(coif.get_aabb().size.length()<0.75,"coif must not produce the 22-metre spikes seen in renderer")
	root.free()
