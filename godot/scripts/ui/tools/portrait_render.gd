extends Node
## Dedicated portrait stage using the actual dressed in-game models, no world-file modifications.
## Run off screen; writes RAW sources outside repository. One viewport/model at a time.
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	var out := "C:/Users/Jared King/AppData/Local/hermes/cache/scratch/portraits_raw"
	for who in ["corrado", "remnant"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(1000, 1250)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("a0a7c5")
		env.environment.ambient_light_energy = 0.55
		vp.add_child(env)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-25, -35, 0)
		light.light_color = Color("f2ce9e")
		light.light_energy = 1.6
		vp.add_child(light)
		var model := CharacterModel.new()
		vp.add_child(model)
		model.setup("res://assets/characters/elias/elias_modular.glb", ["Idle"])
		preload("res://scripts/actors/style_cast.gd").dress(model, "corrado" if who == "corrado" else "soldier")
		if model.layer:
			model.layer.set_process(false)
			model.layer.set_physics_process(false)
		model.rotation.y = -0.3 if who == "corrado" else 0.25
		model.hold("Idle", 0.2)
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.current = true
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 1.15
		cam.look_at_from_position(Vector3(0, 1.22, 2.8), Vector3(0, 1.22, 0))
		DirAccess.make_dir_recursive_absolute(out.path_join(who))
		for expr in ["neutral", "resolve", "grief"]:
			for mi in model.meshes:
				if not mi.mesh is ArrayMesh:
					continue
				for b in mi.mesh.get_blend_shape_count():
					var shape: String = mi.mesh.get_blend_shape_name(b)
					var value := 0.0
					if shape == "hardness" and expr == "resolve": value = 0.8
					if shape == "fatigue" and expr == "grief": value = 0.8
					mi.set_blend_shape_value(b, value)
			for i in 12: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path := out.path_join(who).path_join(expr + ".png")
			var image := vp.get_texture().get_image()
			print("PORTRAIT_RENDER ", path, " result=", image.save_png(path))
		vp.queue_free()
		await get_tree().process_frame
	get_tree().quit()
