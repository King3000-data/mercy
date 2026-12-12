class_name ChurchFlame
extends Node3D
## A real-looking small fire: shader flame card(s) + soft halo + flickering light (+ embers and smoke
## for torches). Kinds: "candle", "lamp" (sanctuary lamp, oil wick in red glass), "torch" (pitch torch).
## Uses the env kit's shared fire VFX when it exists (EnvAssets key "fx_fire_<kind>", then "fx_fire"),
## keeping this node's light, so callers never change.
##
## extinguish(t): the flame gutters, shrinks to the wick, goes out and leaves a thin smoke curl.
## gust(strength, t): a draught leans every flame (door bursting, the curse wind).

const FLAME_SH := preload("res://shaders/fx/church_flame.gdshader")
const HALO_SH := preload("res://shaders/fx/flame_halo.gdshader")

var kind := "candle"
var height := 0.07
var lit := true
var light: OmniLight3D
var base_energy := 0.9
var cards: Array[MeshInstance3D] = []
var halo: MeshInstance3D
var embers: GPUParticles3D
var smoke: GPUParticles3D
var kit: Node3D
var _mats: Array[ShaderMaterial] = []
var _halo_mat: ShaderMaterial
var _t := 0.0
var _seed := 0.0
var _gutter := 0.0
var _lean := 0.0
var _lean_target := 0.0
var _gust := 0.0


static func make(parent: Node, pos: Vector3, k := "candle", light_energy := 0.9, light_range := 4.5, shadows := false) -> ChurchFlame:
	var f := ChurchFlame.new()
	f.kind = k
	f.base_energy = light_energy
	f.position = pos
	parent.add_child(f)
	f._build(light_range, shadows)
	return f


func _build(light_range: float, shadows: bool) -> void:
	_seed = randf() * 100.0
	height = {"candle": 0.075, "lamp": 0.055, "torch": 0.42}.get(kind, 0.075)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.70, 0.40) if kind != "torch" else Color(1.0, 0.58, 0.28)
	light.light_energy = base_energy
	light.omni_range = light_range
	light.omni_attenuation = 1.4
	light.shadow_enabled = shadows
	light.position = Vector3(0, height * 0.7, 0)
	add_child(light)
	var kp := EnvAssets.path_for("fx_fire_" + kind)
	if kp == "":
		kp = EnvAssets.path_for("fx_fire")
	if kp != "":
		kit = (load(kp) as PackedScene).instantiate()
		var s := height / 0.42 if kind != "torch" else 1.0
		kit.scale = Vector3.ONE * s
		add_child(kit)
		set_meta("env_source", "kit")
		return
	set_meta("env_source", "builtin")
	var n_cards := 1 if kind != "torch" else 3
	for i in n_cards:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		var w := height * (0.42 if kind != "torch" else 0.62) * (1.0 - 0.18 * i)
		var h := height * (1.0 - 0.22 * i)
		q.size = Vector2(w, h)
		q.center_offset = Vector3(0, h * 0.5 - height * 0.04, 0)
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = FLAME_SH
		m.set_shader_parameter("seed", _seed + i * 3.7)
		m.set_shader_parameter("torch", 1.0 if kind == "torch" else 0.0)
		m.set_shader_parameter("energy", 2.6 if kind != "torch" else 2.0 - 0.3 * i)
		m.set_shader_parameter("speed", 1.0 if kind != "torch" else 1.25 + 0.2 * i)
		if kind == "lamp":
			m.set_shader_parameter("body_col", Color(1.0, 0.55, 0.22))
		mi.material_override = m
		mi.position = Vector3((i - 1) * w * 0.18 if i > 0 else 0.0, 0, 0.002 * i)
		add_child(mi)
		cards.append(mi)
		_mats.append(m)
	halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	var hs := height * (5.5 if kind != "torch" else 3.2)
	hq.size = Vector2(hs, hs)
	halo.mesh = hq
	halo.position = Vector3(0, height * 0.45, 0.01)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo_mat = ShaderMaterial.new()
	_halo_mat.shader = HALO_SH
	_halo_mat.set_shader_parameter("strength", 0.32 if kind != "torch" else 0.42)
	if kind == "lamp":
		_halo_mat.set_shader_parameter("color", Color(1.0, 0.34, 0.2))
	halo.material_override = _halo_mat
	add_child(halo)
	smoke = _particles(false)
	if kind == "torch":
		embers = _particles(true)
		smoke.emitting = true


