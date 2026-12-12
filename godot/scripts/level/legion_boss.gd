class_name LegionBoss
extends Node3D
## P10 — Legion (06-enemies-bosses §Legion). "My name is Legion: for we are many."
## Not a body: a crowd. It fills the vault of the nave as a heaving dark mass of many bodies; eyes open
## one by one along the beams and follow Elias; long grey arms drop out of the dark to strike the floor.
## It KILLS NO ONE: it only throws down, and whoever falls gets up (player death restarts the phase).
##   Phase 1 "the crowd":  single arms fall (floor shadow telegraph ~0.9 s). A fallen hand lies on the
##                          stones ~1.5 s and can be struck. Crowd breathing between blows.
##   Phase 2 "the eyes":    at 60 %: a roof truss comes down (the beam Cecco is later pinned under),
##                          the holy-water stoup cracks, eyes weep black tears down the beams at Elias
##                          (blockable / deflectable), arms fall in pairs.
##   Phase 3 "Exsurgat":    Legion cannot be hurt. Anselm, dying in the doorway, prays Psalm 67; Elias
##                          holds the lamp-lit chancel for 40 s while the light from the altar grows.
##                          The light wins: no fanfare, the mass burns away white, then silence.

signal phase_changed(p: int)
signal broken          # phase 2 emptied: the level stages Anselm's psalm, then calls survive()
signal expelled

const FLESH := preload("res://shaders/fx/legion_flesh.gdshader")
const EYE := preload("res://shaders/fx/legion_eye.gdshader")
const SHADOW := preload("res://shaders/fx/legion_shadow.gdshader")

var level: Node
var u_min := 4.0
var u_max := 25.5
var ceiling := 6.7
var hp := 34.0
var max_hp := 34.0
var phase := 0
var active := false
var invulnerable := false
var mass: MultiMeshInstance3D
var flesh_mat: ShaderMaterial
var eyes: Array = []           # [{node, mat, u, open, blink_t}]
var arms: Array = []           # live arm dictionaries
var tears: Array = []
var light_rise: OmniLight3D
var _breath := 0.0
var _t := 0.0
var _next_attack := 2.5
var _survive_left := 0.0
var _hurt := 0.0
var truss_fallen := false


static func create(lv: Node, u0: float, u1: float) -> LegionBoss:
	var b := LegionBoss.new()
	b.level = lv
	b.u_min = u0
	b.u_max = u1
	b.name = "Legion"
	lv.add_child(b)
	b._build()
	return b


## One hanging, bowed figure (head and arms down, legs lost in the knot above), merged into a
## single mesh for the MultiMesh: the mass reads as a crowd of people, not balloons.
static func _hanging_body() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var torso := CapsuleMesh.new()
	torso.radius = 0.2
	torso.height = 0.95
	torso.radial_segments = 10
	torso.rings = 4
	st.append_from(torso, 0, Transform3D(Basis().scaled(Vector3(1.15, 1.0, 0.75)), Vector3(0, 0.05, 0)))
	var legs := CapsuleMesh.new()
	legs.radius = 0.12
	legs.height = 0.8
	legs.radial_segments = 8
	legs.rings = 3
	for sx in [-0.09, 0.09]:
		st.append_from(legs, 0, Transform3D(Basis.from_euler(Vector3(0, 0, sx * 1.6)), Vector3(sx, 0.75, 0)))
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.3
	head.radial_segments = 10
	head.rings = 6
	st.append_from(head, 0, Transform3D(Basis(), Vector3(0, -0.56, 0.07)))   # bowed: hangs below the shoulders
	var arm := CapsuleMesh.new()
	arm.radius = 0.06
	arm.height = 0.72
	arm.radial_segments = 6
	arm.rings = 3
	for sx in [-1.0, 1.0]:   # arms reaching down and out, fingers toward the nave
		st.append_from(arm, 0, Transform3D(Basis.from_euler(Vector3(0.35, 0, sx * -0.42)), Vector3(sx * 0.3, -0.5, 0.08)))
	return st.commit()


