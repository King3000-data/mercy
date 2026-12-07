class_name MaterialRoles
extends RefCounted
## Role-to-shader mapper for character GLBs (gothic painted finish).
## ARTIST names material slots by role prefix: skin_, hair_, cape_, cloth_, leather_, metal_
## (godot/docs/art-pipeline.md). Unprefixed materials (the interim UAL models) are guessed from
## keywords. The source StandardMaterial3D's albedo colour/texture, normal map and roughness are
## carried into the ShaderMaterial so the painted finish sits on top of the authored PBR data.

const ROLES := ["skin", "hair", "cape", "cloth", "leather", "metal"]
const SHADERS := {
	"skin": preload("res://shaders/skin.gdshader"),
	"hair": preload("res://shaders/hair.gdshader"),
	"cape": preload("res://shaders/cape.gdshader"),
	"cloth": preload("res://shaders/cloth.gdshader"),
	"leather": preload("res://shaders/leather.gdshader"),
	"metal": preload("res://shaders/metal.gdshader"),
}
## keyword -> role for unprefixed names (checked in order)
const GUESS := [
	["skin", "skin"], ["face", "skin"], ["head", "skin"], ["body", "skin"], ["arms", "skin"], ["hand", "skin"],
	["eyebrow", "hair"], ["brow", "hair"], ["hair", "hair"], ["beard", "hair"],
	["cape", "cape"], ["cloak", "cape"], ["mantle", "cape"], ["hood", "cape"],
	["leather", "leather"], ["belt", "leather"], ["boot", "leather"], ["feet", "leather"], ["shoe", "leather"], ["bracer", "leather"], ["strap", "leather"],
	["metal", "metal"], ["iron", "metal"], ["steel", "metal"], ["sword", "metal"], ["blade", "metal"], ["mail", "metal"], ["pauldron", "metal"], ["buckle", "metal"],
	["cloth", "cloth"], ["tunic", "cloth"], ["shirt", "cloth"], ["legs", "cloth"], ["pants", "cloth"], ["dress", "cloth"], ["wool", "cloth"],
]

static var _cache := {} # source material -> ShaderMaterial (shared across instances)


static func role_for(material_name: String, mesh_name: String = "") -> String:
	var n := material_name.to_lower()
	for r in ROLES:
		if n.begins_with(r + "_") or n == r:
			return r
	for pair in GUESS:
		if n.contains(pair[0]):
			return pair[1]
	var m := mesh_name.to_lower()
	for pair in GUESS:
		if m.contains(pair[0]):
			return pair[1]
	return "cloth"


## Replaces every surface material under `root` with its role shader. Returns {role: count}.
static func apply(root: Node, enabled := true) -> Dictionary:
	var stats := {}
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_i := mi as MeshInstance3D
		if mesh_i.mesh == null:
			continue
		for s in mesh_i.mesh.get_surface_count():
			var src: Material = mesh_i.get_surface_override_material(s)
			if src == null:
				src = mesh_i.mesh.surface_get_material(s)
			if not enabled:
				mesh_i.set_surface_override_material(s, null)
				continue
			if src is ShaderMaterial and src.get_meta("mercy_role", "") != "":
				continue
			if src and (src.resource_name.begins_with("hair_") or src.resource_name.ends_with("_eyes")):
				continue # preserve imported alpha-scissor lashes, brows and eye textures
			var role := role_for(src.resource_name if src else "", mesh_i.name)
			mesh_i.set_surface_override_material(s, MaterialRoles.convert(src, role))
			stats[role] = int(stats.get(role, 0)) + 1
	return stats


static func convert(src: Material, role: String) -> ShaderMaterial:
	var key := [src, role]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = SHADERS[role]
	m.set_meta("mercy_role", role)
	m.resource_name = "%s(%s)" % [role, src.resource_name if src else "none"]
	if src is BaseMaterial3D:
		var b := src as BaseMaterial3D
		m.set_shader_parameter("albedo_color", b.albedo_color)
		if b.albedo_texture:
			m.set_shader_parameter("albedo_tex", b.albedo_texture)
			m.set_shader_parameter("use_albedo_tex", true)
		if b.normal_enabled and b.normal_texture:
			m.set_shader_parameter("normal_tex", b.normal_texture)
			m.set_shader_parameter("use_normal_tex", true)
			m.set_shader_parameter("normal_depth", b.normal_scale)
		m.set_shader_parameter("roughness", b.roughness)
	_cache[key] = m
	return m
