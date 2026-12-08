class_name Fx
extends RefCounted
## Small effects + sound helpers used by gameplay. Sound goes through SOUND's SfxManager events;
## while an event is not authored yet we fall back to the few raw clips in res://assets/audio/sfx.

const FALLBACK := {
	"hit": ["snap1", "snap2", "snap3", "snap4"], "swing": [], "bell": ["bell"], "banish": ["pops"],
	"block": ["snap2"], "collapse": ["collapse"], "crows": ["crows"],
}

static var _raw_cache := {}


## Dev-only (combat_bench nofx): skip visual hit FX.
static var off := false


static func sfx(id: String, pos = null, opts: Dictionary = {}) -> void:
	var s := SfxManager.get_instance()
	var o := opts.duplicate()
	if pos is Vector3:
		o["position"] = pos
	if s and s.play(id, o) != null:
		return
	var key := id.get_slice(".", 0)
	var list: Array = FALLBACK.get(key, [])
	if list.is_empty() or Engine.get_main_loop() == null:
		return
	var n: String = list[randi() % list.size()]
	var path := "res://assets/audio/sfx/%s.ogg" % n
	if not ResourceLoader.exists(path):
		return
	if not _raw_cache.has(path):
		_raw_cache[path] = load(path)
	var p := AudioStreamPlayer.new()
	p.stream = _raw_cache[path]
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	p.volume_db = float(opts.get("volume_db", -6.0))
	p.pitch_scale = randf_range(0.9, 1.1)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


static func flash_light(parent: Node, pos: Vector3, color: Color, energy: float, rng: float, life: float) -> void:
	if off:
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, life)
	tw.tween_callback(l.queue_free)


## Burst of small quads (sparks, ash, water). One-shot CPU particles: cheap and renderer-agnostic.
## v0.4 painted impact flash (AI-generated starburst, edited): one billboard that pops and fades.
const SPARK_TEX := "res://assets/fx/painted/spark_burst.png"
const SMOKE_TEX := "res://assets/fx/painted/smoke_puff.png"
const HOLY_TEX := "res://assets/fx/painted/holy_burst.png"

static func flash_sprite(parent: Node, pos: Vector3, color: Color, size_m: float, life: float, tex_path := SPARK_TEX) -> void:
	if off:
		return
	if parent == null or not parent.is_inside_tree() or not ResourceLoader.exists(tex_path):
		return
	var t: Texture2D = load(tex_path)   # ResourceLoader caches; no static refs (clean exit)
	var s := Sprite3D.new()
	s.texture = t
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.double_sided = true
	s.no_depth_test = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.pixel_size = size_m / float(t.get_width())
	s.modulate = Color(1.0, lerpf(1.0, color.g, 0.3), lerpf(1.0, color.b, 0.3), 1.0)
	s.rotation.z = randf() * TAU
	parent.add_child(s)
	s.global_position = pos
	s.scale = Vector3.ONE * 0.55
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE * 1.15, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 0.0, life).set_delay(life * 0.35)
	tw.tween_callback(s.queue_free)


static func burst(parent: Node, pos: Vector3, color: Color, amount := 16, speed := 4.0, life := 0.5, size := 0.06, gravity := -9.0, emissive := true) -> void:
	if off:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var m := QuadMesh.new()
	m.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.vertex_color_use_as_albedo = true
	# v0.4: painted dust/ash puffs (AI-generated, edited) instead of flat squares
	if not emissive and color.s < 0.4 and ResourceLoader.exists(SMOKE_TEX):
		mat.albedo_texture = load(SMOKE_TEX)
		mat.albedo_color = Color(color.r * 1.6 + 0.08, color.g * 1.6 + 0.07, color.b * 1.6 + 0.07, 0.85)
		m.size = Vector2(size, size * 0.78) * 3.2
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.0
		if amount >= 8:
			flash_sprite(parent, pos, color, size * 11.0, 0.16)
	m.material = mat
	p.mesh = m
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = grad
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var t := p.get_tree().create_timer(life + 0.3, false)
	t.timeout.connect(p.queue_free)


## Procedural weapons (placeholders until ARTIST props land): pilgrim staff and arming sword.
static func make_staff() -> Node3D:
	var root := Node3D.new()
	root.name = "Staff"
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.022
	c.bottom_radius = 0.028
	c.height = 1.75
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.24, 0.14)
	mat.roughness = 0.8
	m.material_override = mat
	m.position = Vector3(0, 0.25, 0)
	root.add_child(m)
	return root


