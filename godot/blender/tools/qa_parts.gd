extends SceneTree
# Render each mesh part of a glb ALONE (plus faint body) in a pose, one cell per part, to find
# parts with broken skinning (spikes, flying verts).  -- <glb> <out.png> <clip> <time>
var out := ""; var f := 0; var idx := -1; var parts: Array = []; var ch: Node3D
var sheet: Image; const CW := 240; const CH := 320; const COLS := 8
func _init():
	var a := OS.get_cmdline_user_args(); out = a[1]
	ch = load(a[0]).instantiate(); get_root().add_child(ch)
	var ap := AnimationPlayer.new(); ch.add_child(ap); ap.root_node = ap.get_path_to(ch)
	ap.add_animation_library("", load("res://assets/characters/anims/ual_humanoid.res"))
	ap.play(a[2]); ap.seek(float(a[3]), true); ap.pause()
	parts = ch.find_children("*", "MeshInstance3D", true, false)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, -30, 0); get_root().add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.3, 0.32); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.7); env.environment = e; get_root().add_child(env)
	var cam := Camera3D.new(); get_root().add_child(cam); cam.fov = 40
	cam.look_at_from_position(Vector3(2.2, 1.2, 3.2), Vector3(0, 0.9, 0))
	get_root().size = Vector2i(CW, CH)
	sheet = Image.create(CW * COLS, CH * int(ceil(parts.size() / float(COLS))), false, Image.FORMAT_RGBA8)
	process_frame.connect(_tick)
func _tick():
	f += 1
	if f % 3 != 0: return
	if idx >= 0:
		var img := get_root().get_texture().get_image(); img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, CW, CH), Vector2i((idx % COLS) * CW, (idx / COLS) * CH))
		print("PART ", idx, " ", parts[idx].name)
	idx += 1
	if idx >= parts.size():
		sheet.save_png(out); quit(); return
	for i in parts.size(): parts[i].visible = (i == idx)
