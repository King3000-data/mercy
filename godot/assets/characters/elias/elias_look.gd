class_name EliasLook
extends Node
## Drives Elias's look from equipment + moral state. Add as a child of an instantiated
## res://assets/characters/elias/elias_modular.glb (or set `character` to it) and change the properties;
## everything updates live. Pure GDScript, no platform code.
##
##   var elias := preload("res://assets/characters/elias/elias_modular.glb").instantiate()
##   var look := EliasLook.new(); elias.add_child(look)
##   look.armour = EliasLook.Armour.MAIL; look.morality = -0.6
##   look.attach_weapon(sword_scene.instantiate(), "hand_R")

enum Armour { NONE, GAMBESON, MAIL }
enum Over { NONE, CLOAK, SURCOAT }

@export var character: Node3D
# --- equipment
@export var armour: Armour = Armour.NONE: set = _set_armour
@export var coif := false: set = _set_coif
@export var over: Over = Over.CLOAK: set = _set_over
@export var hood := true: set = _set_hood
@export var gloves := false: set = _set_gloves
@export var boots := false: set = _set_boots
@export var sword_belt := false: set = _set_sword_belt   # belt + scabbard + purse
# --- moral state
## -1 = dark path (feared, cruel), 0 = neutral, +1 = light path (merciful, devout)
@export_range(-1.0, 1.0) var morality := 0.3: set = _set_morality
## redeemed / penitent: sackcloth tunic, ash cross, scars kept. Overrides clothing.
@export var penitent := false: set = _set_penitent
## scars earned in the story (0..1); kept through every state once earned
@export_range(0.0, 1.0) var scars := 0.0: set = _set_scars
# --- direct overrides the game may drive (negative = derive from morality)
@export_range(-1.0, 1.0) var dirt_override := -1.0:
	set(v): dirt_override = v; refresh()
@export_range(-1.0, 1.0) var blood_override := -1.0:
	set(v): blood_override = v; refresh()
@export_range(-1.0, 1.0) var wear_override := -1.0:
	set(v): wear_override = v; refresh()
@export_range(-1.0, 1.0) var fatigue_override := -1.0:
	set(v): fatigue_override = v; refresh()
@export_range(-1.0, 1.0) var hardness_override := -1.0:
	set(v): hardness_override = v; refresh()

const CLOTH_SHADER := preload("res://assets/characters/shaders/mercy_cloth_state.gdshader")
const SOCKETS_JSON := "res://assets/characters/elias/elias_sockets.json"
const SKIN_SHADER := preload("res://assets/characters/shaders/mercy_skin_state.gdshader")

var _meshes := {}          # short name ("mail") -> MeshInstance3D
var _cloth_mats: Array[ShaderMaterial] = []
var _skin_mats: Array[ShaderMaterial] = []
var _morph_meshes: Array[MeshInstance3D] = []
var _sockets := {}         # "hand_R" -> Node3D
var _posture: MercyPosture
var _ready_done := false

func _ready() -> void:
	_ensure()
	refresh()

func _ensure() -> void:
	if _ready_done:
		return
	if character == null:
		character = get_parent() as Node3D
	if character == null:
		return
	_scan()
	_ready_done = true

func _scan() -> void:
	for mi in character.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("elias_"):
			n = n.substr(6)
		_meshes[n] = mi
		_convert_materials(mi)
		if mi.mesh and mi.mesh.get_blend_shape_count() > 0:
			_morph_meshes.append(mi)
	var sk: Skeleton3D = character.find_child("GeneralSkeleton", true, false)
	if sk == null:
		var all := character.find_children("*", "Skeleton3D", true, false)
		sk = all.front() if all.size() > 0 else null
	if sk:
		_build_sockets(sk)
	if sk:
		_posture = MercyPosture.new()
		_posture.name = "MercyPosture"
		sk.add_child(_posture)

## Sockets come from elias_sockets.json (rest pose, character space, Godot axes) and are rebuilt as
## BoneAttachment3D + offset child, so they stay correct whatever the importer's rest fixer does to bone axes.
func _build_sockets(sk: Skeleton3D) -> void:
	var f := FileAccess.open(SOCKETS_JSON, FileAccess.READ)
	if f == null:
		push_warning("EliasLook: missing " + SOCKETS_JSON)
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	# character root -> skeleton space, at rest
	var char_to_sk := Transform3D.IDENTITY
	var n: Node = sk
	var chain := []
	while n != null and n != character:
		if n is Node3D:
			chain.push_front((n as Node3D).transform)
		n = n.get_parent()
	for t in chain:
		char_to_sk = char_to_sk * t
	for key in data:
		var d: Dictionary = data[key]
		var bi := sk.find_bone(d["bone"])
		if bi < 0:
			bi = sk.find_bone(d["source_bone"])
		if bi < 0:
			push_warning("EliasLook: socket bone not found " + str(d["bone"]))
			continue
		var b: Array = d["basis"]
		var o: Array = d["origin"]
		var t_char := Transform3D(Basis(Vector3(b[0][0], b[0][1], b[0][2]), Vector3(b[1][0], b[1][1], b[1][2]),
				Vector3(b[2][0], b[2][1], b[2][2])), Vector3(o[0], o[1], o[2]))
		var t_sk := char_to_sk.affine_inverse() * t_char
		var att := BoneAttachment3D.new()
		att.name = "socket_att_" + key
		sk.add_child(att)
		att.bone_idx = bi
		var off := Node3D.new()
		off.name = "socket_" + key
		off.transform = sk.get_bone_global_rest(bi).affine_inverse() * t_sk
		att.add_child(off)
		_sockets[key] = off

