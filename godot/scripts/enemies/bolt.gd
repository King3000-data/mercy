class_name Bolt
extends Node3D
## Crossbow bolt: straight flight at the target's position when loosed. Guard blocks, parry deflects,
## roll i-frames pass through it.

const SPEED := 24.0
var level: Node
var owner_enemy: Node
var vel := Vector3.ZERO
var life := 0.0


var kind := "bolt"


func launch(lvl: Node, from_enemy: Node, from: Vector3, to: Vector3, k := "bolt") -> void:
	add_to_group("gameplay_visible")
	level = lvl
	owner_enemy = from_enemy
	kind = k
	global_position = from
	if kind == "firepot":
		# a lobbed clay pot of pitch: slow, high arc (readable, dodgeable), burning wick
		var d := to - from
		var tt := clampf(absf(d.length()) / 9.0, 0.55, 1.1)
		vel = Vector3(d.x / tt, d.y / tt + 0.5 * 9.81 * tt, d.z / tt)
		var pot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.16
		sm.radial_segments = 10
		sm.rings = 5
		pot.mesh = sm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.45, 0.27, 0.17)
		pot.material_override = pm
		add_child(pot)
		var f := FireFX.make("torch", true, false)
		f.scale = Vector3.ONE * 0.45
		f.position.y = 0.08
		add_child(f)
		return
	vel = (to - from).normalized() * SPEED
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.025, 0.025, 0.42)
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.25, 0.15)
	m.material_override = mat
	add_child(m)
	look_at(global_position + vel, Vector3.UP)


func _physics_process(delta: float) -> void:
	life += delta
	vel.y -= 9.81 * delta
	var old := global_position
	var next := old + vel * delta
	var q := PhysicsRayQueryParameters3D.create(old, next, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if kind == "firepot":
		rotation = Vector3.ZERO
	if not hit.is_empty() and kind == "firepot":
		global_position = hit.position
		if hit.collider == level.player:
			var fu: float = owner_enemy.u if is_instance_valid(owner_enemy) else level.player.u - level.player.facing
			level.player.take_hit(1.0 * level.damage_mult(), fu, null)
		_splash(hit.position)
		queue_free()
		return
	if not hit.is_empty():
		global_position = hit.position
		if hit.collider == level.player:
			var from_u: float = owner_enemy.u if is_instance_valid(owner_enemy) else level.player.u - level.player.facing
			level.player.take_hit(1.0 * level.damage_mult(), from_u, null)
		Fx.sfx("hit.bolt", global_position)
		queue_free()
		return
	global_position = next
	if life > (3.0 if kind == "firepot" else 2.0):
		queue_free()


## pot breaks: a short-lived pitch fire on the ground (burns 2.5 s, hurts if stood in)
func _splash(at: Vector3) -> void:
	Fx.sfx("hit.bolt", at)
	Fx.burst(level, at + Vector3.UP * 0.2, Color(1.0, 0.55, 0.18), 22, 4.0, 0.5, 0.05)
	Fx.flash_light(level, at + Vector3.UP * 0.5, Color(1.0, 0.55, 0.2), 4.0, 5.0, 0.4)
	var pool := FireFX.make("brazier", true, false)
	level.add_child(pool)
	pool.global_position = at
	var t := pool.create_tween()
	t.tween_interval(2.0)
	t.tween_property(pool, "scale", Vector3(0.6, 0.05, 0.6), 0.6)
	t.tween_callback(pool.queue_free)
	var hurt := func():
		var p = level.player
		if is_instance_valid(p) and not p.dead and p.global_position.distance_to(at) < 0.9:
			p.take_hit(0.5 * level.damage_mult(), p.u - p.facing, null)
	pool.get_tree().create_timer(0.8).timeout.connect(hurt)
