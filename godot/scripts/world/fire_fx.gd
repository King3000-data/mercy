class_name FireFX
extends RefCounted
## Shared, reusable fire for MERCY (env-assets pass, 11 Dec 2026). One call builds a complete fire:
##   layered painted flame billboards (shaders/env/fire_flame.gdshader: core / body / licking tips,
##   additive, soft where they touch geometry), rising embers, a smoke column that fades when the
##   camera is near, optional heat shimmer, and a flickering warm OmniLight (shadows only on request).
## Kinds: "candle", "lamp", "torch", "brazier", "house". Materials and noise are shared (static
## caches) so 100 candles cost one material. Particle counts are capped per kind for Iris Xe.
##   var f := FireFX.make("torch"); f.position = ...; parent.add_child(f)

const FLAME := preload("res://shaders/env/fire_flame.gdshader")
const SHIMMER := preload("res://shaders/env/heat_shimmer.gdshader")

# kind: [flame w, flame h, layers, embers, smoke, light energy, light range, shimmer, turbulence]
const KINDS := {
	"candle": [0.035, 0.085, 1, 0, 0, 0.9, 4.5, false, 0.35],
	"lamp": [0.05, 0.11, 1, 0, 0, 1.1, 4.0, false, 0.3],
	"torch": [0.30, 0.62, 3, 10, 5, 1.8, 7.0, false, 1.0],
	"brazier": [0.55, 0.70, 4, 16, 6, 2.2, 8.0, true, 1.0],
	"house": [2.6, 3.6, 5, 28, 10, 5.0, 16.0, true, 1.3],
	"smoulder": [0.0, 0.25, 0, 5, 6, 0.6, 3.5, false, 0.5],   # ash heap: no flame, glow + wisps
}

static var _noise: NoiseTexture2D
static var _mats := {}
static var _ember_draw: QuadMesh
static var _smoke_draw: QuadMesh
static var _ember_pm: ParticleProcessMaterial
static var _smoke_pm := {}


static func noise() -> NoiseTexture2D:
	if _noise == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.012
		fn.fractal_octaves = 3
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		_noise.generate_mipmaps = true
		_noise.noise = fn
	return _noise


static func flame_material(kind: String, layer: int) -> ShaderMaterial:
	var key := "%s_%d" % [kind, layer]
	if _mats.has(key):
		return _mats[key]
	var k: Array = KINDS[kind]
	var m := ShaderMaterial.new()
	m.shader = FLAME
	m.set_shader_parameter("noise_tex", noise())
	m.set_shader_parameter("turbulence", k[8])
	m.set_shader_parameter("phase", float(layer) * 2.37)
	m.set_shader_parameter("speed", 1.0 + 0.18 * layer if kind != "candle" else 0.7)
	m.set_shader_parameter("soft_m", clampf(k[0] * 0.3, 0.01, 0.4))
	# back layers are redder and dimmer: depth inside the fire, not one flat sprite
	if layer > 0:
		m.set_shader_parameter("energy", 0.75)
		m.set_shader_parameter("col_core", Color(1.0, 0.78, 0.42))
		m.set_shader_parameter("col_body", Color(0.95, 0.40, 0.10))
		m.set_shader_parameter("col_tip", Color(0.55, 0.10, 0.04))
	if kind == "candle" or kind == "lamp":
		m.set_shader_parameter("energy", 1.6)
		m.set_shader_parameter("base_width", 0.7)
		m.set_shader_parameter("lean", 0.06)
		m.set_shader_parameter("col_tip", Color(0.95, 0.45, 0.12))
	_mats[key] = m
	return m


