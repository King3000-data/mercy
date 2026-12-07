extends Node3D
## Round 3 ambient life: the world never stands still (BC method).
## - Drives the global wind (mercy_wind: direction, strength, gust-front speed) from the weather
##   state, so every foliage clump, grass blade, cloth and trunk moves in travelling gusts.
## - Drifting particles near the lane: dust motes in the low sun, almond petals and old oak leaves
##   carried along the wind, embers near the burnt quarter.
## - Perched birds (rooks on walls/roofs) that take off when Elias comes near and fly away.
## - Well water surface ripples and glints; a valley stream (Staggia) flowing in the backdrop.
## - Torch/candle flicker for every OmniLight3D tagged "flicker".
const WATER = preload("res://shaders/style/painted_water.gdshader")
const BIRDS = preload("res://shaders/style/birds.gdshader")

var level: Node3D
var rail: RefCounted
var wind_strength := 0.55
var wind_dir := Vector2(0.8, 0.6)
var t := 0.0
var perched: Array = []     # {node, home, state, vel, timer}
var flickers: Array = []    # [light, base_energy, seed]
var rng := RandomNumberGenerator.new()

func setup(lvl: Node3D, lane_rail: RefCounted, layout: Dictionary) -> void:
	level = lvl
	rail = lane_rail
	rng.seed = 1300
	name = "AmbientLife"
	_motes()
	_perched_birds()
	_well(layout)
	_stream()
	for l in get_tree().get_nodes_in_group("flicker"):
		if l is Light3D:
			flickers.append([l, (l as Light3D).light_energy, rng.randf() * 100.0])

func _process(delta: float) -> void:
	t += delta
	# weather: wet / storm raise the wind; gusts slowly veer
	var wet := 0.0
	if level != null and "weather_wet" in level:
		wet = float(level.weather_wet)
	var target := 0.55 + 0.45 * wet
	wind_strength = lerpf(wind_strength, target, clampf(delta * 0.5, 0.0, 1.0))
	var veer := 0.25 * sin(t * 0.05)
	var d := wind_dir.rotated(veer)
	RenderingServer.global_shader_parameter_set("mercy_wind", Vector4(d.x, d.y, wind_strength, 7.0 + 5.0 * wind_strength))
	RenderingServer.global_shader_parameter_set("mercy_wet", wet)
	for f in flickers:
		var l: Light3D = f[0]
		if is_instance_valid(l):
			var s: float = f[2]
			l.light_energy = float(f[1]) * (0.82 + 0.12 * sin(t * 11.0 + s) + 0.08 * sin(t * 23.7 + s * 2.0) + 0.06 * (rng.randf() - 0.5))
	_update_birds(delta)

# ------------------------------------------------------------------ drifting particles
func _motes() -> void:
	# one emitter that follows the camera along the lane: motes, petals, leaves (wind-driven)
	var p := GPUParticles3D.new()
	p.name = "WindMotes"
	p.amount = 90
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.visibility_aabb = AABB(Vector3(-30, -6, -30), Vector3(60, 16, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 2.0, 2.5)   # stays around the lane depth (never at the lens)
	pm.direction = Vector3(wind_dir.x, 0.15, wind_dir.y)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, -0.12, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_noise_speed = Vector3(0.3, 0.1, 0.3)
	pm.angular_velocity_min = -180.0
	pm.angular_velocity_max = 180.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.15, Color(1, 1, 1, 1))
	g.add_point(0.85, Color(1, 1, 1, 1))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.026)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.86, 0.80)   # almond petals / sunlit motes
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	# petal / leaf silhouette: soft oval cut by alpha scissor (no square quads)
	var gt2 := GradientTexture2D.new()
	gt2.fill = GradientTexture2D.FILL_RADIAL
	gt2.fill_from = Vector2(0.5, 0.5)
	gt2.fill_to = Vector2(0.5, 0.0)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	gt2.gradient = g2
	gt2.width = 32
	gt2.height = 32
	m.albedo_texture = gt2
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	# a second, fewer, larger dark leaves (old holm-oak leaves tumbling)
	var l := p.duplicate() as GPUParticles3D
	l.name = "WindLeaves"
	l.amount = 26
	var lq := QuadMesh.new()
	lq.size = Vector2(0.06, 0.03)
	var lm := m.duplicate() as StandardMaterial3D
	lm.albedo_color = Color(0.30, 0.30, 0.16)
	lq.material = lm
	l.draw_pass_1 = lq
	add_child(l)

func _follow_cam() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := cam.global_position
	var fw := -cam.global_transform.basis.z
	for n in ["WindMotes", "WindLeaves"]:
		var e := get_node_or_null(n) as Node3D
		if e:
			fw.y = 0.0
			e.global_position = c + fw.normalized() * 9.0 + Vector3(0, 0.3, 0)
			e.global_rotation = Vector3(0, cam.global_rotation.y, 0)

