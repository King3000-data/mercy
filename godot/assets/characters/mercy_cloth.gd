class_name MercyCloth
extends Node
## Spring-bone cloth for MERCY characters (draw-to-fix-handoff §3, v0.5). Reads <char>_cloth.json
## (chains with `kind`, `radius`; capsules on humanoid bones), builds one SpringBoneSimulator3D on
## the character's skeleton with per-kind presets, the json capsules plus a ground plane, resets on
## facing flips, feeds body inertia + wind as external force, and can hold cape/hair poses at 15 Hz.
##
##   var cloth := MercyCloth.new(); cloth.character = actor
##   cloth.json_path = "res://assets/characters/elias_drawn/elias_bc_cloth.json"
##   actor.add_child(cloth)          # frees itself when the rig has none of the json's chains
##
## When active it sets `character.set_meta("spring_cloth", true)` so DRAW's drawn look drops its
## shader sway (no double animation).
##
## Deviation from the handoff: the simulator runs in the skeleton's normal (idle) modifier callback,
## not MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS. That mode is per skeleton and would move FootIK and
## AnimLayer onto physics ticks too (visible stepping whenever fps != 60). Forces, resets and
## impulses are computed in _physics_process at the fixed 60 Hz tick.

## Presets per chain kind: [stiffness, drag, gravity, radius] (handoff §3.2).
const PRESETS := {
	"cape": [0.35, 0.25, 0.9, 0.03],     # wool cloak
	"cloak": [0.35, 0.25, 0.9, 0.03],
	"veil": [0.25, 0.35, 0.6, 0.02],     # linen veil / coif / hood
	"coif": [0.25, 0.35, 0.6, 0.02],
	"hood": [0.25, 0.35, 0.6, 0.02],
	"hair": [0.6, 0.45, 0.3, 0.015],
	"strap": [0.8, 0.5, 1.0, 0.01],      # leather strap
	"mail": [0.95, 0.6, 1.0, 0.02],
	"robe": [0.9, 0.4, 1.0, 0.03],       # pre-v0.5 robe chains
}
const HELD_KINDS := ["cape", "cloak", "hair"]
const WIND_ACC := 0.15       # m/s^2 idle wind
const WIND_HZ := 0.3
const INERTIA := 0.02        # external_force = -body_accel * INERTIA + wind
const LAND_IMPULSE := 3.0    # m/s^2 for one physics frame on take-off / landing

@export var character: Node3D
@export_file("*.json") var json_path := ""
## Room interiors get 30 % of the wind.
@export var interior := false
## Optional chunky 15 Hz look on cape + hair: simulate every frame, publish every 4th.
@export var held_15hz := false
## Extra force pushed by gameplay (attacks, gusts); added to inertia + wind.
@export var external_force := Vector3.ZERO
## 0 disables the idle wind (tests, cutscenes).
@export var wind_scale := 1.0
## dev/test A/B only: rotating the force into skeleton space made mirroring WORSE (external_force is world-space)
var world_force := false
static var dev := {}

var sim: SpringBoneSimulator3D
var skel: Skeleton3D
var plane: SpringBoneCollisionPlane3D
var hold: Node
var chains: Array = []          # [{kind, root, end, radius, bones:PackedInt32Array, rest_len}]
var resets := 0
var last_force := Vector3.ZERO
var _t := 0.0
var _prev_pos := Vector3.ZERO
var _prev_vel := Vector3.ZERO
var _have_prev := 0
var _facing := 0.0
var _grounded := true
var _ticks := 0


func _ready() -> void:
	if character == null:
		character = get_parent() as Node3D
	if character:
		skel = character.find_child("GeneralSkeleton", true, false) as Skeleton3D
		if skel == null:
			var all := character.find_children("*", "Skeleton3D", true, false)
			skel = all.front() if all.size() > 0 else null
	if skel == null or json_path == "" or not FileAccess.file_exists(json_path):
		queue_free()
		return
	var rig = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not (rig is Dictionary):
		queue_free()
		return
	for c in rig.get("chains", []):
		var r := skel.find_bone(str(c.get("root", "")))
		var e := skel.find_bone(str(c.get("end", "")))
		if r < 0 or e < 0:
			continue
		var bones := PackedInt32Array()
		var b := e
		while b >= 0 and b != r:
			bones.insert(0, b)
			b = skel.get_bone_parent(b)
		if b != r:
			continue
		bones.insert(0, r)
		chains.append({"kind": str(c.get("kind", "cape")), "root": str(c.root), "end": str(c.end),
			"radius": float(c.get("radius", -1.0)), "bones": bones})
	if chains.is_empty():
		queue_free()
		return
	sim = SpringBoneSimulator3D.new()
	sim.name = "MercyClothSim"
	skel.add_child(sim)
	sim.setting_count = chains.size()
	for i in chains.size():
		var c: Dictionary = chains[i]
		var p: Array = PRESETS.get(c.kind, PRESETS["cape"])
		sim.set_root_bone_name(i, c.root)
		sim.set_end_bone_name(i, c.end)
		sim.set_extend_end_bone(i, true)
		sim.set_end_bone_length(i, 0.08 if c.kind == "hair" else 0.12)
		sim.set_radius(i, c.radius if c.radius > 0.0 else p[3])
		sim.set_stiffness(i, p[0])
		sim.set_drag(i, p[1])
		sim.set_gravity(i, p[2])
		sim.set_enable_all_child_collisions(i, true)
		c["rest_len"] = _chain_len(c.bones) + sim.get_end_bone_length(i)
	for cap in rig.get("capsules", []):
		if skel.find_bone(str(cap.bone)) < 0:
			continue
		var col := SpringBoneCollisionCapsule3D.new()
		col.bone_name = str(cap.bone)
		col.radius = float(cap.radius)
		col.height = float(cap.height)
		var o: Array = cap.get("offset", [0, 0, 0])
		col.position_offset = Vector3(o[0], o[1], o[2])
		var rr: Array = cap.get("rot", [0, 0, 0])
		col.rotation_offset = Quaternion.from_euler(Vector3(deg_to_rad(rr[0]), deg_to_rad(rr[1]), deg_to_rad(rr[2])))
		if not dev.has("nocaps"): sim.add_child(col)
	# ground plane, re-placed every physics tick under the character's feet
	plane = SpringBoneCollisionPlane3D.new()
	plane.name = "Ground"
	plane.bone = 0
	if not dev.has("noplane"): sim.add_child(plane)
	if held_15hz:
		var h := HoldModifier.new()
		h.cloth = self
		hold = h
		skel.add_child(h)   # after the simulator in the modifier order
	character.set_meta("spring_cloth", true)
	_facing = _sign_facing()
	_place_ground()


