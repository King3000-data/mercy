extends Node3D
## DRAW cast look-match captures: loads an NPC GLB exactly the way the levels do (CharacterModel + EliasLook
## material conversion + ink hull, idle clip) and renders full-body front / 3-4 / side / back plus front and side
## torso close-ups on one wide strip, for side-by-side review against the character-bible sheets.
## Run off-screen and NOT --headless:
##   godot --path godot --position 10000,10000 res://scenes/debug/cast_capture.tscn -- \
##         glb=res://assets/characters/mira/mira.glb out=C:/x.png [clip=Idle] [rim=#5fd0ff] [close=1]

const TILE := Vector2i(480, 840)
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() == 2 else "1"
	if args.has("rim"):
		RenderingServer.global_shader_parameter_set("mercy_rim_color", Color(String(args["rim"])))
	_stage()
	var c := CharacterModel.new()
	add_child(c)
	c.setup(String(args.get("glb", "res://assets/characters/mira/mira.glb")), [String(args.get("clip", "Idle"))])
	if args.get("raw", "0") != "1":          # raw=1: imported materials, no ink hull (debugging)
		var look := EliasLook.new()
		for mi in c.meshes:
			look._convert_materials(mi)
		look.free()
		preload("res://scripts/actors/style_figure.gd").outline(c, 0.012)
	if args.has("only"):                     # only=skirt,body: hide every other mesh (debugging)
		for mi in c.meshes:
			mi.visible = false
			for k in String(args["only"]).split(","):
				if k in String(mi.name):
					mi.visible = true
	if args.get("noanim", "0") == "1":
		c.anim.stop()
		for i in c.skel.get_bone_count():
			c.skel.set_bone_pose(i, c.skel.get_bone_rest(i))
	else:
		c.play(String(args.get("clip", "Idle")))
	_capture_size(TILE)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for i in 20:
		await get_tree().process_frame
	var aabb := _aabb(c)
	var h := aabb.size.y
	print("HEIGHT ", snappedf(h, 0.001), " min_y ", snappedf(aabb.position.y, 0.001))
	if args.get("dbg", "0") == "1":
		for mi in c.meshes:
			var m := mi as MeshInstance3D
			print("  MESH ", m.name, " vis ", m.visible, " aabb ", m.global_transform * m.get_aabb())
	var shots: Array = []
	for yaw in [0.0, 35.0, 90.0, 180.0]:
		shots.append([yaw, 0.5 * h, 2.2 * h + 0.6, 30.0])
	if args.get("close", "1") == "1":
		shots.append([0.0, 0.72 * h, 1.9, 22.0])    # chest / torso close-up, front
		shots.append([90.0, 0.72 * h, 1.9, 22.0])   # chest / torso close-up, side
	var strip := Image.create(TILE.x * shots.size(), TILE.y, false, Image.FORMAT_RGBA8)
	for k in shots.size():
		var s: Array = shots[k]
		var yaw := deg_to_rad(float(s[0]))
		var tgt := Vector3(0, float(s[1]), 0)
		cam.fov = float(s[3])
		cam.global_position = tgt + Vector3(sin(yaw), 0.0, cos(yaw)) * float(s[2]) + Vector3(0, 0.05, 0)
		cam.look_at(tgt)
		for i in 4:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		if img.get_size() != TILE:
			img.resize(TILE.x, TILE.y)
		strip.blit_rect(img, Rect2i(Vector2i.ZERO, TILE), Vector2i(TILE.x * k, 0))
	var out := String(args.get("out", "user://cast_capture.png"))
	strip.save_png(out)
	if args.get("ortho", "1") == "1":
		cam.current = false
		var tl := await _ortho_tiles(h, [0.0, 35.0, 90.0], func(y: float) -> void: c.rotation_degrees.y = y)
		var w := 0
		for t in tl:
			w += t.get_width()
		var os_ := Image.create(w, tl[0].get_height(), false, Image.FORMAT_RGBA8)
		var x := 0
		for t in tl:
			os_.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(x, 0))
			x += t.get_width()
		os_.save_png(out.get_basename() + "_ortho.png")
		print("SAVED ", out.get_basename() + "_ortho.png")
	print("SAVED ", out)
	get_tree().quit()


func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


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
	var key := DirectionalLight3D.new()
	key.light_energy = 1.6
	key.light_color = Color("#ffe6c8")
	key.shadow_enabled = true
	add_child(key)
	key.look_at_from_position(Vector3(-2, 3, 3), Vector3.ZERO)
	var back := DirectionalLight3D.new()
	back.light_energy = 0.35
	back.light_color = Color("#9fb4ff")
	add_child(back)
	back.look_at_from_position(Vector3(2, 2, -3), Vector3.ZERO)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_m.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#5c5246")
	floor_m.material_override = fm
	add_child(floor_m)


## BC renders characters through an ORTHOGRAPHIC camera: front / 3-4 / side at the gameplay frame size (same visible
## height as the side-on gameplay lens at its focus: 2 * DIST * tan(FOV / 2) = ~6.3 m over a 1080 px frame), eye at
## EYE_H, no tilt. Each tile is the native-resolution crop around the figure (what the player sees), upscaled 2x
## nearest so single pixels stay honest.
func _ortho_tiles(fig_h: float, yaws: Array, set_yaw: Callable) -> Array[Image]:
	const SOF = preload("res://scripts/camera/side_on_frame.gd")
	_capture_size(Vector2i(1920, 1080))
	var oc := Camera3D.new()
	add_child(oc)
	oc.projection = Camera3D.PROJECTION_ORTHOGONAL
	oc.keep_aspect = Camera3D.KEEP_HEIGHT
	oc.size = float(args.get("osize", 9.0))   # bc-style-research §3.5: size = hero_height / 0.19 (Elias ~19 % of frame)
	oc.position = Vector3(0, SOF.EYE_H, SOF.DIST)
	oc.current = true
	var ppm := 1080.0 / oc.size
	var ground := int(540.0 + SOF.EYE_H * ppm)
	var ch := int((fig_h + 0.25) * ppm)
	var cw := int(ch * 0.62)
	var tiles: Array[Image] = []
	for yaw in yaws:
		set_yaw.call(float(yaw))
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var crop := img.get_region(Rect2i(960 - cw / 2, ground + int(0.1 * ppm) - ch, cw, ch))
		crop.resize(cw * 2, ch * 2, Image.INTERPOLATE_NEAREST)
		tiles.append(crop)
	print("ORTHO size ", snappedf(oc.size, 0.01), " px/m ", snappedf(ppm, 0.1))
	return tiles


## Captures run in a FULLSCREEN window (Jared). The root viewport renders at a fixed content-scale size so every
## capture keeps its intended pixel size and framing whatever the monitor resolution (letterboxed on screen).
func _capture_size(s: Vector2i) -> void:
	var w := get_window()
	if w.mode != Window.MODE_FULLSCREEN and w.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
		w.size = s
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	w.content_scale_size = s
