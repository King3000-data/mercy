extends Node3D
## DRAW portrait / key-art studio. Poses the drawn-look 3-D characters (drawn_cel + ink hull + painted textures)
## and renders hi-res stills: anatomy comes from the model, never from hand-coded 2-D figure shapes. The 2-D
## finishing pass (line weight, paper grain, blink lids, HUD crop) is assets/portraits/tools/finish.py.
## Run off-screen and NOT --headless:
##   godot --path godot --position 10000,10000 res://scenes/debug/portrait_studio.tscn -- who=elias shot=bust
##         expr=neutral w=800 h=1000 out=C:/x.png        (writes x.png + x.json with eye/head screen points)
## who  = elias | mira | tomas | anselm | corrado | remnant
## shot = bust | key | hand | inspect           expr = neutral | anger | fear | grief | resolve | prayer

const MODELS := {
	"elias": "res://assets/characters/elias/elias_modular.glb",
	# round 4: DRAW's own MPFB builds (blender/scripts/build_cast_r4.py) - distinct male heads, mail, knee surcoat;
	# Mira in a high-necked long-sleeved cotta. FIX's in-game GLBs are untouched.
	"corrado": "res://assets/characters/cast_r4/corrado/corrado.glb",
	"remnant": "res://assets/characters/cast_r4/remnant/remnant.glb",
	"mira": "res://assets/characters/cast_r4/mira/mira.glb",
	"tomas": "res://assets/characters/tomas/tomas.glb",
	"anselm": "res://assets/characters/anselm/anselm.glb",
}
const STYLE_CAST := preload("res://scripts/actors/style_cast.gd")
const FWD := Vector3(0, 0, 1)
const UP := Vector3(0, 1, 0)
const LEFT := Vector3(1, 0, 0)    # the character's left

var args := {}
var cam: Camera3D
var cm: CharacterModel
var dl: DrawnLook
var pose: StudioPose
var who := "elias"
var expr := "neutral"
var props: Array = []   # [node, kind, side]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() == 2 else "1"
	who = String(args.get("who", "elias"))
	expr = String(args.get("expr", "neutral"))
	var shot := String(args.get("shot", "bust"))
	get_window().size = Vector2i(int(args.get("w", 800)), int(args.get("h", 1000)))
	get_viewport().transparent_bg = true
	DrawnLook.outline_scale = float(args.get("ol", 1.6))
	StudioPose.palm_sign = float(args.get("palm", -1.0))   # verified: hand test shot, round 3
	DrawnSkin.debug = String(args.get("dbgmesh", ""))
	_stage()
	_char()
	await get_tree().process_frame
	await get_tree().process_frame
	if shot == "inspect":
		await _inspect()
		get_tree().quit()
		return
	_pose(shot)
	for i in 4:
		await get_tree().process_frame
	_place_props()
	_frame(shot)
	if shot == "key":
		_wind(Vector3(float(args.get("windx", 0.30)), 0.0, float(args.get("windz", -0.45))))
	for i in 16:
		await get_tree().process_frame
	_place_props()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := String(args.get("out", "user://studio.png"))
	img.save_png(out)
	_img_w = img.get_width()
	_write_points(out.get_basename() + ".json")
	if String(args.get("gbuf", "1")) == "1":
		await _gbuffer(out.get_basename())
	print("SAVED ", out)
	get_tree().quit()


# ---------------------------------------------------------------- aux passes for the finishing pass's ink lines
const GBUF := preload("res://shaders/drawn/drawn_gbuffer.gdshader")


