class_name Appearance
extends Node
## Slot-owned appearance adapter; ARTIST parts can replace placeholders without changing gameplay.
## Armour meshes must target the same rest skeleton. Socket names form the equipment contract.
const SOCKETS := {"hand_R": "hand_r", "hand_L": "hand_l", "back": "spine_03", "hip_L": "pelvis"}
var visual: CharacterModel
var equipped := {"weapon": "staff", "outfit": "light"}
var surface := {"dirt": 0.15, "blood": 0.0, "wear": 0.2, "fatigue": 0.0, "hardness": 0.0}
var posture := "upright"
var variant := "light"
var sockets := {}
var parts := {}
var revision := ""
var artist_look: Node
var drawn_look: DrawnLook   # DRAW: hand-painted cel look on the same rig (--elias=drawn)

## drawn: -1 = follow the --elias=drawn|model user arg, 0 = 3-D model look, 1 = drawn look.
func setup(model: CharacterModel, drawn := -1) -> void:
	visual = model
	var look_script := load("res://assets/characters/elias/elias_look.gd")
	artist_look = look_script.new()
	# v0.5 (Jared: "cloak sticks out behind him as a rigid plank"): the raised hood mesh carries a
	# 2.1 m liripipe that never moves. Hood down; the drawn look shows its lowered cowl instead.
	# (Bareheaded is also right for a layman inside a church.)
	artist_look.hood = false
	visual.model.add_child(artist_look)
	if drawn == 1 or (drawn == -1 and DrawnLook.enabled()):
		drawn_look = DrawnLook.new()
		drawn_look.name = "DrawnLook"
		visual.model.add_child(drawn_look)
		drawn_look.apply(visual.model)
	for id in SOCKETS:
		var bone := Retarget.find_bone(model.skel, SOCKETS[id])
		if bone < 0:
			continue
		var attachment := BoneAttachment3D.new()
		attachment.name = id
		attachment.bone_name = model.skel.get_bone_name(bone)
		model.skel.add_child(attachment)
		sockets[id] = attachment
	var data: Dictionary = SaveSystem.state.get("progression", {}).get("appearance", {})
	from_dict(data)
	refresh()

static func moral_state(soul: float, reputation: float, turned_back := false) -> Dictionary:
	var darkness := clampf(-soul, 0, 1)
	return {"variant": "penitent" if turned_back else ("dark" if soul < -0.3 else "light"),
		"posture": "bowed" if turned_back else ("hardened" if soul < -0.3 else "upright"),
		"dirt": clampf(0.15 + darkness * 0.6, 0, 1), "blood": darkness * 0.25,
		"wear": clampf(0.2 + absf(reputation) / 200.0, 0, 1),
		"fatigue": clampf(0.15 + darkness * 0.65, 0, 1), "hardness": darkness}

func refresh() -> void:
	var standing := float(StoryState.rep.communities.get("village", 0.0))
	var m := moral_state(StoryState.meter(), standing, StoryState.flag("turned_back"))
	variant = m.variant
	posture = m.posture
	for k in surface:
		surface[k] = m[k]
	if is_instance_valid(artist_look):
		artist_look.morality = StoryState.meter()
		artist_look.penitent = variant == "penitent"
		artist_look.armour = int(equipped.get("armour", 0))
		artist_look.sword_belt = equipped.get("weapon", "staff") == "sword"
		for key in surface:
			artist_look.set(key + "_override", surface[key])
	apply_materials()
	persist()

func _process(_dt: float) -> void:
	var key := str(StoryState.meter()) + str(StoryState.rep.communities.get("village", 0)) + str(StoryState.flag("turned_back"))
	if key != revision:
		revision = key
		refresh()

func equip(slot: String, id: String, asset := "", socket := "hand_R") -> Node3D:
	equipped[slot] = id
	if parts.has(slot) and is_instance_valid(parts[slot]):
		parts[slot].queue_free()
	var part: Node3D
	if asset != "" and ResourceLoader.exists(asset):
		part = (load(asset) as PackedScene).instantiate()
	elif slot == "weapon":
		part = Fx.make_sword() if id == "sword" else Fx.make_staff()
	else:
		# No invented armour geometry: named visibility hook until licensed modular part lands.
		part = Node3D.new()
		part.name = "Placeholder_" + id
	if slot == "weapon" and sockets.has(socket):
		sockets[socket].add_child(part)
		part.position = Vector3(0, 0.08, 0.02)
		part.rotation_degrees = Vector3(90, 0, 0)
	else:
		visual.model.add_child(part)
		for mesh in part.find_children("*", "MeshInstance3D", true, false):
			if mesh.skin:
				mesh.skeleton = mesh.get_path_to(visual.skel)
	parts[slot] = part
	persist()
	return part

func apply_materials() -> void:
	if not is_instance_valid(visual):
		return
	for mesh in visual.meshes:
		var mi := mesh as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat is ShaderMaterial:
				for key in ["dirt", "blood", "wear"]:
					mat.set_shader_parameter(key, surface[key])
		for i in mi.mesh.get_blend_shape_count():
			var key: String = mi.mesh.get_blend_shape_name(i).to_lower()
			if key in ["fatigue", "hardness"]:
				mi.set_blend_shape_value(i, surface[key])
	# ARTIST wrapper hook: palette/material ownership stays with ARTIST.
	if visual.model.has_method("set_moral"):
		visual.model.set_moral("dark" if variant == "dark" else ("bright" if variant == "light" else "neutral"))
	visual.set_meta("idle_posture", posture)
	visual.set_meta("outfit_variant", variant)

func to_dict() -> Dictionary:
	return {"equipped": equipped.duplicate(true), "surface": surface.duplicate(true), "posture": posture, "variant": variant}

func from_dict(data: Dictionary) -> void:
	equipped.merge(data.get("equipped", {}), true)
	surface.merge(data.get("surface", {}), true)
	posture = str(data.get("posture", "upright"))
	variant = str(data.get("variant", "light"))

func persist() -> void:
	if SaveSystem.state.is_empty():
		return
	var p: Dictionary = SaveSystem.state.get("progression", {})
	p["appearance"] = to_dict()
	SaveSystem.state["progression"] = p
