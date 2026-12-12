class_name CharacterModel
extends Node3D
## Swappable character visual: loads a GLB (ARTIST characters or UAL stand-ins), gives it an
## AnimationPlayer with the UAL clip set (retargeted at load for MPFB rigs, native for UAL models),
## and exposes hand sockets for weapons. Gameplay never touches the GLB directly, so ARTIST can
## replace a model file without code changes.

const CLIPS := ["Idle", "Jog_Fwd", "Sprint", "Walk", "Jump", "Jump_Start", "Jump_Land", "Roll", "Sword_Attack", "Sword_Idle",
	"Punch_Jab", "Punch_Cross", "Hit_Chest", "Hit_Head", "Death01", "Crouch_Idle", "Spell_Simple_Shoot", "Interact",
	"Idle_Talking", "Fixing_Kneeling", "Sitting_Idle", "Push", "Spell_Simple_Idle", "PickUp_Table",
	# helper #7: MERCY-authored clips (assets/characters/anims/mercy_anims.glb, see Retarget.EXTRA)
	"Knockdown_Back", "GetUp_Back", "Ride_Idle", "Ride_Charge", "Carried_Over"]

@export var glb_path := ""
var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var current := ""
var hand_r: BoneAttachment3D
var hand_l: BoneAttachment3D
var back: BoneAttachment3D
var hip_l: BoneAttachment3D
var meshes: Array = []
var layer: AnimLayer   # Round 3 procedural breathing/weight/attack arc/hit spring/secondary motion
var foot: FootIK      # v0.2c ground contact: sole tracking, pelvis + two-bone leg IK (after layer)
## demo-gaps 2026-12-11: non-humanoid rigs (the wolf / smoke-dog) keep their own authored clips;
## gameplay clip names are mapped through `alias` ("Jog_Fwd" -> "Gallop").
var alias := {}
var native_rig := false


## Quadrupeds and other non-UAL rigs: native AnimationPlayer, no retarget, no biped foot IK.
func setup_native(path: String, clip_alias: Dictionary) -> CharacterModel:
	glb_path = path
	alias = clip_alias
	native_rig = true
	var ps: PackedScene = load(path)
	model = ps.instantiate()
	add_child(model)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	skel = sks[0] if sks.size() > 0 else null
	meshes = model.find_children("*", "MeshInstance3D", true, false)
	for m in meshes:
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	anim = model.find_child("AnimationPlayer", true, false)
	if anim:
		anim.playback_default_blend_time = 0.15
		for a in anim.get_animation_list():
			if a.begins_with("Idle") or a in ["Walk", "Gallop"]:
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	play("Idle")
	return self


func _clip(n: String) -> String:
	return String(alias.get(n, n))


func setup(path: String, clips: Array = CLIPS) -> CharacterModel:
	glb_path = path
	if model:
		model.queue_free()
	var ps: PackedScene = load(path)
	model = ps.instantiate()
	add_child(model)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	skel = sks[0] if sks.size() > 0 else null
	meshes = model.find_children("*", "MeshInstance3D", true, false)
	for m in meshes:
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# spring-bone cloth (draw-to-fix §3): any GLB with a sibling <name>_cloth.json whose chains exist
	# in the rig gets MercyCloth (it frees itself otherwise). Tests may disable with `no_cloth`.
	var cj := path.get_basename() + "_cloth.json"
	if not has_meta("no_cloth") and get_parent() is Node3D and FileAccess.file_exists(cj):
		for old in get_parent().get_children():
			if old is MercyCloth:
				old.queue_free()
		var cloth := MercyCloth.new()
		cloth.character = get_parent()
		cloth.json_path = cj
		cloth.interior = Game.level != null and Game.level.get_script() != null and Game.level.get_script().get_global_name() == "ChurchLevel"
		get_parent().add_child.call_deferred(cloth)
	# native animations (UAL models) or retargeted library
	var native: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	model.add_child(anim)
	if skel:
		var names := PackedStringArray()
		for c in clips:
			names.append(c)
		var lib := Retarget.library_for(model, skel, names)
		anim.add_animation_library("", lib)
	if native and native != anim:
		native.stop()
	anim.playback_default_blend_time = 0.12
	if skel:
		hand_r = _socket("hand_r", "RightHand")
		hand_l = _socket("hand_l", "LeftHand")
		back = _socket("spine_03", "UpperChest")
		hip_l = _socket("pelvis", "Hips")
	if skel:
		layer = AnimLayer.new()
		layer.name = "AnimLayer"
		skel.add_child(layer)
		layer.setup(skel)
		if not ("nofootik" in OS.get_cmdline_user_args()):   # dev A/B flag for perf measurement only
			foot = FootIK.new()
			foot.name = "FootIK"
			skel.add_child(foot)
			foot.setup(skel)
	play("Idle")
	return self


func _socket(ue: String, _humanoid: String) -> BoneAttachment3D:
	var i := Retarget.find_bone(skel, ue)
	if i < 0:
		return null
	var b := BoneAttachment3D.new()
	b.bone_name = skel.get_bone_name(i)
	skel.add_child(b)
	return b


func has_clip(n: String) -> bool:
	return anim != null and anim.has_animation(_clip(n))


func play(n: String, blend := 0.12, speed := 1.0, restart := false) -> void:
	n = _clip(n)
	if anim == null or not anim.has_animation(n):
		return
	if n == current and not restart and anim.is_playing():
		anim.speed_scale = speed
		return
	current = n
	anim.play(n, blend, 1.0)
	anim.speed_scale = speed
	if restart:
		anim.seek(0.0, true)


## Holds a single frame of a clip (stances), fraction 0..1.
func hold(n: String, frac: float, blend := 0.08) -> void:
	n = _clip(n)
	if anim == null or not anim.has_animation(n):
		return
	if current != n:
		anim.play(n, blend)
		current = n
	anim.seek(frac * anim.get_animation(n).length, true)
	anim.pause()


func set_tint(c: Color, amount: float) -> void:
	for m in meshes:
		var mi := m as MeshInstance3D
		if amount <= 0.0:
			mi.material_overlay = null
			continue
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(c.r, c.g, c.b, amount)
		mi.material_overlay = mat


func set_override(mat: Material) -> void:
	for m in meshes:
		# A full override replaces per-surface overrides, not a second override tier.
		for surface in m.get_surface_override_material_count():
			m.set_surface_override_material(surface, null)
		(m as MeshInstance3D).material_override = mat


## Puts a non-physics character (NPC) on the real collision floor under it (layer 1).
func snap_to_ground(up := 1.0, down := 3.0) -> void:
	if not is_inside_tree():
		return
	var p := global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * down, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position.y = (hit.position as Vector3).y