func _gbuffer(base: String) -> void:
	# swap every surface to the g-buffer shader (keeping hair-card cutouts), render normals then depth+part-id
	var mats: Array = []   # [ShaderMaterial, ...] to switch mode
	var ids := {}
	var head := _bone_world("Head")
	var dist := cam.global_position.distance_to(head)
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var key := _part_key(String(mi.name))
		if not ids.has(key):
			ids[key] = (ids.size() * 37 % 97 + 2) / 100.0
		var srcs: Array = []
		if mi.material_override:
			srcs = [mi.material_override]
		else:
			for i in mi.mesh.get_surface_count():
				srcs.append(mi.get_active_material(i))
		var made: Array = []
		for s in srcs:
			var g := ShaderMaterial.new()
			g.shader = GBUF
			g.set_shader_parameter("near_d", dist - 0.9)
			g.set_shader_parameter("far_d", dist + 0.9)
			g.set_shader_parameter("part_id", ids[key])
			if s is ShaderMaterial:
				for pn in ["drape_enabled", "drape_fold_amp", "drape_folds", "drape_hang", "hood_inflate", "drape_wind",
						"drape_shoulder_y", "drape_hem_y", "drape_axis", "hood_y", "drape_sway"]:
					var pv: Variant = (s as ShaderMaterial).get_shader_parameter(pn)
					if pv != null:
						g.set_shader_parameter(pn, pv)
			if s is ShaderMaterial and (s as ShaderMaterial).get_shader_parameter("cutout"):
				g.set_shader_parameter("cutout", true)
				var at: Variant = (s as ShaderMaterial).get_shader_parameter("alpha_tex")
				if not at:
					at = (s as ShaderMaterial).get_shader_parameter("paint_tex")
				g.set_shader_parameter("alpha_tex", at)
			made.append(g)
			mats.append(g)
		if mi.material_override:
			mi.material_override = made[0]
		else:
			for i in made.size():
				mi.set_surface_override_material(i, made[i])
	for m in 2:
		for g: ShaderMaterial in mats:
			g.set_shader_parameter("mode", m)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(base + ("_n.png" if m == 0 else "_d.png"))
	var f := FileAccess.open(base + "_ids.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(ids))
	f.close()


func _part_key(n: String) -> String:
	# group surfaces that should not draw lines between each other (one id per garment / body part)
	n = n.to_lower()
	for w in ["hair", "brow", "lash", "beard", "stubble", "eye", "body", "skin", "head"]:
		if n.contains(w):
			return {"brow": "hair", "lash": "lash", "beard": "hair", "stubble": "body", "skin": "body",
				"head": "body"}.get(w, w)
	return n


# ---------------------------------------------------------------- stage
func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(String(args.get("bgc", "#00ff00")))   # chroma: keyed out by finish.py
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8a90a8")
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# cinematic key: warm, high, from screen-left-front (the side the character faces); no cast shadows - the
	# cel ramp draws the form and self-shadow acne reads as dirt on painted textures
	var key := DirectionalLight3D.new()
	key.light_color = Color("#ffe2bc")
	key.light_energy = float(args.get("key", 1.55))
	key.rotation_degrees = Vector3(float(args.get("kp", -30)), float(args.get("ky", -58)), 0)
	add_child(key)
	var back := DirectionalLight3D.new()     # cool fill from behind-right: keeps the shadow side readable
	back.light_color = Color("#6f7fb8")
	back.light_energy = 0.3
	back.rotation_degrees = Vector3(-15, 150, 0)
	add_child(back)
	RenderingServer.global_shader_parameter_set("mercy_rim_color", Color(String(args.get("rim", "#ff8a3a"))))
	RenderingServer.global_shader_parameter_set("mercy_rim_strength", float(args.get("rims", 1.0)))
	cam = Camera3D.new()
	cam.current = true
	add_child(cam)


# ---------------------------------------------------------------- character
func _char() -> void:
	cm = CharacterModel.new()
	add_child(cm)
	cm.setup(MODELS[who])
	if who == "elias":
		var look := EliasLook.new()
		look.character = cm.model
		look.hood = false
		cm.model.add_child(look)
		dl = DrawnLook.new()
		cm.model.add_child(dl)
		dl.apply(cm.model)
		DrawnSkin.apply(cm.model, who, true)   # kit DrawnLook has no painted texture for
		dl.set_expression({"anger": "anger", "fear": "hurt", "grief": "hurt"}.get(expr, "neutral"))
		_set_blend(expr)
	else:
		DrawnSkin.apply(cm.model, who)
	if who == "anselm":
		_skullcap()
	for h in String(args.get("hide", "")).split(",", false):
		for mi: MeshInstance3D in cm.model.find_children("*" + h + "*", "MeshInstance3D", true, false):
			mi.visible = false
	if cm.foot:
		cm.foot.active = false
	if cm.layer:
		cm.layer.active = false
		cm.layer.set_process(false)
	pose = StudioPose.new()
	pose.name = "StudioPose"
	pose.debug_left = int(args.get("dbg", 0))
	cm.skel.add_child(pose)


func _set_blend(e: String) -> void:
	for mi: MeshInstance3D in cm.model.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh is ArrayMesh:
			continue
		for b in (mi.mesh as ArrayMesh).get_blend_shape_count():
			var n := (mi.mesh as ArrayMesh).get_blend_shape_name(b)
			var v := 0.0
			if n == "hardness":
				v = {"anger": 0.9, "resolve": 0.6}.get(e, 0.0)
				if who == "corrado":
					v = maxf(v, 0.7)
			if n == "fatigue":
				v = {"grief": 0.8, "fear": 0.5, "prayer": 0.4}.get(e, 0.0)
				if who == "remnant":
					v = maxf(v, 0.9)
			mi.set_blend_shape_value(b, v)


func _skullcap() -> void:
	# Anselm: a period black skullcap (pileolus) over the crown - reads as clergy, not a bandage
	var ba := BoneAttachment3D.new()
	ba.bone_name = "Head"
	cm.skel.add_child(ba)
	var cap := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.is_hemisphere = true
	sm.radius = float(args.get("capw", 0.084))
	sm.height = float(args.get("caph", 0.058))
	cap.mesh = sm
	cap.material_override = _cel_mat(Color("#1c1a22"))
	var holder := Node3D.new()
	ba.add_child(holder)
	# Head bone rest basis can carry scale/roll: counter it (as style_cast does for the kettle hat)
	holder.basis = cm.skel.get_bone_global_rest(cm.skel.find_bone("Head")).basis.orthonormalized().inverse()
	cap.position = Vector3(float(args.get("capx", 0.0)), float(args.get("capy", 0.118)), float(args.get("capz", -0.012)))
	cap.rotation_degrees = Vector3(float(args.get("capr", -10)), 0, 0)
	holder.add_child(cap)


# ---------------------------------------------------------------- poses
func _pose(shot: String) -> void:
	cm.hold("Idle", 0.25, 0.0)
	if dl and dl.pose:
		dl.pose.weight = 0.0
		dl.pose.set_process(false)
	cm.rotation_degrees.y = float(args.get("yaw", -40))   # round 4: a stronger 3/4
	if shot == "hand":
		pose.ops = [["ik", "Right", Vector3(-0.05, -0.1, 0.4), Vector3(-1, -1, 0)],
			["hand", "Right", Vector3(0, 0.2, 1), Vector3(1, 0, 0)],
			["curl", "Right", float(args.get("curl", 1.0)), 0.8],
			["ik", "Left", Vector3(0.12, -0.1, 0.4), Vector3(1, -1, 0)],
			["hand", "Left", Vector3(0, 0.2, 1), Vector3(0, -1, 0)],
			["fan", "Left", 0.6]]
		return
	if shot == "key":
		pose.ops = _key_ops()
		return
	pose.ops = _bust_ops(who, expr)


func _bust_ops(w: String, e: String) -> Array:
	var o: Array = [["swing", "Spine", FWD, 4.0], ["swing", "Chest", FWD, 3.0],
		# round 4: the body leans into the frame (toward the open side the face looks into)
		["swing", "Spine", LEFT, float(args.get("lean", 4.0))], ["swing", "Chest", LEFT, float(args.get("lean", 4.0)) * 0.6],
		["swing", "Neck", LEFT, -float(args.get("lean", 4.0)) * 0.8]]
	# shoulders: settle down a little so the trapezius reads and the neck is not a stalk
	o += [["swing", "LeftShoulder", -UP, 4.0], ["swing", "RightShoulder", -UP, 4.0]]
	var right: Array = []
	var left: Array = []
	match w:
		"elias", "remnant":
			# right fist on the staff / spear shaft, left hand relaxed on the scrip strap
			right = [["ik", "Right", Vector3(-0.12, 0.09, 0.30), Vector3(-1, -0.6, -0.4)],
				["hand", "Right", Vector3(0.35, 0.0, 1.0), Vector3(1, 0, 0)], ["curl", "Right", 0.8, 0.8]]
			left = [["ik", "Left", Vector3(0.17, -0.36, -0.02), Vector3(1, 0.2, -0.6)],
				["hand", "Left", Vector3(0.1, -1.0, 0.0), Vector3(-1, 0, 0)], ["fan", "Left", 0.6]]   # under the cloak
		"corrado":
			# right hand on the sword grip at the hip, left fist on the belt
			right = [["ik", "Right", Vector3(-0.17, -0.42, 0.14), Vector3(-1, 0.2, -0.6)],
				["hand", "Right", Vector3(0.2, -0.3, 1.0), Vector3(1, 0, 0.2)], ["curl", "Right", 1.0, 0.8]]
			left = [["ik", "Left", Vector3(0.14, -0.44, 0.13), Vector3(1, 0.3, -0.6)],
				["hand", "Left", Vector3(-0.4, -1, 0.3), Vector3(-1, 0, -0.5)], ["curl", "Left", 0.85, 0.6]]
		"mira":
			# left hand at the breastbone holding her keepsake; right arm down, hand relaxed
			left = [["ik", "Left", Vector3(0.02, -0.03, 0.15), Vector3(1, -1, -0.3)],
				["hand", "Left", Vector3(-0.7, 0.4, 0.2), Vector3(-0.2, 0, -1)], ["fan", "Left", 0.55]]
			right = [["ik", "Right", Vector3(-0.12, -0.42, 0.12), Vector3(-1, -0.2, -0.5)],
				["hand", "Right", Vector3(0.2, -1, 0.3), Vector3(0.7, 0, -0.6)], ["fan", "Right", 0.8]]
		"tomas":
			# thumbs hooked in the belt, fingers loose over the apron
			right = [["ik", "Right", Vector3(-0.06, -0.02, 0.19), Vector3(-1, -0.6, -0.3)],
				["hand", "Right", Vector3(0.25, -1, 0.15), Vector3(0, 0, -1)], ["fan", "Right", 1.0]]
			left = [["ik", "Left", Vector3(0.13, -0.42, 0.16), Vector3(1, 0, -0.5)],
				["hand", "Left", Vector3(-0.25, -1, 0.15), Vector3(0, 0, -1)], ["fan", "Left", 1.0]]
		"anselm":
			# both hands hold a closed book against the chest
			right = [["ik", "Right", Vector3(-0.08, -0.04, 0.23), Vector3(-1, -0.6, -0.2)],
				["hand", "Right", Vector3(0.6, 0.15, 0.6), Vector3(0.3, 1, 0)], ["fan", "Right", 0.55]]
			left = [["ik", "Left", Vector3(0.09, -0.02, 0.22), Vector3(1, -0.6, -0.2)],
				["hand", "Left", Vector3(-0.3, 0.7, 0.5), Vector3(-1, 0, 0.3)], ["fan", "Left", 0.7]]
	var head: Array = [["turn", "Head", 6.0]]
	match e:
		"anger":
			o += [["swing", "Spine", FWD, 5.0], ["swing", "Head", FWD, 7.0], ["turn", "Neck", 4.0]]
			if w in ["mira", "tomas"]:
				right = right.slice(0, 2) + [["curl", "Right", 1.0, 0.9]]
		"fear":
			o += [["swing", "Spine", -FWD, 5.0], ["turn", "Head", -14.0], ["swing", "Head", -LEFT, 5.0]]
			if w != "anselm":
				left = [["ik", "Left", Vector3(0.12, 0.0, 0.3), Vector3(1, -1, -0.2)],
					["hand", "Left", Vector3(-0.2, 1, 0.2), Vector3(-0.2, 0, 1)], ["fan", "Left", 0.3]]
		"grief":
			o += [["swing", "Neck", FWD, 8.0], ["swing", "Head", FWD, 14.0], ["swing", "Spine", FWD, 4.0]]
			if w in ["elias", "remnant", "corrado", "tomas"]:
				left = [["ik", "Left", Vector3(0.0, -0.06, 0.12), Vector3(1, -1, -0.4)],
					["hand", "Left", Vector3(-1, 0.25, 0), Vector3(0, 0, -1)], ["fan", "Left", 0.55]]
		"resolve":
			o += [["swing", "Head", -FWD, 5.0], ["swing", "Chest", -FWD, 3.0]]
			head = [["turn", "Head", 2.0]]
		"prayer":
			o += [["swing", "Head", FWD, 16.0], ["swing", "Neck", FWD, 5.0]]
			right = [["ik", "Right", Vector3(-0.025, -0.12, 0.25), Vector3(-1, -1, -0.2)],
				["hand", "Right", Vector3(0, 1, 0.35), Vector3(1, 0, 0)], ["fan", "Right", 0.12]]
			left = [["ik", "Left", Vector3(0.025, -0.12, 0.25), Vector3(1, -1, -0.2)],
				["hand", "Left", Vector3(0, 1, 0.35), Vector3(-1, 0, 0)], ["fan", "Left", 0.12]]
	return o + head + right + left


func _key_ops() -> Array:
	# Elias key art: 3/4 hero stance - weight on the right leg, left leg forward and relaxed, staff planted at his
	# right side in a firm grip, left hand on the scrip strap, chest open, chin a touch up
	return [
		["swing", "Hips", LEFT, 3.0], ["turn", "Hips", -8.0], ["turn", "UpperChest", 10.0],
		["swing", "Chest", -FWD, 3.0], ["swing", "Head", -FWD, 3.0], ["turn", "Head", 10.0],
		["swing", "RightUpperLeg", LEFT, 5.0], ["swing", "LeftUpperLeg", FWD, 14.0],
		["swing", "LeftUpperLeg", LEFT, -4.0], ["swing", "LeftLowerLeg", -FWD, 18.0],
		["swing", "LeftFoot", -UP, 6.0],
		["ik", "Right", Vector3(-0.28, -0.05, 0.22), Vector3(-1, -0.5, -0.5)],
		["hand", "Right", Vector3(0.3, 0.0, 1.0), Vector3(1, 0, 0)], ["curl", "Right", 1.0, 0.8],
		["ik", "Left", Vector3(0.11, -0.36, 0.15), Vector3(1, -0.4, -0.5)],
		["hand", "Left", Vector3(-0.3, -1.0, 0.25), Vector3(-0.6, 0, -1)], ["fan", "Left", 0.75],
	]


# ---------------------------------------------------------------- props
func _grip_point(side: String) -> Vector3:
	# the centre of a closed fist's tunnel: just in front of the palm, under the proximal knuckles
	var h := _bone_world(side + "Hand")
	var m := _bone_world(side + "MiddleProximal")
	var n := (m - h).normalized().cross((_bone_world(side + "LittleProximal") - _bone_world(side + "IndexProximal")).normalized()).normalized()
	n = n * StudioPose.palm_sign if side == "Left" else -n * StudioPose.palm_sign
	return h.lerp(m, float(args.get("gripl", 0.85))) + n * float(args.get("gripk", 0.03))


func _place_props() -> void:
	var shot := String(args.get("shot", "bust"))
	if props.is_empty():
		if shot == "hand":
			props.append([_shaft(0.018, 1.6, Color("#6b4a30")), "staff", "Right"])
		elif expr != "prayer" and (who == "elias" or shot == "key"):
			props.append([_shaft(0.02, 1.75, Color("#6b4a30")), "staff", "Right"])
		elif expr != "prayer" and who == "remnant":
			props.append([Fx.make_spear(), "spear", "Right"])
		elif who == "anselm" and expr != "prayer":
			props.append([_book(), "book", "both"])
		for p in props:
			add_child(p[0])
	for p in props:
		var n: Node3D = p[0]
		match p[1]:
			"staff":
				n.global_position = _grip_point(p[2])
				n.global_basis = Basis()   # upright
			"spear":
				n.global_position = _grip_point(p[2]) + Vector3(0, -1.0, 0)
				n.global_basis = Basis()
			"book":
				var a := _grip_point("Left")
				var b := _grip_point("Right")
				n.global_position = (a + b) * 0.5 + Vector3(0, 0.02, 0)
				var x := (a - b).normalized()
				var z := x.cross(Vector3.UP).normalized()
				n.global_basis = Basis(x, z.cross(x).normalized(), z).rotated(x, deg_to_rad(-20))


func _cel_mat(c: Color, w := 2.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DrawnLook.CEL
	m.set_shader_parameter("paint_tex", DrawnSkin.flat(c))
	m.set_shader_parameter("rim_amount", 1.0)
	var ol := ShaderMaterial.new()
	ol.shader = DrawnLook.OUTLINE
	ol.set_shader_parameter("width_px", w * DrawnLook.outline_scale)
	m.next_pass = ol
	return m


func _shaft(r: float, length: float, c: Color) -> Node3D:
	# pilgrim's staff: ash shaft, most of it below the grip
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r * 1.1
	cy.height = length
	mi.mesh = cy
	mi.material_override = _cel_mat(c)
	mi.position.y = length * 0.5 - 1.02
	root.add_child(mi)
	return root


func _book() -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.17, 0.05, 0.23)
	mi.mesh = bx
	mi.material_override = _cel_mat(Color("#5a2a24"))
	root.add_child(mi)
	var pages := MeshInstance3D.new()
	var px := BoxMesh.new()
	px.size = Vector3(0.155, 0.04, 0.215)
	pages.mesh = px
	pages.material_override = _cel_mat(Color("#d8c9a4"), 1.2)
	pages.position = Vector3(0, 0, 0.012)
	root.add_child(pages)
	return root


# ---------------------------------------------------------------- camera
func _bone_world(b: String) -> Vector3:
	return cm.skel.global_transform * pose.posed_xf(b).origin


func _frame(shot: String) -> void:
	var head := _bone_world("Head")
	var neck := _bone_world("Neck")
	var aspect := float(get_window().size.x) / float(get_window().size.y)
	if shot == "key":
		# full figure, long lens, camera near hip height
		var top := head.y + 0.28
		var bottom := -0.04
		var hgt := (top - bottom) / float(args.get("fill", 0.86))
		cam.fov = float(args.get("fov", 22))
		var d := hgt * 0.5 / tan(deg_to_rad(cam.fov * 0.5))
		var cy := (top + bottom) * 0.5 - hgt * float(args.get("lift", 0.01))
		cam.position = Vector3(head.x - hgt * aspect * float(args.get("lead", 0.05)), cy, d)
		cam.rotation = Vector3.ZERO
		return
	if shot == "hand":
		var c := _bone_world("RightHand")
		cam.fov = 12
		cam.position = c + Vector3(0, 0.05, 1.3)
		cam.look_at(c)
		return
	# bust: head + shoulders ~45% of the frame height, frame down to about the belt
	var top := head.y + 0.15 * _hscale()
	var shoulders := neck.y - 0.06 * _hscale()
	var hgt := (top - shoulders) / float(args.get("hs", 0.45))
	cam.fov = float(args.get("fov", 16))
	var d := hgt * 0.5 / tan(deg_to_rad(cam.fov * 0.5))
	var cy := top + 0.02 * _hscale() - hgt * 0.5
	# round 4: slight low camera (looking up a few degrees), the frame centre kept where it was
	var low := float(args.get("low", 0.16)) * hgt
	cam.position = Vector3(head.x - hgt * aspect * float(args.get("lead", 0.13 if who == "elias" else 0.07)), cy - low + float(args.get("cy", 0.0)), d)
	cam.rotation = Vector3(atan2(low, d) + deg_to_rad(float(args.get("tilt", 0.0))), 0, 0)


func _hscale() -> float:
	return {"mira": 0.8, "anselm": 0.96}.get(who, 1.0)


## key art: a held gust on the drawn cloak (drawn_drape.gdshaderinc drape_wind) - surface AND ink-hull pass
func _wind(w: Vector3) -> void:
	for mi: MeshInstance3D in cm.model.find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name).to_lower().contains("cloak") or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.material_override if mi.material_override else mi.get_active_material(i)
			while m is ShaderMaterial:
				(m as ShaderMaterial).set_shader_parameter("drape_wind", w)
				m = m.next_pass