# ------------------------------------------------------------------ perched birds
func _bird_mesh() -> ArrayMesh:
	var bird := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0.15, 0), Vector3(0, 0, 0), Vector3(0, -0.12, 0), Vector3(1, 0.15, 0), Vector3(0, 0, 0), Vector3(0, -0.12, 0),
		Vector3(-0.18, -0.12, 0), Vector3(0.18, -0.12, 0), Vector3(0, 0.25, 0)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(1, 0), Vector2(0, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)])
	bird.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return bird

func _perched_birds() -> void:
	if rail == null:
		return
	var mesh := _bird_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = BIRDS
	mat.set_shader_parameter("ink", Color(0.06, 0.05, 0.06))
	# rooks perched along the far side of the lane on wall tops / eaves (u, lateral, height)
	var spots := [[14.0, -3.4, 3.2], [15.0, -3.6, 3.25], [42.0, -3.8, 4.6], [70.0, -3.2, 3.6], [71.2, -3.0, 3.65],
		[104.0, -4.0, 3.0], [131.0, -3.5, 4.2], [160.0, -3.4, 3.4], [161.0, -3.6, 3.5], [200.0, -3.0, 3.8]]
	for s in spots:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * 0.16
		mi.name = "PerchedRook"
		var home: Vector3 = rail.pos(float(s[0]), float(s[1])) + Vector3.UP * float(s[2])
		add_child(mi)
		mi.global_position = home
		mi.set_instance_shader_parameter("perch", 1.0)
		perched.append({"n": mi, "u": float(s[0]), "state": 0, "vel": Vector3.ZERO, "timer": 0.0, "home": home})

func _update_birds(delta: float) -> void:
	_follow_cam()
	if perched.is_empty() or level == null or not ("player" in level) or level.player == null:
		return
	var pp: Vector3 = (level.player as Node3D).global_position
	for b in perched:
		var n: MeshInstance3D = b.n
		match int(b.state):
			0:
				# perched: small hops/head bobs; take off when Elias comes within 6 m
				n.global_position = b.home + Vector3(0, absf(sin(t * 2.0 + float(b.u))) * 0.02, 0)
				if pp.distance_to(b.home) < 6.0:
					b.state = 1
					var away: Vector3 = (b.home - pp)
					away.y = 0.0
					b.vel = away.normalized() * 3.0 + Vector3.UP * 4.0 + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1))
					n.set_instance_shader_parameter("perch", 0.0)
			1:
				# flapping climb away, accelerating, then gone; come back after a while
				b.vel += Vector3(b.vel.x, 0.0, b.vel.z).normalized() * delta * 4.0 + Vector3.UP * delta * 1.5
				n.global_position += b.vel * delta
				b.timer += delta
				if b.timer > 6.0:
					b.state = 2
					n.visible = false
			2:
				b.timer += delta
				if b.timer > 40.0 and pp.distance_to(b.home) > 25.0:
					b.state = 0
					b.timer = 0.0
					n.visible = true
					n.set_instance_shader_parameter("perch", 1.0)

# ------------------------------------------------------------------ water
func _well(layout: Dictionary) -> void:
	var pos := Vector3(-18.4, 0.67, 5.2)
	for pc in layout.get("pieces", []):
		if str(pc.get("piece", "")) == "monteriggioni_well":
			var a: Array = pc.pos
			pos = Vector3(float(a[0]), float(a[1]), float(a[2]))
	var mi := MeshInstance3D.new()
	mi.name = "WellWater"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.55
	disc.bottom_radius = 0.55
	disc.height = 0.01
	disc.radial_segments = 24
	mi.mesh = disc
	var m := ShaderMaterial.new()
	m.shader = WATER
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.55, 0)   # water stands just under the well-head lip

func _stream() -> void:
	# the Staggia stream winding through the valley floor SW of the hill (backdrop, unshaded)
	if rail == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre: Vector3 = rail.pos(111.0)
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var along := 0.0
	for i in 41:
		var b := deg_to_rad(150.0 + i * 3.2)
		var r := 900.0 + sin(i * 0.7) * 90.0 + i * 6.0
		var c := centre + Vector3(sin(b), 0, -cos(b)) * r
		c.y = -62.0
		var side := Vector3(cos(b), 0, sin(b)) * 0.0 + Vector3(sin(b), 0, -cos(b))
		var w := 7.0
		var lft := c - side * w
		var rgt := c + side * w
		if i > 0:
			var q := [[prev_l, along - 50.0, 0.0], [lft, along, 0.0], [rgt, along, 1.0], [prev_l, along - 50.0, 0.0], [rgt, along, 1.0], [prev_r, along - 50.0, 1.0]]
			for e in q:
				st.set_uv(Vector2(float(e[1]) / 40.0, e[2]))
				st.add_vertex(e[0])
		prev_l = lft
		prev_r = rgt
		along += 50.0
	var mi := MeshInstance3D.new()
	mi.name = "ValleyStream"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = WATER
	m.set_shader_parameter("mode", 1)
	m.set_shader_parameter("flow", 0.25)
	m.set_shader_parameter("unshaded_amt", 1.0)
	m.set_shader_parameter("deep", Color(0.40, 0.33, 0.40))
	m.set_shader_parameter("surface", Color(0.70, 0.56, 0.58))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2000.0
	add_child(mi)