func _build() -> void:
	flesh_mat = ShaderMaterial.new()
	flesh_mat.shader = FLESH
	# the crowd: many bodies knotted in the vault, hanging heads and shoulders, never one shape
	# (v0.6: each instance is a hanging figure -- torso, bowed head, reaching arms -- not a capsule)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = false
	mm.mesh = _hanging_body()
	var n := 64
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 1295
	for i in n:
		var x := rng.randf_range(u_min - 1.0, u_max + 1.0)
		var y := ceiling - rng.randf_range(0.2, 1.2) - 0.35 * sin((x - u_min) / (u_max - u_min) * PI)
		var z := rng.randf_range(-3.3, -1.7)
		var bs := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0, TAU), rng.randf_range(-0.7, 0.7)))
		bs = bs.scaled(Vector3.ONE * rng.randf_range(0.85, 1.25))
		mm.set_instance_transform(i, Transform3D(bs, Vector3(x, y, z)))
	mass = MultiMeshInstance3D.new()
	mass.multimesh = mm
	mass.material_override = flesh_mat
	mass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mass)
	# eyes along the tie-beams, shut until the fight wakes them
	for i in 26:
		var e := MeshInstance3D.new()
		var q := QuadMesh.new()
		var s := rng.randf_range(0.22, 0.42)
		q.size = Vector2(s * 1.5, s)
		e.mesh = q
		var m := ShaderMaterial.new()
		m.shader = EYE
		m.set_shader_parameter("seed", float(i) * 1.7)
		m.set_shader_parameter("open_amt", 0.0)
		e.material_override = m
		var eu := lerpf(u_min, u_max, (i + rng.randf_range(-0.3, 0.3)) / 25.0)
		e.position = Vector3(eu, ceiling - rng.randf_range(0.5, 1.4), -1.35 + rng.randf_range(-0.2, 0.2))
		e.rotation.z = rng.randf_range(-0.35, 0.35)
		add_child(e)
		eyes.append({"node": e, "mat": m, "u": eu, "open": 0.0, "want": 0.0, "blink_t": rng.randf_range(1.0, 5.0), "blink": 0.0, "home_y": e.position.y})
	light_rise = OmniLight3D.new()
	light_rise.light_color = Color(1.0, 0.97, 0.9)
	light_rise.light_energy = 0.0
	light_rise.omni_range = 14.0
	light_rise.position = Vector3(u_max + 5.0, 3.0, -1.0)
	add_child(light_rise)
	visible = false


func appear(t := 6.0) -> void:
	visible = true
	flesh_mat.set_shader_parameter("dissolve", 1.0)
	var tw := create_tween()
	tw.tween_method(func(v): flesh_mat.set_shader_parameter("dissolve", v), 1.0, 0.0, t).set_trans(Tween.TRANS_SINE)
	Fx.sfx("demon.legion", Vector3((u_min + u_max) * 0.5, ceiling - 1.0, -2.0))
	# the eyes open one by one along the beams
	var order := range(eyes.size())
	order.shuffle()
	for k in order.size():
		var e: Dictionary = eyes[order[k]]
		get_tree().create_timer(t * 0.35 + k * 0.16, false).timeout.connect(func(): e.want = 1.0)
	await tw.finished


func start() -> void:
	active = true
	phase = 1
	_next_attack = 1.5
	level.hud.show_boss("LEGION", "for we are many")
	level.hud.boss_hp(1.0)
	phase_changed.emit(1)


func survive(seconds := 40.0) -> void:
	phase = 3
	invulnerable = true
	active = true
	_survive_left = seconds
	_next_attack = 1.2
	phase_changed.emit(3)
	var tw := create_tween()
	tw.tween_property(light_rise, "light_energy", 6.0, seconds).set_trans(Tween.TRANS_SINE)


func restart_phase() -> void:
	for a in arms:
		_kill_arm(a)
	arms.clear()
	for tr in tears:
		if is_instance_valid(tr.node):
			tr.node.queue_free()
	tears.clear()
	if phase == 3:
		_survive_left = maxf(_survive_left, 20.0)
	_next_attack = 2.5


# ------------------------------------------------------------------ frame

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	# crowd breathing: slow, uneven, a sound the player feels before he sees
	var br := 0.5 + 0.5 * sin(_t * 0.9) * (0.8 + 0.2 * sin(_t * 0.31))
	if br > 0.97 and _breath <= 0.97:
		Fx.sfx("demon.breath", Vector3(level.player.u, ceiling - 1.0, -2.0))
	_breath = br
	_hurt = move_toward(_hurt, 0.0, delta * 3.0)
	flesh_mat.set_shader_parameter("breath", br)
	flesh_mat.set_shader_parameter("hurt", _hurt)
	mass.scale = Vector3(1.0, 1.0 + 0.02 * br, 1.0)
	_update_eyes(delta)
	_update_tears(delta)
	if not active:
		return
	if level.busy or level.player.dead:
		return
	if phase == 3:
		_survive_left -= delta
		if _survive_left <= 0.0:
			active = false
			_expel()
			return
	_next_attack -= delta
	if _next_attack <= 0.0:
		_attack()


