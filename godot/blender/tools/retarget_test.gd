extends SceneTree
## Retarget smoke test: loads a character glb + UAL anims (both imported onto SkeletonProfileHumanoid,
## skeleton %GeneralSkeleton), plays a set of clips and saves screenshots. Run windowed:
## godot --path <proj> --script retarget_test.gd -- <char.glb> <out_prefix>

var clips := ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Sword_Attack", "Roll", "Fixing_Kneeling", "Jump_Loop", "Hit_Chest", "Crouch_Idle_Loop"]
var frame := 0
var ci := -1
var ap: AnimationPlayer
var out := ""
var cam: Camera3D
var report := []

func _init():
	var args := OS.get_cmdline_user_args()
	var glb: String = args[0] if args.size() > 0 else "res://elias.glb"
	out = args[1] if args.size() > 1 else "user://rt"
	var root := Node3D.new()
	get_root().add_child(root)
	var ch: Node3D = load(glb).instantiate()
	root.add_child(ch)
	var sk: Skeleton3D = ch.find_child("GeneralSkeleton", true, false)
	report.append("skeleton=%s bones=%d" % [sk != null, sk.get_bone_count() if sk else 0])
	var src: Node = load("res://anims.glb").instantiate()
	var sap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
	var lib := AnimationLibrary.new()
	for n in sap.get_animation_list():
		lib.add_animation(n, sap.get_animation(n))
	ap = AnimationPlayer.new()
	ch.add_child(ap)
	ap.root_node = ap.get_path_to(ch)
	ap.add_animation_library("", lib)
	var avail := ap.get_animation_list()
	var keep := []
	for c: String in clips:
		var alt: String = c.replace("_Loop", "")
		if c in avail: keep.append(c)
		elif alt in avail: keep.append(alt)
	clips = keep
	report.append("clips=%s" % [clips])
	# studio light: warm key, cool rim
	var key := DirectionalLight3D.new(); key.light_color = Color(1.0, 0.85, 0.65); key.light_energy = 1.6
	key.rotation_degrees = Vector3(-35, -40, 0); key.shadow_enabled = true; root.add_child(key)
	var rim := DirectionalLight3D.new(); rim.light_color = Color(0.6, 0.75, 1.0); rim.light_energy = 1.2
	rim.rotation_degrees = Vector3(-20, 150, 0); root.add_child(rim)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.06, 0.06, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.35, 0.33, 0.32); e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; root.add_child(env)
	var floor := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(8, 8); floor.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.12, 0.11, 0.1); floor.material_override = fm; root.add_child(floor)
	cam = Camera3D.new(); root.add_child(cam)
	cam.position = Vector3(2.2, 1.2, 3.2); cam.fov = 40
	cam.look_at_from_position(cam.position, Vector3(0, 0.9, 0))
	get_root().size = Vector2i(900, 1100)
	process_frame.connect(_tick)

func _tick():
	frame += 1
	if frame % 20 == 1:
		if ci >= 0:
			var img := get_root().get_texture().get_image()
			var p := "%s_%s.png" % [out, clips[ci]]
			img.save_png(p)
			report.append("shot " + p)
		ci += 1
		if ci >= clips.size():
			print("RT_REPORT ", "\n".join(report))
			quit()
			return
		ap.play(clips[ci])
		var a := ap.get_animation(clips[ci])
		ap.seek(a.length * 0.4, true)
		ap.pause()
