extends Node3D
## Fire + prop review stage (env-assets pass). Off-screen capture:
##   Godot --path godot --position 10000,10000 res://scenes/env_test/fire_preview.tscn -- out=<dir> [props=1]
## Shots: gameplay-distance (fov 38, 10.5 m) and zoomed close-ups of each fire kind, beside a 1.76 m figure.
var out := "user://fire_preview"
var cam: Camera3D
var frame := 0
var shots := []
var props := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		if a == "props=1":
			props = true
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.06, 0.11)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.27, 0.40)
	e.ambient_light_energy = 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_hdr_threshold = 1.4
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.55, 0.62, 0.85)
	sun.light_energy = 0.25
	sun.rotation_degrees = Vector3(-35, -30, 0)
	add_child(sun)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.42, 0.36, 0.31)
	_box(Vector3(30, 0.2, 8), Vector3(5, -0.1, -1), stone)
	_box(Vector3(30, 6, 0.4), Vector3(5, 3, -3.2), stone)
	# human scale reference 1.76 m
	var cap := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.height = 1.76
	cm.radius = 0.22
	cap.mesh = cm
	cap.position = Vector3(-1.2, 0.88, 0)
	add_child(cap)
	# fires: candle on a stand, lamp, torch on wall, brazier, house fire
	_box(Vector3(0.3, 1.0, 0.3), Vector3(0, 0.5, 0), stone)
	var c := FireFX.make("candle")
	c.position = Vector3(0, 1.32, 0)
	add_child(c)
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.93, 0.86, 0.66)
	var cy := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.028
	cyl.bottom_radius = 0.028
	cyl.height = 0.32
	cy.mesh = cyl
	cy.material_override = wax
	cy.position = Vector3(0, 1.16, 0)
	add_child(cy)
	var lamp := FireFX.make("lamp")
	lamp.position = Vector3(1.4, 2.2, -1.0)
	add_child(lamp)
	var torch := FireFX.make("torch")
	torch.position = Vector3(3.0, 2.1, -2.7)
	add_child(torch)
	var br := FireFX.make("brazier")
	br.position = Vector3(5.2, 0.9, 0)
	add_child(br)
	var roofm := StandardMaterial3D.new()
	roofm.albedo_color = Color(0.45, 0.24, 0.17)
	_box(Vector3(8, 4.5, 4.5), Vector3(11.0, 2.25, -1.9), stone)
	for sgn in [-1.0, 1.0]:
		var r := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(8.6, 0.2, 2.9)
		r.mesh = rb
		r.material_override = roofm
		r.position = Vector3(11.0, 5.15, -1.9 + sgn * 1.15)
		r.rotation_degrees.x = sgn * 27.0
		add_child(r)
	var house := FireFX.make("house", true, false)
	house.position = Vector3(11.0, 5.75, -1.9)
	add_child(house)
	var ash := FireFX.make("smoulder")
	ash.position = Vector3(7.6, 0.0, -0.5)
	add_child(ash)
	RenderingServer.global_shader_parameter_set("mercy_wind", Vector4(0.9, 0.2, 0.45, 3.0))
	cam = Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	shots = [
		["game", Vector3(4.0, 2.2, 10.5), Vector3(4.0, 1.25, 0)],
		["zoom_candle_lamp", Vector3(0.7, 1.6, 2.2), Vector3(0.7, 1.5, -0.5)],
		["zoom_torch", Vector3(3.0, 2.3, -0.9), Vector3(3.0, 2.3, -2.7)],
		["zoom_brazier", Vector3(5.2, 1.6, 2.6), Vector3(5.2, 1.2, 0)],
		["house", Vector3(8.0, 6.0, 16.0), Vector3(11.0, 6.5, -2.2)],
		["zoom_smoulder", Vector3(7.6, 1.3, 3.2), Vector3(7.6, 0.9, -0.5)],
	]
	for k in 8:   # 8-frame smoke sequences (every ~0.2 s) at zoom
		shots.append(["seq_torch_%d" % k, Vector3(3.0, 2.9, 0.6), Vector3(3.0, 3.0, -2.7)])
	for k in 8:
		shots.append(["seq_house_%d" % k, Vector3(9.0, 7.0, 14.0), Vector3(11.0, 8.0, -2.2)])
	_aim(0)

func _box(s: Vector3, p: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = m
	mi.position = p
	add_child(mi)

func _aim(i: int) -> void:
	cam.position = shots[i][1]
	cam.look_at(shots[i][2])

var _i := -1
var _next := 0

func _process(_d: float) -> void:
	frame += 1
	if frame < _next:
		return
	if _i >= 0:
		var img := get_viewport().get_texture().get_image()
		img.save_png(out + "/fire_%s.png" % shots[_i][0])
		print("SHOT ", shots[_i][0], " ", img.get_size(), " fps=", Engine.get_frames_per_second())
	_i += 1
	if _i >= shots.size():
		set_process(false)
		get_tree().quit()
		return
	_aim(_i)
	var seq: bool = String(shots[_i][0]).begins_with("seq_") and not String(shots[_i][0]).ends_with("_0")
	_next = frame + (12 if seq else 90)