func _update_eyes(delta: float) -> void:
	var pu: float = level.player.u
	for e in eyes:
		e.open = move_toward(e.open, e.want, delta * 1.4)
		e.blink_t -= delta
		if e.blink_t <= 0.0:
			e.blink_t = randf_range(2.0, 6.0)
			e.blink = 1.0
		e.blink = move_toward(e.blink, 0.0, delta * 6.0)
		var m: ShaderMaterial = e.mat
		m.set_shader_parameter("open_amt", e.open)
		m.set_shader_parameter("blink", e.blink)
		m.set_shader_parameter("hurt", _hurt)
		var dx := clampf((pu - float(e.u)) / 6.0, -1.0, 1.0)
		m.set_shader_parameter("look", Vector2(dx, 0.55))


func _attack() -> void:
	var pu: float = level.player.u
	match phase:
		1:
			_drop_arm(clampf(pu + randf_range(-0.6, 0.6), u_min, u_max))
			_next_attack = randf_range(2.4, 3.2)
		2:
			if randf() < 0.45:
				_drop_arm(clampf(pu + randf_range(-0.4, 0.4), u_min, u_max))
				_drop_arm.call_deferred(clampf(pu + signf(randf() - 0.5) * randf_range(1.6, 2.6), u_min, u_max), 0.35)
			else:
				_weep(pu)
			_next_attack = randf_range(2.2, 2.9)
		3:
			_drop_arm(clampf(pu + randf_range(-0.5, 0.5), u_min, u_max))
			if randf() < 0.5:
				_weep(pu)
			_next_attack = randf_range(1.7, 2.4)


# ------------------------------------------------------------------ arms

func _make_arm() -> Node3D:
	var root := Node3D.new()
	var upper := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.16
	c.bottom_radius = 0.09
	c.height = 1.0
	c.radial_segments = 10
	c.rings = 4
	upper.mesh = c
	upper.material_override = flesh_mat
	upper.name = "Arm"
	root.add_child(upper)
	var elbow := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.13
	sp.height = 0.26
	elbow.mesh = sp
	elbow.material_override = flesh_mat
	elbow.name = "Elbow"
	root.add_child(elbow)
	var hand := Node3D.new()
	hand.name = "Hand"
	root.add_child(hand)
	var palm := MeshInstance3D.new()
	var pc := CapsuleMesh.new()
	pc.radius = 0.11
	pc.height = 0.34
	palm.mesh = pc
	palm.material_override = flesh_mat
	palm.scale = Vector3(1.3, 1.0, 0.55)
	hand.add_child(palm)
	# long fingers splayed like a spider when they hit the stones
	for f in 5:
		var fm := MeshInstance3D.new()
		var fc := CapsuleMesh.new()
		fc.radius = 0.028
		fc.height = 0.42 if f != 0 else 0.3
		fm.mesh = fc
		fm.material_override = flesh_mat
		var ang := lerpf(-1.05, 1.05, f / 4.0)
		fm.position = Vector3(sin(ang) * 0.2, -0.2 - cos(ang) * 0.12, 0.02)
		fm.rotation = Vector3(0.0, 0.0, ang * 1.15)
		hand.add_child(fm)
	return root


## Arm geometry for a given reach (0 = in the vault, 1 = hand flat on the floor).
func _pose_arm(a: Dictionary, reach: float) -> void:
	if not is_instance_valid(a.get("node")):
		return   # arm freed (expelled / phase change) while its tween was still running
	var root: Node3D = a.node
	var top := Vector3(a.u + a.sway, ceiling - 0.6, -0.15)
	var floor_y: float = level.ground_at(a.u, 0, 0) + 0.12
	var hand_y := lerpf(top.y - 0.3, floor_y, reach)
	var hand_p := Vector3(a.u, hand_y, 0.05)
	var mid := (top + hand_p) * 0.5 + Vector3(a.sway * 0.6, 0, -0.25)
	var arm: MeshInstance3D = root.get_node("Arm")
	var length := top.distance_to(hand_p)
	arm.position = (top + hand_p) * 0.5
	arm.scale = Vector3(1, maxf(length, 0.05), 1)
	arm.look_at_from_position(arm.position, hand_p, Vector3.FORWARD)
	arm.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	(root.get_node("Elbow") as Node3D).position = mid
	var hand: Node3D = root.get_node("Hand")
	hand.position = hand_p + Vector3(0, 0.12, 0)
	hand.rotation = Vector3(0.0, 0.0, a.sway * 0.4)


