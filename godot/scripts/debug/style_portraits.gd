extends Node
## Reproducible renderer-authored portraits. No generated/painted-over screenshots.
func _ready() -> void:run.call_deferred()
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/portraits"))
	for who in ["elias","tomas","corrado"]:
		var vp:=SubViewport.new();vp.size=Vector2i(768,768);vp.own_world_3d=true
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var e:=WorldEnvironment.new();e.environment=Environment.new()
		e.environment.background_mode=Environment.BG_COLOR
		e.environment.background_color=Color("292638")
		e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		e.environment.ambient_light_color=Color("a0a7c5")
		e.environment.ambient_light_energy=0.65
		e.environment.tonemap_mode=Environment.TONE_MAPPER_ACES
		vp.add_child(e)
		var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-30,-35,0)
		sun.light_color=Color("f0cf9d");sun.light_energy=1.8;vp.add_child(sun)
		var model:=CharacterModel.new();vp.add_child(model)
		model.setup("res://assets/characters/tomas/tomas.glb" if who=="tomas" else "res://assets/characters/elias/elias_modular.glb",["Idle"])
		if who=="corrado":preload("res://scripts/actors/style_cast.gd").dress(model,who)
		elif who=="elias":
			var look:=EliasLook.new();look.character=model.model;look.hood=false;model.add_child(look)
		else:
			var materials := EliasLook.new()
			for mi in model.meshes:materials._convert_materials(mi)
			materials.free()
		model.rotation.y=-0.25
		model.hold("Idle",0.2)
		var cam:=Camera3D.new();vp.add_child(cam);cam.current=true
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=0.88
		cam.look_at_from_position(Vector3(0,1.48,2.8),Vector3(0,1.48,0))
		preload("res://scripts/world/style_world.gd").ink_camera(cam)
		for i in 60:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		for mi in model.meshes:
			if mi.visible and mi.skin:
				var baked: ArrayMesh = mi.bake_mesh_from_current_skeleton_pose()
				print("POSE_BOUNDS ",who," ",mi.name," rest=",mi.get_aabb()," posed=",baked.get_aabb()," transform=",mi.transform)
		var path:="res://assets/ui/portraits/%s.png"%who
		var err:=vp.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
		print("STYLE_PORTRAIT ",path," result=",err)
		vp.queue_free();await get_tree().process_frame
	get_tree().quit()
