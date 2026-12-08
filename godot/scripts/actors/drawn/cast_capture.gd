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
		if args.get("look", "") == "bc":      # look=bc: the drawn-look path for Body/Hair/Cape templates (drawn_cel)
			print("BC materials ", DrawnLook.apply_bc(c.meshes))
		else:
			var look := EliasLook.new()
			for mi in c.meshes:
				look._convert_materials(mi)
			look.free()
		if args.get("ink", "") == "handoff":
			_handoff_ink(c)                      # preview of docs/draw-to-fix-handoff.md §1 (style_figure is FIX's)
		else:
			preload("res://scripts/actors/style_figure.gd").outline(c, 0.012)
	if args.has("only"):                     # only=skirt,body: hide every other mesh (debugging)
		for mi in c.meshes:
			mi.visible = false
			for k in String(args["only"]).split(","):
				if k in String(mi.name):
					mi.visible = true
	if args.get("stand", "0") == "1":
		_stand(c)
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


## stand=1 (lead b10 #5): the approved key-art stand for match sheets - the in-game contrapposto layer
## (DrawnPose) with the arms settled down at the sides, plus the in-game StaffGrip holding an upright staff in the
## right hand (the same modifier the game uses). Pose amounts: arm_down= elbow= (deg).
func _stand(c: CharacterModel) -> void:
	if c.skel == null:
		return
	var pose := DrawnPose.new()
	pose.name = "DrawnPose"
	pose.anim = c.anim
	pose.arm_down = 0.0
	pose.elbow = 0.0
	c.skel.add_child(pose)
	for n in c.skel.get_children():
		if n is FootIK:
			c.skel.move_child(pose, n.get_index())
			break
	if args.get("handdot", "0") == "1":      # debug: where the hand socket really is
		var dot := MeshInstance3D.new()
		var sph := SphereMesh.new(); sph.radius = 0.04; sph.height = 0.08
		dot.mesh = sph
		var dm := StandardMaterial3D.new(); dm.albedo_color = Color.GREEN; dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot.material_override = dm
		c.hand_r.add_child(dot)
	var sp := StandPose.new()
	sp.name = "StandPose"
	sp.left_twist = float(args.get("ltwist", 0))
	c.skel.add_child(sp)
	if args.get("staff", "1") == "1" and c.hand_r:
		var drawn_staff: bool = str(args.get("staff_kind", "drawn")) == "drawn"
		var w: Node3D = DrawnStaff.make() if drawn_staff else Fx.make_staff()
		w.name = "Staff"                       # StaffGrip looks for a "Staff*" child of the hand socket
		c.hand_r.add_child(w)
		w.position = Vector3(0, 0.08, 0.02)
		w.rotation_degrees = Vector3(90, 0, 0)
		var sm := ShaderMaterial.new()
		sm.shader = DrawnLook.CEL
		sm.set_shader_parameter("paint_tint", Color("#7a5234"))
		for m in w.find_children("*", "MeshInstance3D", true, false):
			if not drawn_staff:
				(m as MeshInstance3D).material_override = sm
		var grip := StaffGrip.new()
		grip.name = "StaffGrip"
		grip.anim = c.anim
		grip.arm_out = float(args.get("grip_out", 24))   # key-art stand: staff close at his side (target)
		grip.lean_out = float(args.get("grip_lean", 0.12))
		grip.curl_sign = float(args.get("curl", 1.0))
		grip.fist_along = float(args.get("fist_along", grip.fist_along))
		grip.fist_palm = float(args.get("fist_palm", grip.fist_palm))
		grip.elbow_bend = float(args.get("grip_elbow", 12))   # fist at hip height, forearm forward-down (target)
		grip.arm_fwd = float(args.get("grip_fwd", 4))
		grip.fist_along = 0.035
		grip.thumb_wrap = float(args.get("thumb", grip.thumb_wrap))
		c.skel.add_child(grip)


## Captures run in a FULLSCREEN window (Jared). The root viewport renders at a fixed content-scale size so every
## capture keeps its intended pixel size and framing whatever the monitor resolution (letterboxed on screen).
## Preview of the requested style_figure.outline change (draw-to-fix-handoff §1): screen-px ink (1.2 px at 1080
## lines, capped 6 mm in close-ups), palette-dark colour, no ink on hair, and on skin the hull fades where the
## surface faces the camera so it never shows through eye sockets / nostrils / mouth.
func _handoff_ink(c: Node) -> void:
	var skip := ["eyes", "eyelashes", "eyebrows", "hair", "braid", "keepsake", "bow"]
	for mi: MeshInstance3D in c.meshes:
		var nm := String(mi.name).to_lower()
		if skip.any(func(k): return k in nm):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m == null or String(m.resource_name).begins_with("hair"):
				continue
			var ol := ShaderMaterial.new()
			ol.shader = preload("res://shaders/drawn/drawn_outline.gdshader")
			ol.set_shader_parameter("width_px", float(args.get("ink_px", "1.2")))
			ol.set_shader_parameter("width_world_max", 0.006)
			ol.set_shader_parameter("width_world_min", 0.0008)
			ol.set_shader_parameter("wobble", 0.2)
			ol.set_shader_parameter("ink", Color("#130f18"))
			if "body" in nm or nm.ends_with("base") or String(m.resource_name).begins_with("skin"):
				ol.set_shader_parameter("facing_fade_from", 0.25)
				ol.set_shader_parameter("facing_fade_to", 0.55)
			var dup := m.duplicate() as Material
			dup.next_pass = ol
			mi.set_surface_override_material(i, dup)

func _capture_size(s: Vector2i) -> void:
	var w := get_window()
	if w.mode != Window.MODE_FULLSCREEN and w.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
		w.size = s
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	w.content_scale_size = s
