extends TestCase

func test_dressed_houses_never_fade() -> void:
	# v0.3 lead review: a dressed house fading under its opaque eave left the eave floating
	var env := Node3D.new()
	add_child(env)
	var house := Node3D.new()
	house.set_meta("style_dressed", true)
	env.add_child(house)
	var mesh := MeshInstance3D.new()
	mesh.name = "monteriggioni_house_long"
	mesh.mesh = BoxMesh.new()
	house.add_child(mesh)
	var plain := MeshInstance3D.new()
	plain.name = "wall"
	plain.mesh = BoxMesh.new()
	env.add_child(plain)
	var cam := Camera3D.new()
	env.add_child(cam)
	var fade := OccluderFade.new()
	env.add_child(fade)
	fade.setup(env, cam, env)
	eq(fade.entries.size(), 1, "only the undressed wall can fade")
	env.free()

func test_piazza_and_verges_are_not_occluders() -> void:
	var env := Node3D.new()
	add_child(env)
	for label in ["Piazza", "grass", "verge_stone", "flowers"]:
		var mesh := MeshInstance3D.new()
		mesh.name = label
		mesh.mesh = BoxMesh.new()
		env.add_child(mesh)
	var cam := Camera3D.new()
	env.add_child(cam)
	var fade := OccluderFade.new()
	env.add_child(fade)
	fade.setup(env,cam,env)
	eq(fade.entries.size(),0,"horizontal playfield and low ground cover never fade")
	env.free()

func test_painted_occluders_fade_without_losing_shader() -> void:
	var fade := OccluderFade.new()
	add_child(fade)
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	add_child(node)
	var shader := Shader.new()
	shader.code = "shader_type spatial; uniform float fade_alpha=1.0; void fragment(){ALBEDO=vec3(0.5);ALPHA=fade_alpha;}"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_meta("style_painted", true)
	node.mesh.material = mat
	var e := {"node": node, "mesh": node.mesh, "mats": []}
	fade._make_local_materials(e)
	eq(e.mats.size(), 1, "shader materials must enter occluder fade")
	if e.mats.size() > 0:
		check(e.mats[0] is ShaderMaterial, "paint method is retained")
		check(e.mats[0] != mat, "fade does not affect other instances")
	node.queue_free()
	fade.queue_free()