func _exit_tree() -> void:
	if character and is_instance_valid(character) and character.has_meta("spring_cloth"):
		character.remove_meta("spring_cloth")


func _chain_len(bones: PackedInt32Array) -> float:
	var l := 0.0
	for k in range(1, bones.size()):
		l += skel.get_bone_rest(bones[k]).origin.length()
	return l


func _sign_facing() -> float:
	var f = character.get("facing")
	return signf(float(f)) if f != null else 0.0


func _physics_process(delta: float) -> void:
	if sim == null:
		return
	_t += delta
	# start from the animated pose, not the bind pose: the first ticks after spawn see the rig jump
	# from T-pose to the clip (and any initial facing), which otherwise launches the cloth and makes
	# two otherwise identical characters swing differently for ~1 s (test_cloth mirror check)
	_ticks += 1
	if _ticks == 2:
		sim.reset()
	# facing flip -> reset so the cape does not swing through the body
	var f := _sign_facing()
	if f != 0.0 and _facing != 0.0 and f != _facing and not dev.has("noreset"):
		reset()
	if f != 0.0:
		_facing = f
	# inertia + wind
	var pos := character.global_position
	var force := Vector3.ZERO
	if _have_prev >= 2:
		var vel := (pos - _prev_pos) / delta
		var acc := (vel - _prev_vel) / delta
		if acc.length() < 400.0:   # teleports / warps are not inertia
			force += -acc * INERTIA
		_prev_vel = vel
	elif _have_prev == 1:
		_prev_vel = (pos - _prev_pos) / delta
	_have_prev = mini(_have_prev + 1, 2)
	_prev_pos = pos
	var wind := WIND_ACC * (0.3 if interior else 1.0) * wind_scale
	force += Vector3(wind * (0.6 + 0.4 * sin(TAU * WIND_HZ * _t)), 0.0, wind * 0.3 * sin(TAU * WIND_HZ * 0.7 * _t + 1.3))
	var g = character.get("on_ground")
	if g != null and bool(g) != _grounded:
		_grounded = bool(g)
		force += Vector3(0.0, -LAND_IMPULSE, 0.0)
	force += external_force
	last_force = force
	# external_force is world-space (A/B in test_cloth: rotating it into skeleton space broke mirroring)
	if dev.has("noforce"): force = Vector3.ZERO
	sim.external_force = skel.global_transform.basis.orthonormalized().inverse() * force if world_force else force
	_place_ground()


func _place_ground() -> void:
	# plane at the character's feet, normal world-up, expressed in bone 0's space
	var gp := character.global_position
	var bone_xf := skel.global_transform * skel.get_bone_global_pose(0)
	var inv := bone_xf.affine_inverse()
	plane.position_offset = inv * Vector3(gp.x, gp.y + 0.01, gp.z)
	plane.rotation_offset = Quaternion(inv.basis.orthonormalized())


func reset() -> void:
	resets += 1
	if sim and sim.has_method("reset"):
		sim.reset()
	if hold:
		hold.held.clear()


## Copies the simulated cape/hair poses only every 4th frame and holds them in between.
class HoldModifier extends SkeletonModifier3D:
	var cloth: MercyCloth
	var held := {}
	var _n := 0

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or cloth == null:
			return
		_n += 1
		var publish := _n % 4 == 0 or held.is_empty()
		for c in cloth.chains:
			if not (c.kind in HELD_KINDS):
				continue
			for b in c.bones:
				if publish:
					held[b] = sk.get_bone_pose(b)
				elif held.has(b):
					sk.set_bone_pose(b, held[b])
