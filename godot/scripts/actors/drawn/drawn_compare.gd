extends Node3D
## DRAW capture stage: old 3-D Elias vs drawn-look 3-D Elias, same rig, same frame, same lights.
## Run off-screen (never --headless):
##   godot --path godot --position 10000,10000 res://scenes/debug/drawn_compare.tscn -- shot=compare out=C:/x.png
## shot = compare | face | run | attack | turn     look = both | drawn | model     expr = neutral|anger|hurt

var args := {}
var cam: Camera3D
var figs: Array = []   # [CharacterModel, DrawnLook or null]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() == 2 else "1"
	get_window().size = Vector2i(int(args.get("w", 1600)), int(args.get("h", 900)))
	DrawnLook.outline_scale = float(args.get("ol", 1.0))
	_stage()
	var look := String(args.get("look", "both"))
	var shot := String(args.get("shot", "compare"))
	if look == "both":
		_fig(false, Vector3(-0.55, 0, 0))
		_fig(true, Vector3(0.55, 0, 0))
	else:
		_fig(look == "drawn", Vector3.ZERO)
	await get_tree().process_frame
	await get_tree().process_frame
	if args.has("expr"):
		for f in figs:
			if f[1]:
				f[1].set_expression(String(args["expr"]))
	if args.has("dbg"):
		print("ANIMS ", figs[0][0].anim.get_animation_list() if figs[0][0].anim else [])
		for f in figs:
			for mi in f[0].find_children("*", "MeshInstance3D", true, false):
				var m: Material = mi.get_surface_override_material(0) if mi.mesh else null
				print("DBG ", mi.name, " vis=", mi.visible, " mat=", m.resource_name if m else "-",
					" shader=", (m as ShaderMaterial).shader.resource_path if m is ShaderMaterial else "-",
					" next=", m.next_pass != null if m else false, " overlay=", mi.material_overlay != null,
					" override=", mi.material_override != null)
	match shot:
		"spheretest":
			var s := MeshInstance3D.new()
			s.mesh = SphereMesh.new()
			var sm := ShaderMaterial.new()
			sm.shader = DrawnLook.CEL
			var ol := ShaderMaterial.new()
			ol.shader = DrawnLook.OUTLINE
			ol.set_shader_parameter("width_px", 8.0)
			ol.set_shader_parameter("width_world_min", float(args.get("wmin", 0.0015)))
			ol.set_shader_parameter("width_world_max", float(args.get("wmax", 0.018)))
			sm.next_pass = ol
			s.set_surface_override_material(0, sm)
			s.position = Vector3(1.2, 1.0, 0)
			add_child(s)
			await _still("full")
		"run":
			await _strip("Jog_Fwd", 8, 0.0)
		"attack":
			await _strip("Sword_Attack", 8, 0.0)
		"turn":
			await _turn()
		"posetest":
			await _posetest()
		_:
			await _still(shot)
	get_tree().quit()


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(String(args.get("bg", "#5a5d6b")))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8a90a8")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()     # warm key from upper screen-left-front
	key.light_color = Color("#ffe6c4")
	key.light_energy = 1.6
	key.rotation_degrees = Vector3(-38, -58, 0)
	key.shadow_enabled = true
	add_child(key)
	var back := DirectionalLight3D.new()    # cool fill from behind-right
	back.light_color = Color("#6f7fb8")
	back.light_energy = 0.35
	back.rotation_degrees = Vector3(-20, 150, 0)
	add_child(back)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#4a4640")
	floor.material_override = fm
	add_child(floor)
	cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)


