extends SceneTree
## Character QA: poses x views contact grid for clipping / fit inspection.
## godot --path <proj> --script qa_poses.gd -- <res://char.glb> <out.png> [look_json]
## look_json (Elias only): EliasLook properties, e.g. {"armour":2,"over":2,"sword_belt":true}

const POSES := [["rest", "", 0.0], ["sprint", "Sprint", 0.3], ["attack", "Sword_Attack", 0.55],
		["crouch", "Crouch_Fwd", 0.5], ["arms_up", "Spell_Simple_Shoot", 0.25], ["roll", "Roll", 0.45],
		["sit", "Sitting_Idle", 0.5], ["kneel", "Fixing_Kneeling", 1.5]]
const VIEWS := [["front", 0.0], ["side", 90.0], ["back", 180.0], ["q34", 35.0]]
const CW := 360
const CH := 480

var ch: Node3D
var ap: AnimationPlayer
var cam: Camera3D
var sheet: Image
var out := ""
var step := -1
var wait := 0
var height := 1.75

func _init():
	var a := OS.get_cmdline_user_args()
	out = a[1]
	var root := Node3D.new(); get_root().add_child(root)
	ch = load(a[0]).instantiate(); root.add_child(ch)
	ap = AnimationPlayer.new(); ch.add_child(ap); ap.root_node = ap.get_path_to(ch)
	ap.add_animation_library("", load("res://assets/characters/anims/ual_humanoid.res"))
	if a.size() > 2 and a[0].contains("elias"):
		var look = load("res://assets/characters/elias/elias_look.gd").new()
		ch.add_child(look)
		var cfg: Dictionary = JSON.parse_string(a[2])
		for k in cfg: look.set(k, cfg[k])
	var sk: Skeleton3D = ch.find_child("GeneralSkeleton", true, false)
	var hi := sk.find_bone("Head")
	height = (sk.global_transform * sk.get_bone_global_rest(hi)).origin.y * 1.1
	print("QA height ", height)
	var key := DirectionalLight3D.new(); key.light_color = Color(1, 0.9, 0.78); key.light_energy = 1.4
	key.rotation_degrees = Vector3(-40, -35, 0); root.add_child(key)
	var fill := DirectionalLight3D.new(); fill.light_color = Color(0.7, 0.8, 1.0); fill.light_energy = 0.7
	fill.rotation_degrees = Vector3(-25, 145, 0); root.add_child(fill)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.32, 0.33, 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.6, 0.62)
	e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e; root.add_child(env)
	cam = Camera3D.new(); root.add_child(cam); cam.fov = 30
	get_root().size = Vector2i(CW * 2, CH * 2)
	sheet = Image.create(CW * VIEWS.size(), CH * POSES.size(), false, Image.FORMAT_RGBA8)
	process_frame.connect(_tick)

func _pose(i: int) -> void:
	var p: Array = POSES[i / VIEWS.size()]
	var v: Array = VIEWS[i % VIEWS.size()]
	if p[1] == "":
		ap.stop()
		var sk: Skeleton3D = ch.find_child("GeneralSkeleton", true, false)
		if sk: sk.reset_bone_poses()
	else:
		ap.play(p[1]); ap.seek(p[2], true); ap.pause()
	var ang := deg_to_rad(v[1])
	var d := height * 1.75
	var c := Vector3(0, height * 0.5, 0)
	if p[0] in ["crouch", "roll", "sit", "kneel"]:
		c.y = height * 0.35
	cam.look_at_from_position(c + Vector3(sin(ang) * d, height * 0.08, cos(ang) * d), c)

func _tick():
	if wait > 0:
		wait -= 1
		return
	if step >= 0:
		var img := get_root().get_texture().get_image()
		img.resize(CW, CH)
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, CW, CH), Vector2i((step % VIEWS.size()) * CW, (step / VIEWS.size()) * CH))
	step += 1
	if step >= POSES.size() * VIEWS.size():
		sheet.save_png(out)
		print("QA_SHEET ", out)
		quit()
		return
	_pose(step)
	wait = 3