func _convert_materials(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
		if src == null:
			continue
		var role := src.resource_name.get_slice("_", 0)
		if role == "hair" or src.resource_name.ends_with("_eyes"):
			continue  # keep imported alpha-scissor materials
		var sm := ShaderMaterial.new()
		sm.resource_name = src.resource_name + "_state"
		if role == "skin":
			sm.shader = SKIN_SHADER
			_skin_mats.append(sm)
		else:
			sm.shader = CLOTH_SHADER
			sm.set_shader_parameter("metallic", src.metallic)
			sm.set_shader_parameter("tear_enabled", 1.0 if role in ["cloth", "cape"] else 0.0)
			_cloth_mats.append(sm)
		sm.set_shader_parameter("albedo_tex", src.albedo_texture)
		sm.set_shader_parameter("roughness", src.roughness)
		if src.normal_enabled and src.normal_texture:
			sm.set_shader_parameter("normal_tex", src.normal_texture)
			sm.set_shader_parameter("has_normal", true)
		if role != "skin" and src.roughness_texture:
			sm.set_shader_parameter("rough_tex", src.roughness_texture)
			sm.set_shader_parameter("has_rough", true)
		if mi.name == "tomas_tunic":
			# Re-fitted garment uses different UVs: never sample the old cutout atlas.
			var white := Image.create(1,1,false,Image.FORMAT_RGBA8)
			white.fill(Color.WHITE)
			sm.set_shader_parameter("albedo_tex",ImageTexture.create_from_image(white))
			sm.set_shader_parameter("dye",Color("826349"))
			sm.set_shader_parameter("has_normal",false)
			sm.set_shader_parameter("has_rough",false)
		# Screen-space depth ink handles contours without extra skinned next-pass RIDs.
		mi.set_surface_override_material(i, sm)

# ---------------------------------------------------------------- weapons
## socket: "hand_R", "hand_L", "back", "hip_L". Returns the attached node.
func attach_weapon(item: Node3D, socket: String) -> Node3D:
	_ensure()
	var s: Node3D = _sockets.get(socket)
	if s == null:
		push_warning("EliasLook: no socket " + socket)
		return null
	if item.get_parent():
		item.get_parent().remove_child(item)
	s.add_child(item)
	item.transform = Transform3D.IDENTITY
	return item

func clear_socket(socket: String) -> void:
	var s: Node3D = _sockets.get(socket)
	if s:
		for c in s.get_children():
			c.queue_free()

func get_socket(socket: String) -> Node3D:
	_ensure()
	return _sockets.get(socket)

# ---------------------------------------------------------------- state -> look
func _show(names: Array, on: bool) -> void:
	for n in names:
		var mi: MeshInstance3D = _meshes.get(n)
		if mi:
			mi.visible = on

func refresh() -> void:
	if not is_inside_tree():
		return
	_ensure()
	if not _ready_done:
		return
	var light := clampf(morality, 0.0, 1.0)
	var dark := clampf(-morality, 0.0, 1.0)
	var pen := penitent
	# clothing layers. Rule: a layer that is fully covered by the one above it is HIDDEN, never just
	# offset, so nothing underneath can poke through in extreme poses.
	var a := armour if not pen else Armour.NONE
	var o := over if not pen else Over.NONE
	var armoured := a != Armour.NONE
	_show(["shirt", "belt"], not pen and not armoured)   # the aketon replaces the shirt and tunic
	_show(["hose", "garter_l", "garter_r"], not pen)
	_show(["penitent_tunic", "penitent_skirt", "penitent_cord"], pen)
	# pre-culled variants: the copy with faces removed under the layer above is shown instead
	var sc := o == Over.SURCOAT
	var mailed := a == Armour.MAIL
	for g in ["gambeson", "gambeson_skirt"]:
		_show([g], armoured and not mailed and not sc)
		_show([g + "_surcoated"], armoured and not mailed and sc)
		_show([g + "_mailed"], mailed)
	for m in ["mail", "mail_skirt"]:
		_show([m], mailed and not sc)
		_show([m + "_surcoated"], mailed and sc)
	for t in ["tunic", "tunic_skirt"]:
		_show([t], not pen and not armoured and not sc)
		_show([t + "_surcoated"], not pen and not armoured and sc)
	_show(["coif"], coif and not pen)
	_show(["cloak"], o == Over.CLOAK and not armoured)
	_show(["cloak_armoured"], o == Over.CLOAK and armoured)
	_show(["hood"], o == Over.CLOAK and not armoured and hood and not coif)
	_show(["surcoat", "surcoat_skirt", "surcoat_cross"], o == Over.SURCOAT)
	_show(["gloves"], gloves and not pen)
	_show(["boots"], boots and not pen)
	_show(["shoes"], not boots or pen)
	var sb := sword_belt and not pen
	_show(["swordbelt_tunic"], sb and not armoured and o != Over.SURCOAT)
	_show(["swordbelt_armour"], sb and (armoured or o == Over.SURCOAT))
	_show(["scabbard", "purse"], sb)
	# pilgrim tokens: badge on the cloak hat-brim area, scrip, paternoster - the tended, devout look
	_show(["badge"], o == Over.CLOAK and not armoured and dark < 0.35)
	_show(["cross"], not pen and not armoured and o != Over.SURCOAT and dark < 0.6)  # vow cross on the tunic
	_show(["satchel", "satchel_strap"], not pen and not armoured and o != Over.SURCOAT and dark < 0.5)
	_show(["paternoster"], (light > 0.15 or pen) and not sb)
	# hair: tended vs unkempt, stubble on the dark path; the coif hides scalp hair
	var unkempt := dark > 0.4
	_show(["hair"], not coif and not unkempt)
	_show(["hair_unkempt"], not coif and unkempt)
	_show(["stubble"], dark > 0.3 or pen)
	# numbers
	var dirt := 0.12 + 0.55 * dark - 0.1 * light
	var blood := 0.0 if pen else maxf(0.0, dark - 0.25) * 0.9
	var wear := 0.15 + 0.6 * dark
	var fatigue := 0.15 + 0.5 * dark
	var hardness := 0.85 * dark
	if pen:
		dirt = 0.25; wear = 0.45; fatigue = 0.4; hardness = 0.0
	if dirt_override >= 0.0: dirt = dirt_override
	if blood_override >= 0.0: blood = blood_override
	if wear_override >= 0.0: wear = wear_override
	if fatigue_override >= 0.0: fatigue = fatigue_override
	if hardness_override >= 0.0: hardness = hardness_override
	for m in _cloth_mats:
		m.set_shader_parameter("dirt", clampf(dirt, 0.0, 1.0))
		m.set_shader_parameter("blood", clampf(blood, 0.0, 1.0))
		m.set_shader_parameter("wear", clampf(wear, 0.0, 1.0))
	for m in _skin_mats:
		m.set_shader_parameter("dirt", clampf(dirt * 0.7, 0.0, 1.0))
		m.set_shader_parameter("blood", clampf(blood * 0.6, 0.0, 1.0))
		m.set_shader_parameter("eye_shadow", clampf(0.1 + 0.8 * dark + (0.3 if pen else 0.0), 0.0, 1.0))
		m.set_shader_parameter("stubble_shadow", clampf(dark * 1.2 + (0.6 if pen else 0.0), 0.0, 1.0))
		m.set_shader_parameter("pallor", clampf(0.4 * dark + (0.2 if pen else 0.0), 0.0, 1.0))
		m.set_shader_parameter("ash", 1.0 if pen else 0.0)
		m.set_shader_parameter("scars", scars)
	for mi in _morph_meshes:
		_set_morph(mi, "fatigue", fatigue)
		_set_morph(mi, "hardness", hardness)
	if _posture:
		_posture.hardness = clampf(dark, 0.0, 1.0)
		_posture.weariness = 0.5 if pen else 0.0

func _set_morph(mi: MeshInstance3D, n: String, v: float) -> void:
	var i := mi.find_blend_shape_by_name(n)
	if i >= 0:
		mi.set_blend_shape_value(i, clampf(v, 0.0, 1.0))

func _set_armour(v): armour = v; refresh()
func _set_coif(v): coif = v; refresh()
func _set_over(v): over = v; refresh()
func _set_hood(v): hood = v; refresh()
func _set_gloves(v): gloves = v; refresh()
func _set_boots(v): boots = v; refresh()
func _set_sword_belt(v): sword_belt = v; refresh()
func _set_morality(v): morality = v; refresh()
func _set_penitent(v): penitent = v; refresh()
func _set_scars(v): scars = v; refresh()
