class_name HolyWater
extends Node3D
## Thrown flask of holy water: ballistic arc, shatters on the ground or on contact with a demon.
## Strength scales with StoryState.holy_aid() (soul state), applied in SliceLevel.holy_splash.

var level: Node
var vel := Vector3.ZERO
var life := 0.0
var mesh: MeshInstance3D


func launch(lvl: Node, from: Vector3, v: Vector3) -> void:
	add_to_group("gameplay_visible")
	level = lvl
	global_position = from
	vel = v
	mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.07
	s.height = 0.16
	mesh.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.85, 0.95, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(0.5, 0.65, 0.8)
	m.emission_energy_multiplier = 0.6
	mesh.material_override = m
	add_child(mesh)


func _physics_process(delta: float) -> void:
	life += delta
	vel.y -= 9.81 * delta
	var next := global_position + vel * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, next, 5)
	var contact := get_world_3d().direct_space_state.intersect_ray(q)
	global_position = next if contact.is_empty() else contact.position
	mesh.rotation.x += delta * 12.0
	if not contact.is_empty() or life > 3.0:
		level.holy_splash(global_position)
		queue_free()
