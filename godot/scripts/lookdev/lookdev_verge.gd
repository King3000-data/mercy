extends Node3D
## Shot-local loose limestone and roadside scrub. Does not alter terrain/collision.
func build(shot: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13000310
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.36, 0.32, 0.25)
	stone.roughness = 0.98
	stone.albedo_texture = load("res://assets/textures/stone_masonry/rubble_wall/rubble_wall_albedo.jpg")
	stone.uv1_triplanar = true
	stone.uv1_world_triplanar = true
	stone.uv1_scale = Vector3.ONE * 1.2
	var rock := SphereMesh.new()
	rock.radius = 1.0
	rock.height = 2.0
	rock.radial_segments = 9
	rock.rings = 5
	rock.material = stone
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rock
	mm.instance_count = 95
	var p0: Vector3 = shot.get("elias_pos")
	var t: Vector3 = shot.get("lane_t")
	var side: Vector3 = shot.get("lane_side")
	for i in mm.instance_count:
		var along := rng.randf_range(-12.0, 21.0)
		var off := rng.randf_range(2.3, 4.2) * (-1.0 if i % 3 else 1.0)
		var p := p0 + along * t + off * side
		p.y = float(shot.call("ground", p.x, p.z)) - 0.035
		var sc := rng.randf_range(0.05, 0.15)
		if i % 13 == 0:
			sc = 0.25
		var basis := Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(sc * 1.6, sc * 0.65, sc))
		mm.set_instance_transform(i, Transform3D(basis, p))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	add_child(instance)