# ---------------------------------------------------------------- points for the 2-D finishing pass
func _write_points(path: String) -> void:
	var pts := {"who": who, "expr": expr}
	var head := _bone_world("Head")
	pts["head"] = _px(head)
	pts["head_top"] = _px(head + Vector3(0, 0.15 * _hscale(), 0))
	pts["neck"] = _px(_bone_world("Neck"))
	pts["chest"] = _px(_bone_world("UpperChest"))
	var eyes := _eye_world()
	if eyes.size() == 2:
		pts["eye_l"] = _px(eyes[0])
		pts["eye_r"] = _px(eyes[1])
		pts["eye_rad"] = absf(_px(eyes[0] + cam.global_basis.x * 0.0125)[0] - _px(eyes[0])[0])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(pts))
	f.close()


func _px(p: Vector3) -> Array:
	# viewport coords -> saved-image pixels (the window can be DPI-scaled relative to the render target)
	var v := cam.unproject_position(p)
	var k := float(_img_w) / maxf(get_viewport().get_visible_rect().size.x, 1.0)
	return [v.x * k, v.y * k]


var _img_w := 1


func _eye_world() -> Array:
	var sk := cm.skel
	if sk.find_bone("LeftEye") >= 0 and sk.find_bone("RightEye") >= 0:
		# the retargeted eye bones sit ~5 cm below the actual eyes (measured on the Elias blink test): lift them
		# along the head's posed up axis
		var hb := (pose.posed_xf("Head").basis.orthonormalized() * sk.get_bone_global_rest(sk.find_bone("Head")).basis.orthonormalized().inverse())
		var up := (sk.global_basis * hb * Vector3.UP).normalized() * float(args.get("eyeup", 0.052)) * _hscale()
		return [_bone_world("LeftEye") + up, _bone_world("RightEye") + up]
	var hi := sk.find_bone("Head")
	var to_pose := pose.posed_xf("Head") * sk.get_bone_global_rest(hi).affine_inverse()
	for mi: MeshInstance3D in cm.model.find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name).ends_with("_eyes") or mi.mesh == null:
			continue
		var arr := mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var acc := [Vector3.ZERO, Vector3.ZERO]
		var cnt := [0, 0]
		for v in vs:
			var k := 0 if v.x > 0.0 else 1
			acc[k] += v
			cnt[k] += 1
		if cnt[0] == 0 or cnt[1] == 0:
			return []
		var out := []
		# skinning: v_posed = bone_pose * inverse_bind * v  (the glTF bind is not the skeleton rest here)
		var bind := Transform3D()
		var have_bind := false
		if mi.skin:
			for bi in mi.skin.get_bind_count():
				if mi.skin.get_bind_name(bi) == "Head" or mi.skin.get_bind_bone(bi) == hi:
					bind = mi.skin.get_bind_pose(bi)
					have_bind = true
					break
		var mesh_to_skel := sk.global_transform.affine_inverse() * mi.global_transform
		for k in 2:
			var v: Vector3 = acc[k] / float(cnt[k])
			if have_bind:
				out.append(sk.global_transform * (pose.posed_xf("Head") * (bind * v)))
			else:
				out.append(sk.global_transform * (to_pose * (mesh_to_skel * v)))
		return out
	return []


func _inspect() -> void:
	print("SKEL ", cm.skel.name, " bones=", cm.skel.get_bone_count(), " xf=", cm.skel.global_transform)
	cm.hold("Idle", 0.25, 0.0)
	await get_tree().process_frame
	for b in ["Hips", "UpperChest", "Head", "LeftHand", "RightHand", "LeftToes", "LeftUpperArm", "LeftMiddleProximal"]:
		var i := cm.skel.find_bone(b)
		print("BONE ", b, " skel=", cm.skel.get_bone_global_pose(i).origin, " world=", _bone_world(b))
	for mi: MeshInstance3D in cm.model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var mats := PackedStringArray()
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			mats.append(m.resource_name if m else "-")
		print("MESH ", mi.name, " mats=", ", ".join(mats))