## Embers (torch) or a smoke curl (torch trail / extinguished wick).
func _particles(is_ember: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0 if is_ember else 6.0
	pm.gravity = Vector3(0, 0.0, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6 if is_ember else 0.35
	pm.turbulence_noise_scale = 1.6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	mat.albedo_texture = tex
	var q := QuadMesh.new()
	var ramp := Gradient.new()
	if is_ember:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		p.amount = 14
		p.lifetime = 1.3
		pm.initial_velocity_min = 0.5
		pm.initial_velocity_max = 1.3
		pm.scale_min = 0.5
		pm.scale_max = 1.0
		q.size = Vector2(0.025, 0.025)
		ramp.set_color(0, Color(3.0, 1.6, 0.5, 1.0))
		ramp.set_color(1, Color(1.2, 0.2, 0.05, 0.0))
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = height * 0.25
		p.position = Vector3(0, height * 0.4, 0)
	else:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		p.amount = 18 if kind == "torch" else 10
		p.lifetime = 2.4 if kind == "torch" else 2.8
		pm.initial_velocity_min = 0.25 if kind == "torch" else 0.12
		pm.initial_velocity_max = 0.45 if kind == "torch" else 0.22
		var sc := CurveTexture.new()
		var c := Curve.new()
		c.add_point(Vector2(0, 0.35))
		c.add_point(Vector2(1, 1.0))
		sc.curve = c
		pm.scale_curve = sc
		q.size = Vector2(0.06, 0.06) if kind != "torch" else Vector2(0.32, 0.32)
		ramp.set_color(0, Color(0.32, 0.30, 0.30, 0.0))
		ramp.add_point(0.15, Color(0.30, 0.28, 0.28, 0.32 if kind == "torch" else 0.45))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.25, 0.24, 0.24, 0.0))
		p.position = Vector3(0, height * (0.9 if kind == "torch" else 0.2), 0)
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	q.material = mat
	p.draw_pass_1 = q
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 4, 2))
	add_child(p)
	return p


func _process(delta: float) -> void:
	_t += delta
	_gust = move_toward(_gust, 0.0, delta * 0.8)
	_lean = lerpf(_lean, _lean_target + _gust + 0.08 * sin(_t * 0.7 + _seed), 1.0 - exp(-delta * 6.0))
	var fl := 0.86 + 0.09 * sin(_t * (7.3 + fmod(_seed, 3.0))) + 0.05 * sin(_t * 17.1 + _seed) + 0.04 * sin(_t * 31.0)
	if kind == "torch":
		fl = 0.8 + 0.12 * sin(_t * 9.0 + _seed) + 0.08 * sin(_t * 23.0) + 0.06 * sin(_t * 4.1)
	if light:
		light.light_energy = base_energy * fl * (1.0 - _gutter)
		light.position = Vector3(0.015 * sin(_t * 5.0 + _seed) + _lean * height * 0.3, height * 0.7, 0)
	for m in _mats:
		m.set_shader_parameter("lean", _lean)
		m.set_shader_parameter("gutter", _gutter)
	if _halo_mat:
		_halo_mat.set_shader_parameter("flicker", fl * (1.0 - _gutter))


func set_lean(v: float) -> void:
	_lean_target = v


func gust(strength := 1.0, _t_hold := 0.6) -> void:
	_gust = clampf(strength, -2.0, 2.0)


func extinguish(t := 0.9) -> void:
	if not lit:
		return
	lit = false
	_gust = 1.4 * (1.0 if randf() > 0.5 else -1.0)
	var tw := create_tween()
	tw.tween_property(self, "_gutter", 0.55, t * 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_gutter", 0.35, t * 0.15)   # one last flare
	tw.tween_property(self, "_gutter", 1.0, t * 0.4).set_ease(Tween.EASE_IN)
	await tw.finished
	for c in cards:
		c.visible = false
	if halo:
		halo.visible = false
	if kit:
		kit.visible = false
	if embers:
		embers.emitting = false
	if smoke:
		smoke.amount = 10
		smoke.emitting = true
		await get_tree().create_timer(1.6, false).timeout
		if is_instance_valid(smoke):
			smoke.emitting = false
	if light:
		light.visible = false


func relight() -> void:
	lit = true
	_gutter = 0.0
	for c in cards:
		c.visible = true
	if halo:
		halo.visible = true
	if kit:
		kit.visible = true
	if light:
		light.visible = true
	if embers:
		embers.emitting = true