func _fig(drawn: bool, at: Vector3) -> void:
	var cm := CharacterModel.new()
	add_child(cm)
	cm.setup("res://assets/characters/elias/elias_modular.glb")
	cm.position = at
	var look := EliasLook.new()
	look.character = cm.model
	look.hood = args.get("hood", "0") == "1"
	cm.model.add_child(look)
	var dl: DrawnLook = null
	if drawn:
		dl = DrawnLook.new()
		cm.model.add_child(dl)
		dl.apply(cm.model)
	if args.get("weapon", "none") != "none" and cm.hand_r:
		var w: Node3D = Fx.make_sword() if args.get("weapon", "none") == "sword" else Fx.make_staff()
		cm.hand_r.add_child(w)
		w.position = Vector3(0, 0.08, 0.02)
		w.rotation_degrees = Vector3(90, 0, 0)
	cm.rotation_degrees.y = float(args.get("yaw", 25))
	figs.append([cm, dl])


func _frame_cam(kind: String) -> void:
	var n := figs.size()
	if kind == "face":
		cam.fov = 14
		cam.position = Vector3(0, 1.50, 2.6 + 1.2 * (n - 1))
		cam.look_at(Vector3(0, 1.47, 0))
	elif kind == "gameplay":
		cam.fov = 30
		cam.position = Vector3(0, 2.2, 9.0)
		cam.look_at(Vector3(0, 0.9, 0))
	else:
		cam.fov = 30
		cam.position = Vector3(0, 1.0, 4.0 + 1.0 * (n - 1))
		cam.look_at(Vector3(0, 0.88, 0))


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SAVED ", path)


func _still(kind: String) -> void:
	_frame_cam(kind)
	for f in figs:
		f[0].play("Idle")
	for i in 20:
		await get_tree().process_frame
	await _snap(String(args.get("out", "user://drawn_compare.png")))


func _turn() -> void:
	_frame_cam("full")
	var out := String(args.get("out", "user://turn.png"))
	var tiles: Array[Image] = []
	for yaw in [0, 45, 90, 180]:
		for f in figs:
			f[0].rotation_degrees.y = yaw
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		tiles.append(get_viewport().get_texture().get_image())
	_save_strip(tiles, out)


## DrawnPose axis check: one tile per parameter, that parameter exaggerated to +30, the rest 0 (first tile = all 0).
func _posetest() -> void:
	_frame_cam("full")
	var out := String(args.get("out", "user://posetest.png"))
	var names := ["", "hips_tilt", "hips_twist", "chest_tilt", "chest_twist", "head_turn", "head_tilt", "leg_in",
		"free_knee", "arm_down", "elbow"]
	var tiles: Array[Image] = []
	for f in figs:
		f[0].rotation_degrees.y = float(args.get("yaw", 0))
		f[0].play("Idle")
	for nm in names:
		for f in figs:
			var p: DrawnPose = f[1].pose if f[1] else null
			if p == null:
				continue
			for k in names:
				if k != "":
					p.set(k, 0.0)
			if nm != "":
				p.set(nm, 30.0)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		tiles.append(get_viewport().get_texture().get_image())
	_save_strip(tiles, out)


func _strip(clip: String, n: int, _t0: float) -> void:
	_frame_cam("full")
	var out := String(args.get("out", "user://strip.png"))
	var tiles: Array[Image] = []
	for f in figs:
		f[0].rotation_degrees.y = float(args.get("yaw", 70))
		if f[1] and f[1].pose:
			f[1].pose.weight = 0.0   # locomotion/attack clips: the idle layer is faded out in game too
	for i in n:
		for f in figs:
			var ap: AnimationPlayer = f[0].anim
			ap.play(clip, 0.0)
			ap.seek(ap.get_animation(clip).length * float(i) / n, true)
			ap.speed_scale = 0.0
		for k in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		tiles.append(get_viewport().get_texture().get_image())
	_save_strip(tiles, out)


func _save_strip(tiles: Array[Image], out: String) -> void:
	var w := tiles[0].get_width()
	var h := tiles[0].get_height()
	var cw := int(w * 0.5) if figs.size() == 1 else w
	var sheet := Image.create(cw * tiles.size(), h, false, tiles[0].get_format())
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i((w - cw) / 2, 0, cw, h), Vector2i(i * cw, 0))
	sheet.save_png(out)
	print("SAVED ", out)