static func make(kind: String, light := true, shadows := false) -> Node3D:
	var k: Array = KINDS.get(kind, KINDS["torch"])
	var root := Node3D.new()
	root.name = "Fire_" + kind
	var w: float = k[0]
	var h: float = k[1]
	var layers: int = k[2]
	# A burning roof is not one flame: clumps of tongues along the ridge and eaves, at different
	# depths and heights, so it reads as a volume of fire from any gameplay angle.
	var clumps: Array = [[Vector3.ZERO, 1.0]]
	if kind == "house":
		clumps = [[Vector3(0, 0, 0), 1.0], [Vector3(-2.2, -0.3, 0.6), 0.62], [Vector3(2.0, -0.2, -0.5), 0.72],
			[Vector3(-1.0, -0.5, -1.3), 0.5], [Vector3(1.1, -0.6, 1.4), 0.45], [Vector3(3.3, -0.7, 0.9), 0.38],
			[Vector3(-3.4, -0.8, -0.6), 0.34]]
		w = 2.1
	var idx := 0
	for c in clumps.size():
		var cpos: Vector3 = clumps[c][0]
		var cs: float = clumps[c][1]
		# TOWN-V06 perf (Low/Medium: fire costs 3-6 ms at u66): one back layer fewer per clump
		var lowfx := Settings.fx_density() < 0.7
		var nl := maxi(1, layers - (1 if lowfx and layers > 2 else 0)) if c == 0 else maxi(2, layers - (3 if lowfx else 2))
		for i in nl:
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1, 1)
			q.center_offset = Vector3(0, 0.5, 0)   # quad root sits at the node origin
			mi.mesh = q
			var s := 1.0 if i == 0 else randf_range(0.55, 0.85)
			mi.scale = Vector3(w * cs * (1.0 if i == 0 else randf_range(0.6, 0.9)), h * cs * s, w * cs)
			mi.position = cpos
			if i > 0:
				mi.position += Vector3(randf_range(-0.16, 0.16) * w * cs, randf_range(-0.04, 0.0) * h * cs, randf_range(-0.2, 0.2) * w * cs - 0.02 * i)
			mi.material_override = flame_material(kind, mini(i + (1 if c > 2 else 0), 3))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, 1.3, 1.2))
			mi.name = "Flame%d" % idx
			mi.sorting_offset = 0.05 * (nl - i)
			root.add_child(mi)
			idx += 1
	if kind == "house":
		w = k[0]
	if kind in ["house", "brazier", "smoulder"]:
		root.add_child(_glow(kind, w, h))
	if k[3] > 0:
		root.add_child(_embers(int(k[3]), w, h))
	if k[4] > 0:
		root.add_child(_smoke(int(k[4]), w, h, kind))
	if k[7]:
		var sh := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.center_offset = Vector3(0, 0.5, 0)
		sh.mesh = sq
		sh.scale = Vector3(w * 1.6, h * 2.2, w)
		sh.position.y = h * 0.35
		var sm := ShaderMaterial.new()
		sm.shader = SHIMMER
		sm.set_shader_parameter("noise_tex", noise())
		sh.material_override = sm
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sh.visibility_range_end = 30.0
		sh.name = "Shimmer"
		root.add_child(sh)
	if light:
		var l := FireLight.new()
		l.base_energy = k[5]
		l.omni_range = k[6]
		l.light_color = Color(1.0, 0.62, 0.30) if kind != "candle" else Color(1.0, 0.72, 0.42)
		if kind == "smoulder":
			l.light_color = Color(1.0, 0.32, 0.12)
		l.position = Vector3(0, h * 0.45, 0)
		l.shadow_enabled = shadows
		l.distance_fade_enabled = true
		l.distance_fade_begin = 45.0
		l.distance_fade_length = 10.0
		l.add_to_group("flicker")
		root.add_child(l)
	FireAmbience.attach(root, kind)   # positional crackle/roar loop, voice-capped (music pass v0.6)
	return root


static var _glow_mats := {}

