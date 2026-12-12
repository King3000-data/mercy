extends Node3D
## Prop review: every finished env prop in a row beside a 1.76 m figure, gameplay-ish and close shots.
##   Godot --path godot --position 10000,10000 res://scenes/env_test/prop_preview.tscn -- out=<dir>
const PROPS := ["church_altar", "church_stoup", "church_madonna", "church_bench", "church_chair", "church_lamp"]
var props: Array = PROPS
var with_dossal := true
var out := "user://prop_preview"
var cam: Camera3D
var frame := 0
var shots := []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		if a.begins_with("props="):
			props = Array(a.substr(6).split(","))
			with_dossal = false
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.global_shader_parameter_set("mercy_shadow_tint", Color(0.42, 0.36, 0.55))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.12, 0.11, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.46, 0.55)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.7)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-40, -35, 0)
	add_child(sun)
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_texture = load("res://assets/env/ground/ground_flagstone.png")
	floor_m.uv1_scale = Vector3(15, 3, 1)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 8)
	fl.mesh = pm
	fl.material_override = floor_m
	fl.position = Vector3(14, 0, 0)
	add_child(fl)
	var cap := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.height = 1.76
	cm.radius = 0.22
	cap.mesh = cm
	cap.position = Vector3(-1.0, 0.88, 0)
	add_child(cap)
	var x := 0.6
	for p in props:
		var n: Node3D
		if p == "church_lamp":
			# hangs on its chain from a beam at 2.6 m (never floating)
			n = EnvProps.hang(p, self, Vector3(x, 1.4, 0), 2.6)
			var beam := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.5, 0.14, 0.14)
			beam.mesh = bm
			beam.position = Vector3(x, 2.67, 0)
			add_child(beam)
		else:
			n = EnvProps.spawn(p, self, Vector3(x, 0, 0), 0.0)
		if n == null:
			print("MISSING ", p)
			continue
		var ab := _aabb(n)
		print("PROP ", p, " size=", ab.size, " min_y=", ab.position.y)
		var look_y := ab.size.y * 0.5 if p != "church_lamp" else 1.9
		var dist := maxf(2.6, maxf(ab.size.y, ab.size.x) * 1.5)
		shots.append(["zoom_" + p, Vector3(x + dist * 0.25, look_y + 0.5, dist), Vector3(x, look_y, 0)])
		x += maxf(ab.size.x, 0.6) + 0.7
	# Sienese dossal (Vigoroso da Siena, 1291) standing on the altar's back edge, as in the church
	var alt := find_child("church_altar*", true, false) as Node3D
	var ax := alt.position.x if alt else 0.6
	if with_dossal:
		var d := Dossal.make(self, Vector3(ax, 1.12, -0.40), 0.0, 1.8)
		var dab := _aabb(d)
		print("PROP dossal size=", dab.size, " min_y=", dab.position.y)
		shots.append(["dossal_front", Vector3(ax, 1.75, 3.2), Vector3(ax, 1.65, -0.4)])
		shots.append(["dossal_oblique", Vector3(ax + 1.9, 2.3, 1.4), Vector3(ax - 0.2, 1.6, -0.4)])
	var mid := x * 0.5
	cam = Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	shots.push_front(["row", Vector3(mid, 2.4, mid * 1.15 + 4.0), Vector3(mid, 1.0, 0)])

func _aabb(n: Node) -> AABB:
	var r := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		r = b if first else r.merge(b)
		first = false
	return r

var _i := -1
var _next := 0

func _process(_d: float) -> void:
	frame += 1
	if frame < _next:
		return
	if _i >= 0:
		get_viewport().get_texture().get_image().save_png(out + "/prop_%s.png" % shots[_i][0])
	_i += 1
	if _i >= shots.size():
		set_process(false)
		get_tree().quit()
		return
	cam.position = shots[_i][1]
	cam.look_at(shots[_i][2])
	_next = frame + 20