static func make_sword() -> Node3D:
	var root := Node3D.new()
	root.name = "Sword"
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.78, 0.8, 0.84)
	steel.metallic = 0.9
	steel.roughness = 0.28
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.22, 0.13, 0.08)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.35, 0.33, 0.32)
	iron.metallic = 0.8
	iron.roughness = 0.45
	var blade := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(0.05, 0.86, 0.008)
	blade.mesh = BoxMesh.new()
	(blade.mesh as BoxMesh).size = Vector3(0.048, 0.84, 0.008)
	blade.material_override = steel
	blade.position = Vector3(0, 0.56, 0)
	root.add_child(blade)
	var tip := MeshInstance3D.new()
	tip.mesh = bm
	(tip.mesh as PrismMesh).size = Vector3(0.048, 0.08, 0.008)
	tip.material_override = steel
	tip.position = Vector3(0, 1.02, 0)
	root.add_child(tip)
	var guard := MeshInstance3D.new()
	guard.mesh = BoxMesh.new()
	(guard.mesh as BoxMesh).size = Vector3(0.2, 0.025, 0.03)
	guard.material_override = iron
	guard.position = Vector3(0, 0.13, 0)
	root.add_child(guard)
	var grip := MeshInstance3D.new()
	grip.mesh = CylinderMesh.new()
	(grip.mesh as CylinderMesh).top_radius = 0.016
	(grip.mesh as CylinderMesh).bottom_radius = 0.016
	(grip.mesh as CylinderMesh).height = 0.14
	grip.material_override = leather
	grip.position = Vector3(0, 0.05, 0)
	root.add_child(grip)
	var pommel := MeshInstance3D.new()
	pommel.mesh = SphereMesh.new()
	(pommel.mesh as SphereMesh).radius = 0.025
	(pommel.mesh as SphereMesh).height = 0.05
	pommel.material_override = iron
	pommel.position = Vector3(0, -0.03, 0)
	root.add_child(pommel)
	return root


static func make_spear() -> Node3D:
	var root := Node3D.new()
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.02
	c.bottom_radius = 0.022
	c.height = 2.3
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.3, 0.18)
	m.material_override = mat
	m.position = Vector3(0, 0.6, 0)
	root.add_child(m)
	var head := MeshInstance3D.new()
	head.mesh = PrismMesh.new()
	(head.mesh as PrismMesh).size = Vector3(0.06, 0.24, 0.015)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.7, 0.7, 0.72)
	steel.metallic = 0.8
	head.material_override = steel
	head.position = Vector3(0, 1.86, 0)
	root.add_child(head)
	return root


static func make_crossbow() -> Node3D:
	var root := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.35, 0.22, 0.12)
	var stock := MeshInstance3D.new()
	stock.mesh = BoxMesh.new()
	(stock.mesh as BoxMesh).size = Vector3(0.05, 0.7, 0.06)
	stock.material_override = wood
	stock.position = Vector3(0, 0.2, 0)
	root.add_child(stock)
	var bow := MeshInstance3D.new()
	bow.mesh = BoxMesh.new()
	(bow.mesh as BoxMesh).size = Vector3(0.62, 0.035, 0.035)
	bow.material_override = wood
	bow.position = Vector3(0, 0.5, 0)
	root.add_child(bow)
	return root


static func make_buckler() -> Node3D:
	# v0.5: period buckler (MS I.33, c.1300): round, ~32 cm, shallow dish, raised steel boss over a
	# single central grip, rolled steel rim. Lathed around local +Y (the face looks along +Y);
	# the grip bar sits behind the boss at the origin so the hand socket holds it at its centre.
	var root := Node3D.new()
	root.name = "Buckler"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# profile (radius, height, steel?) from boss tip out to the rim and back under the rim
	var prof := [
		[0.0, 0.085, 1.0], [0.022, 0.082, 1.0], [0.038, 0.072, 1.0], [0.050, 0.056, 1.0], [0.056, 0.040, 1.0],
		[0.060, 0.034, 1.0], [0.064, 0.034, 0.0], [0.10, 0.028, 0.0], [0.14, 0.016, 0.0], [0.152, 0.012, 1.0],
		[0.162, 0.008, 1.0], [0.166, 0.0, 1.0], [0.160, -0.006, 1.0], [0.150, -0.002, 0.0], [0.06, 0.012, 0.0], [0.0, 0.014, 0.0]]
	var seg := 28
	for i in prof.size() - 1:
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		for s in seg:
			var t0 := TAU * s / seg
			var t1 := TAU * (s + 1) / seg
			var q := [Vector3(cos(t0) * a[0], a[1], sin(t0) * a[0]), Vector3(cos(t1) * a[0], a[1], sin(t1) * a[0]),
				Vector3(cos(t1) * b[0], b[1], sin(t1) * b[0]), Vector3(cos(t0) * b[0], b[1], sin(t0) * b[0])]
			var ca := Color(a[2], 0, 0)
			var cb := Color(b[2], 0, 0)
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_color(ca if k < 2 else cb)
				st.add_vertex(q[k])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "BucklerMesh"
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/style/buckler_cel.gdshader")
	m.material_override = mat
	root.add_child(m)
	var grip := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(0.10, 0.018, 0.022)
	grip.mesh = gb
	grip.position = Vector3(0, -0.006, 0)
	grip.material_override = mat
	root.add_child(grip)
	return root