func _drop_arm(at_u: float, delay := 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if not active:
		return
	var a := {"u": at_u, "sway": randf_range(-0.6, 0.6), "node": _make_arm(), "target": null, "alive": true}
	add_child(a.node)
	arms.append(a)
	_pose_arm(a, 0.0)
	# telegraph: a cold shadow spreads on the floor and grit sifts from the vault
	var sh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.9, 1.3)
	q.orientation = PlaneMesh.FACE_Y
	sh.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = SHADOW
	sh.material_override = sm
	sh.position = Vector3(at_u, level.ground_at(at_u, 0, 0) + 0.02, 0.0)
	add_child(sh)
	Fx.burst(self, Vector3(at_u, ceiling - 0.7, -0.3), Color(0.55, 0.5, 0.45), 10, 0.6, 1.0, 0.03, -3.0, false)
	Fx.sfx("demon.move", Vector3(at_u, ceiling - 1.0, 0.0))
	var tel := create_tween()
	tel.tween_method(func(v): sm.set_shader_parameter("amount", v), 0.0, 1.0, 0.85)
	tel.parallel().tween_method(func(v): _pose_arm(a, v), 0.0, 0.12, 0.85)
	await tel.finished
	if not a.alive:
		sh.queue_free()
		return
	var fall := create_tween()
	fall.tween_method(func(v): _pose_arm(a, v), 0.12, 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	if not a.alive:
		sh.queue_free()
		return
	# impact
	Fx.sfx("demon.attack", Vector3(at_u, 0.3, 0.0))
	Fx.sfx("env.collapse", Vector3(at_u, 0.3, 0.0), {"volume_db": -10.0})
	Fx.burst(self, Vector3(at_u, 0.15, 0.1), Color(0.6, 0.55, 0.5), 18, 2.5, 0.7, 0.05, -6.0, false)
	level.cam_shake = maxf(level.cam_shake, 0.55)
	var p: Player = level.player
	if absf(p.u - at_u) < 0.8 and p.y < level.ground_at(at_u, 0, 0) + 1.0:
		p.take_hit(2.0, at_u, null, true)
	sh.queue_free()
	# the hand lies on the stones, twitching: strike it
	var tgt := LegionHand.new()
	tgt.boss = self
	tgt.u = at_u
	tgt.y = level.ground_at(at_u, 0, 0)
	tgt.position = Vector3(at_u, 0.3, 0.05)
	add_child(tgt)
	a.target = tgt
	if not invulnerable:
		level.enemies.append(tgt)
	var lie := 1.6 if phase == 1 else 1.2
	var tt := 0.0
	while tt < lie and a.alive:
		tt += get_process_delta_time()
		_pose_arm(a, 1.0 - 0.02 * sin(tt * 18.0))
		await get_tree().process_frame
	await _withdraw(a)


func _withdraw(a: Dictionary) -> void:
	if a.target and is_instance_valid(a.target):
		a.target.state = "gone"
		a.target.queue_free()
	if not is_instance_valid(a.node):
		return
	var up := create_tween()
	up.tween_method(func(v): _pose_arm(a, v), 1.0, 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await up.finished
	_kill_arm(a)
	arms.erase(a)


func _kill_arm(a: Dictionary) -> void:
	a.alive = false
	if a.target and is_instance_valid(a.target):
		a.target.state = "gone"
		a.target.queue_free()
	if is_instance_valid(a.node):
		a.node.queue_free()


func hurt(dmg: float, at_u: float) -> void:
	if invulnerable:
		return
	hp = maxf(hp - dmg, 0.0)
	_hurt = 1.0
	Fx.sfx("demon.hurt", Vector3(at_u, 1.0, 0.0))
	level.hud.boss_hp(hp / max_hp)
	for a in arms:
		if a.target and is_instance_valid(a.target) and absf(a.u - at_u) < 0.2:
			_withdraw.call_deferred(a)
	if phase == 1 and hp <= max_hp * 0.6:
		_to_phase2()
	elif phase == 2 and hp <= 0.0:
		active = false
		invulnerable = true
		for a in arms:
			_kill_arm(a)
		arms.clear()
		broken.emit()


# ------------------------------------------------------------------ phase 2: truss, stoup, tears

func _to_phase2() -> void:
	phase = 2
	phase_changed.emit(2)
	Fx.sfx("demon.growl", Vector3(level.player.u, ceiling - 1.0, -2.0))
	for e in eyes:
		e.home_y = float(e.home_y) - randf_range(0.2, 0.9)   # they come down the beams
		var tw := create_tween()
		tw.tween_property(e.node, "position:y", e.home_y, 2.0).set_trans(Tween.TRANS_SINE)
	if level.has_method("legion_phase2"):
		level.legion_phase2()


func _weep(pu: float) -> void:
	# the nearest open eye to Elias weeps a black tear that runs down toward him
	var best: Dictionary = {}
	for e in eyes:
		if float(e.open) > 0.8 and (best.is_empty() or absf(float(e.u) - pu) < absf(float(best.u) - pu)):
			best = e
	if best.is_empty():
		return
	best.blink = 0.0
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.26
	m.mesh = s
	m.material_override = flesh_mat
	var from: Vector3 = (best.node as Node3D).position
	m.position = from
	add_child(m)
	Fx.sfx("demon.growl.imp", from)
	tears.append({"node": m, "v": Vector3((pu - from.x) * 0.55, -1.0, 0.0), "t": 0.0})


func _update_tears(delta: float) -> void:
	var p: Player = level.player
	for tr in tears.duplicate():
		var n: MeshInstance3D = tr.node
		if not is_instance_valid(n):
			tears.erase(tr)
			continue
		tr.t += delta
		tr.v.y -= 7.5 * delta
		n.position += tr.v * delta
		n.position.z = lerpf(n.position.z, 0.0, delta * 2.0)
		var gy: float = level.ground_at(n.position.x, 0, 0)
		if absf(n.position.x - p.u) < 0.35 and absf(n.position.y - (p.y + 1.0)) < 0.8:
			p.take_hit(1.0, n.position.x, null, false)
			Fx.burst(self, n.position, Color(0.05, 0.03, 0.05), 10, 2.0, 0.4, 0.04)
			n.queue_free()
			tears.erase(tr)
		elif n.position.y <= gy + 0.05 or tr.t > 4.0:
			Fx.burst(self, Vector3(n.position.x, gy + 0.05, 0.0), Color(0.05, 0.03, 0.05), 10, 1.4, 0.5, 0.04, -4.0, false)
			n.queue_free()
			tears.erase(tr)


# ------------------------------------------------------------------ expulsion

func _expel() -> void:
	for a in arms:
		_kill_arm(a)
	arms.clear()
	Fx.sfx("demon.death", Vector3(level.player.u, ceiling - 1.0, -2.0))
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v): flesh_mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(light_rise, "light_energy", 14.0, 1.2)
	for e in eyes:
		e.want = 0.0
	await tw.finished
	var out := create_tween()
	out.tween_property(light_rise, "light_energy", 0.0, 2.5)
	await out.finished
	visible = false
	active = false
	expelled.emit()


## Duck-typed enemy record so the player's normal sword/staff hit check lands on a fallen hand.
class LegionHand:
	extends Node3D
	var boss: LegionBoss
	var u := 0.0
	var lat := 0.0
	var y := 0.0
	var radius := 0.45
	var state := "lying"
	var kind := "legion"
	var dead := false   # ChurchLevel._solid (slice_level) reads `.dead` on every enemy
	var hp := 1.0
	var max_hp := 1.0

	func _ready() -> void:
		set_meta("sfx_material", "flesh")

	func take_damage(dmg: float, _dir: float, _knock: float, heavy: bool) -> bool:
		if state == "gone" or boss == null:
			return false
		boss.hurt(dmg * (1.4 if heavy else 1.0), u)
		Fx.burst(boss, global_position, Color(0.06, 0.04, 0.06), 12, 2.4, 0.5, 0.05)
		return true

	func center() -> Vector3:
		return global_position

	func is_demon() -> bool:
		return true
