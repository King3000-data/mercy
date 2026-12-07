class_name Bolt
extends Node3D
## Crossbow bolt: straight flight at the target's position when loosed. Guard blocks, parry deflects,
## roll i-frames pass through it.

const SPEED := 24.0
var level: Node
var owner_enemy: Node
var vel := Vector3.ZERO
var life := 0.0


func launch(lvl: Node, from_enemy: Node, from: Vector3, to: Vector3) -> void:
	add_to_group("gameplay_visible")
	level = lvl
	owner_enemy = from_enemy
	global_position = from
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
	if not hit.is_empty():
		global_position = hit.position
		if hit.collider == level.player:
			var from_u: float = owner_enemy.u if is_instance_valid(owner_enemy) else level.player.u - level.player.facing
			level.player.take_hit(1.0 * level.damage_mult(), from_u, null)
		Fx.sfx("hit.bolt", global_position)
		queue_free()
		return
	global_position = next
	if life > 2.0:
		queue_free()