## Hot bed under the flames: a wide additive radial glow (burning rafters / coals / ash heap), so a
## fire has a luminous body and is never just tongues floating over a dark roof.
static func _glow(kind: String, w: float, h: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "GlowBed"
	var q := QuadMesh.new()
	mi.mesh = q
	var sz := {"house": Vector2(9.0, 3.2), "brazier": Vector2(1.3, 0.8), "smoulder": Vector2(1.8, 0.7)}[kind] as Vector2
	mi.scale = Vector3(sz.x, sz.y, 1.0)
	mi.position.y = sz.y * 0.18
	if not _glow_mats.has(kind):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.5 if kind == "house" else 0.15
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.55, 0.18, 0.75 if kind == "house" else 0.6))
		g.add_point(0.45, Color(0.85, 0.22, 0.06, 0.28))
		g.set_color(g.get_point_count() - 1, Color(0.4, 0.05, 0.0, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.62)
		gt.fill_to = Vector2(0.98, 0.62)
		gt.width = 128
		gt.height = 64
		m.albedo_texture = gt
		m.albedo_color = Color(1.4, 1.4, 1.4) if kind == "house" else Color(1, 1, 1)
		_glow_mats[kind] = m
	mi.material_override = _glow_mats[kind]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_offset = -0.1
	return mi


static func _embers(n: int, w: float, h: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Embers"
	p.amount = n
	p.lifetime = 1.6
	p.randomness = 0.5
	p.visibility_aabb = AABB(Vector3(-1.5, -0.2, -1.5) * maxf(w * 2.0, 1.0), Vector3(3, 6, 3) * maxf(w * 2.0, 1.0))
	if _ember_pm == null:
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 22.0
		pm.initial_velocity_min = 0.5
		pm.initial_velocity_max = 1.4
		pm.gravity = Vector3(0, 0.35, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 1.2
		pm.turbulence_noise_scale = 1.4
		pm.turbulence_influence_min = 0.05
		pm.turbulence_influence_max = 0.18
		pm.scale_min = 0.5
		pm.scale_max = 1.2
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.85, 0.45, 1.0))
		g.add_point(0.5, Color(1.0, 0.42, 0.10, 0.9))
		g.set_color(g.get_point_count() - 1, Color(0.6, 0.08, 0.02, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.12
		_ember_pm = pm
	var pm2: ParticleProcessMaterial = _ember_pm.duplicate()
	pm2.emission_sphere_radius = w * 0.35
	pm2.initial_velocity_max = 1.0 + h
	p.process_material = pm2
	if _ember_draw == null:
		_ember_draw = QuadMesh.new()
		_ember_draw.size = Vector2(0.022, 0.022)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_color = Color(2.2, 2.0, 1.6)
		var rg := Gradient.new()
		rg.set_color(0, Color(1, 1, 1, 1))
		rg.set_color(1, Color(1, 1, 1, 0))
		var rt := GradientTexture2D.new()
		rt.gradient = rg
		rt.fill = GradientTexture2D.FILL_RADIAL
		rt.fill_from = Vector2(0.5, 0.5)
		rt.fill_to = Vector2(1.0, 0.5)
		rt.width = 16
		rt.height = 16
		m.albedo_texture = rt
		_ember_draw.material = m
	p.draw_pass_1 = _ember_draw
	p.position.y = h * 0.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# smoke variant: [amount, lifetime, size0, size1, rise m/s, spread deg, opacity, lit glow, mid colour, curl, wind drift]
const SMOKE := {
	"torch": [7, 2.6, 0.22, 0.9, 0.55, 8.0, 0.55, 1.0, Color(0.30, 0.26, 0.25), 1.0, 0.8],
	"brazier": [10, 3.4, 0.4, 1.6, 0.6, 12.0, 0.6, 1.0, Color(0.28, 0.25, 0.24), 1.0, 1.4],
	"house": [18, 7.0, 1.8, 7.0, 1.3, 9.0, 0.75, 1.3, Color(0.17, 0.15, 0.15), 1.2, 5.0],
	"smoulder": [7, 5.0, 0.5, 2.2, 0.32, 18.0, 0.45, 0.25, Color(0.36, 0.34, 0.35), 0.8, 2.2],
}
const SMOKE_SHADER := preload("res://shaders/env/smoke_puff.gdshader")


static func _smoke(_n: int, w: float, h: float, kind: String) -> GPUParticles3D:
	var v: Array = SMOKE.get(kind, SMOKE["torch"])
	var p := GPUParticles3D.new()
	p.name = "Smoke"
	# TOWN-V06 perf (smoke ~2.3 ms at u66 Medium): fewer, slightly larger puffs on lower presets
	p.amount = maxi(4, int(round(v[0] * Settings.fx_density())))
	p.lifetime = v[1]
	p.preprocess = v[1]               # start mid-plume, no visible "spawn" pop
	var reach: float = v[1] * v[4] + v[3]
	p.visibility_aabb = AABB(Vector3(-reach, -0.5, -reach), Vector3(reach * 2.0, reach * 1.4 + 1.0, reach * 2.0))
	if not _smoke_pm.has(kind):
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = v[5]
		pm.initial_velocity_min = v[4] * 0.7
		pm.initial_velocity_max = v[4] * 1.2
		pm.gravity = Vector3(0, 0.05, 0)
		pm.damping_min = 0.05
		pm.damping_max = 0.15
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -14.0
		pm.angular_velocity_max = 14.0
		pm.turbulence_enabled = true      # gentle curling of the column itself
		pm.turbulence_noise_strength = 0.6
		pm.turbulence_noise_scale = 2.5
		pm.turbulence_noise_speed_random = 0.3
		pm.turbulence_influence_min = 0.02
		pm.turbulence_influence_max = 0.07
		var sc := Curve.new()
		sc.max_value = maxf(v[3] / v[2], 1.0)   # set BEFORE add_point or values clamp to 1
		sc.add_point(Vector2(0, 1.0))
		sc.add_point(Vector2(1, v[3] / v[2]))
		var sct := CurveTexture.new()
		sct.curve = sc
		pm.scale_curve = sct
		pm.scale_min = v[2] * 0.85
		pm.scale_max = v[2] * 1.15
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.0))
		g.add_point(0.15, Color(1, 1, 1, 1.0))
		g.add_point(0.6, Color(1, 1, 1, 0.65))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = maxf(w * 0.3, 0.04)
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		var m := ShaderMaterial.new()
		m.shader = SMOKE_SHADER
		m.set_shader_parameter("noise_tex", noise())
		m.set_shader_parameter("opacity", v[6])
		m.set_shader_parameter("lit_energy", 1.6 * v[7])
		m.set_shader_parameter("col_mid", v[8])
		m.set_shader_parameter("curl", v[9])
		m.set_shader_parameter("wind_drift", v[10])
		m.set_shader_parameter("soft_m", clampf(v[2] * 1.5, 0.15, 1.5))
		if kind == "house":
			m.set_shader_parameter("near_fade0", 3.0)
			m.set_shader_parameter("near_fade1", 9.0)
			m.set_shader_parameter("lit_until", 0.3)
			m.set_shader_parameter("col_cool", Color(0.24, 0.24, 0.29))
		else:
			m.set_shader_parameter("near_fade0", 0.6)
			m.set_shader_parameter("near_fade1", 2.4)
		if kind == "smoulder":
			m.set_shader_parameter("col_lit", Color(0.9, 0.35, 0.15))
		q.material = m
		_smoke_pm[kind] = [pm, q]
	p.process_material = _smoke_pm[kind][0]
	p.draw_pass_1 = _smoke_pm[kind][1]
	p.position.y = h * 0.75
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
