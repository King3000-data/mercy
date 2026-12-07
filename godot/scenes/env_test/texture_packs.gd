extends Node3D
## Texture-pack preview (agent ENVIRONMENT). Builds itself from every material in
## res://assets/textures/<pack>/<surface>/<surface>.tres so new surfaces appear automatically.
## Each surface: a sphere + a 2 m wall tile (shows tiling at real scale) + a label.
##
## Command line (after `--`):  shot=<abs png path>  light=studio|night  pack=<name>  frames=<n>
## e.g. Godot --path godot res://scenes/env_test/texture_packs.tscn -- shot=C:/x.png light=night

const ROOT := "res://assets/textures/"
var args := {}
var frame := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var only: String = args.get("pack", "")
	var mats: Array = []  # [pack, name, material]
	for pack in DirAccess.get_directories_at(ROOT):
		if only != "" and pack != only:
			continue
		for surf in DirAccess.get_directories_at(ROOT + pack):
			var p := "%s%s/%s/%s.tres" % [ROOT, pack, surf, surf]
			if ResourceLoader.exists(p):
				mats.append([pack, surf, load(p)])
			elif pack == "decals":
				mats.append([pack, surf, null])
	var cols := 8 if only == "" else mini(4, maxi(mats.size(), 1))
	var sx := 2.6
	var sz := 3.2
	for i in mats.size():
		var e: Array = mats[i]
		var x := (i % cols) * sx - (cols - 1) * sx * 0.5
		var z := float(i / cols) * sz
		_add_sample(Vector3(x, 0, z), e[0], e[1], e[2])
	var rows := int(ceil(mats.size() / float(cols)))
	# floor
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(cols * sx + 4, rows * sz + 6)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.16, 0.15, 0.14)
	fm.roughness = 0.9
	fl.material_override = fm
	fl.position = Vector3(0, -1.0, (rows - 1) * sz * 0.5)
	add_child(fl)
	_lights(args.get("light", "studio"), rows * sz)
	var cam := Camera3D.new()
	cam.fov = 38
	var dist := maxf(cols * sx, rows * sz) * (1.15 if only == "" else 1.0)
	cam.position = Vector3(0, dist * (0.55 if only == "" else 0.32), (rows - 1) * sz * 0.5 + dist * 0.95)
	add_child(cam)
	cam.look_at(Vector3(0, 0, (rows - 1) * sz * 0.5 - 0.6))
	cam.current = true


func _add_sample(pos: Vector3, pack: String, surf: String, mat: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	if pack == "decals":
		var wall := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2, 2, 0.3)
		wall.mesh = bm
		var wm := load(ROOT + "plaster_fresco/intonaco/intonaco.tres")
		wall.material_override = wm
		wall.position = Vector3(0, 0, -0.6)
		root.add_child(wall)
		var dc := Decal.new()
		dc.size = Vector3(1.8, 1.0, 1.8)
		dc.rotation_degrees = Vector3(90, 0, 0)
		dc.position = Vector3(0, 0, -0.45)
		dc.texture_albedo = load("%s%s/%s/%s_albedo.png" % [ROOT, pack, surf, surf])
		root.add_child(dc)
	elif pack == "grass_foliage" or pack == "fire_smoke":
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2, 2)
		q.mesh = qm
		if pack == "fire_smoke":
			var fsm := StandardMaterial3D.new()
			var src: StandardMaterial3D = mat
			if src == null:
				fsm.albedo_texture = load("%s%s/%s/%s_emit.png" % [ROOT, pack, surf, surf])
				fsm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			else:
				fsm.albedo_texture = src.albedo_texture
				fsm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				fsm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				fsm.blend_mode = src.blend_mode
			q.material_override = fsm
		else:
			q.material_override = mat
		root.add_child(q)
	else:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.1
		s.mesh = sm
		s.material_override = mat
		s.position = Vector3(0.55, -0.4, 0.5)
		root.add_child(s)
		var w := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(2, 2, 0.2)
		w.mesh = b
		w.material_override = mat
		w.position = Vector3(0, 0, -0.5)
		root.add_child(w)
	var lb := Label3D.new()
	lb.text = "%s\n%s" % [pack, surf]
	lb.font_size = 40
	lb.pixel_size = 0.004
	lb.outline_size = 10
	lb.position = Vector3(0, -1.0, 1.2)
	lb.rotation_degrees = Vector3(-60, 0, 0)
	root.add_child(lb)


func _lights(kind: String, depth: float) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	# a sky so metals have something to reflect (a flat colour makes gold/bronze read black)
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	sky.sky_material = psm
	e.sky = sky
	e.background_mode = Environment.BG_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	var key := DirectionalLight3D.new()
	var rim := DirectionalLight3D.new()
	key.shadow_enabled = true
	if kind == "night":
		psm.sky_top_color = Color(0.03, 0.04, 0.08)
		psm.sky_horizon_color = Color(0.25, 0.12, 0.06)   # fire glow on the horizon
		psm.ground_bottom_color = Color(0.02, 0.02, 0.02)
		psm.ground_horizon_color = Color(0.2, 0.1, 0.05)
		psm.sky_energy_multiplier = 0.6
		e.background_color = Color(0.02, 0.025, 0.04)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.20, 0.24, 0.36)
		e.ambient_light_energy = 0.55
		key.light_color = Color(0.55, 0.65, 1.0)   # moonlight
		key.light_energy = 0.35
		rim.light_color = Color(0.55, 0.68, 1.0)
		rim.light_energy = 0.6
		for i in 3:
			var f := OmniLight3D.new()   # fires
			f.light_color = Color(1.0, 0.55, 0.22)
			f.light_energy = 6.0
			f.omni_range = 14.0
			f.shadow_enabled = i == 1
			f.position = Vector3(-9 + i * 9, 1.5, depth * 0.5 + 2.0)
			add_child(f)
	else:
		e.background_color = Color(0.34, 0.36, 0.40)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.62, 0.64, 0.70)
		e.ambient_light_energy = 0.7
		key.light_color = Color(1.0, 0.94, 0.84)
		key.light_energy = 1.6
		rim.light_color = Color(0.55, 0.68, 1.0)
		rim.light_energy = 0.8
	env.environment = e
	add_child(env)
	key.rotation_degrees = Vector3(-50, -35, 0)
	rim.rotation_degrees = Vector3(-20, 160, 0)
	add_child(key)
	add_child(rim)


func _process(_d: float) -> void:
	frame += 1
	if args.has("shot") and frame == int(args.get("frames", "12")):
		var img := get_viewport().get_texture().get_image()
		img.save_png(args["shot"])
		print("ENV_SHOT_SAVED ", args["shot"])
		get_tree().quit()
