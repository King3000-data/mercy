class_name MercyCloth
extends Node
## Drop-in cloth for MERCY characters. It reads <char>_cloth.json (exported by the Blender pipeline) and
## builds a SpringBoneSimulator3D for the cloak_* / robe_* bone chains, plus capsule collisions on the
## hips, chest and legs.
##
##   var cloth := MercyCloth.new(); cloth.json_path = "res://assets/characters/elias/elias_cloth.json"
##   character.add_child(cloth)
##
## Tuning: cape_* / robe_* exports. For attacks or wind, push `external_force` (world space, m/s^2).

@export var character: Node3D
@export_file("*.json") var json_path := ""
@export var cape_stiffness := 0.35
@export var cape_drag := 0.25
@export var cape_gravity := 0.9
@export var robe_stiffness := 0.9
@export var robe_drag := 0.4
@export var robe_gravity := 1.0
@export var external_force := Vector3.ZERO:
	set(v):
		external_force = v
		if sim: sim.external_force = v

var sim: SpringBoneSimulator3D

func _ready() -> void:
	if character == null:
		character = get_parent() as Node3D
	var sk: Skeleton3D = character.find_child("GeneralSkeleton", true, false)
	if sk == null:
		var all := character.find_children("*", "Skeleton3D", true, false)
		sk = all.front() if all.size() > 0 else null
	if sk == null or json_path == "":
		push_warning("MercyCloth: no skeleton or json")
		return
	var f := FileAccess.open(json_path, FileAccess.READ)
	if f == null:
		push_warning("MercyCloth: cannot open " + json_path)
		return
	var rig: Dictionary = JSON.parse_string(f.get_as_text())
	var chains: Array = rig.get("chains", [])
	if chains.is_empty():
		return
	sim = SpringBoneSimulator3D.new()
	sim.name = "MercyClothSim"
	sk.add_child(sim)
	var valid := []
	for c in chains:
		if sk.find_bone(c["root"]) >= 0 and sk.find_bone(c["end"]) >= 0:
			valid.append(c)
	sim.setting_count = valid.size()
	for i in valid.size():
		var c: Dictionary = valid[i]
		var cape: bool = c["kind"] == "cape"
		sim.set_root_bone_name(i, c["root"])
		sim.set_end_bone_name(i, c["end"])
		sim.set_extend_end_bone(i, true)
		sim.set_end_bone_length(i, 0.12)
		sim.set_radius(i, float(c["radius"]))
		sim.set_stiffness(i, cape_stiffness if cape else robe_stiffness)
		sim.set_drag(i, cape_drag if cape else robe_drag)
		sim.set_gravity(i, cape_gravity if cape else robe_gravity)
		sim.set_enable_all_child_collisions(i, true)
	for cap in rig.get("capsules", []):
		if sk.find_bone(cap["bone"]) < 0:
			continue
		var col := SpringBoneCollisionCapsule3D.new()
		col.bone_name = cap["bone"]
		col.radius = float(cap["radius"])
		col.height = float(cap["height"])
		var o: Array = cap["offset"]
		col.position_offset = Vector3(o[0], o[1], o[2])
		var r: Array = cap["rot"]
		col.rotation_offset = Quaternion.from_euler(Vector3(deg_to_rad(r[0]), deg_to_rad(r[1]), deg_to_rad(r[2])))
		sim.add_child(col)
	sim.external_force = external_force
