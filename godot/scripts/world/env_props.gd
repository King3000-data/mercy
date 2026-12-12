class_name EnvProps
extends RefCounted
## Finished environment props for MERCY (env-assets pass, 11 Dec 2026).
## Meshy image-to-3D from locked-style Codex concept paintings, cleaned in Blender
## (mercy-workfiles/envassets/process.py: real-world scale, origin at the base centre, decimated,
## 1k/2k albedo). Each GLB gets the shared painted prop shader (shaders/env/env_prop.gdshader) so it
## takes the colour-script shadow tint and mood rim like the painted world.
##
##   EnvProps.spawn("church_altar", parent, Vector3(...), yaw_deg)   -> Node3D (or null if missing)
##   EnvProps.dress_church(root)    church furnishings at the real plan (church_level coordinates)
##   EnvProps.dress_town(root, pts) town props at layout points [{name, pos, yaw}]
## Placement tables live here so church_level.gd / slice_level.gd need one call each.

const DIR := "res://assets/env/"
const PROP_SHADER := preload("res://shaders/env/env_prop.gdshader")
const SETS := {"church": "church/", "town": "town/"}

static var _scene_cache := {}
static var _mat_cache := {}

## church_level coordinates: x = nave axis (door 0 -> apse 36), z = -4.3 north wall, y = floor.
## yaw in degrees around +Y; prop fronts face +Z (the gameplay camera) at yaw 0.
const CHURCH := [
	# name, position, yaw, replaces (node names of the primitive stand-ins to hide)
	["church_altar", Vector3(31.0, 0.18, -1.6), -62.0, ["Altar"]],
	["church_stoup", Vector3(3.6, 0.0, -1.6), 0.0, ["Stoup"]],
	["church_bench", Vector3(4.3, 0.0, -3.62), 0.0, ["WallBench"]],
	["church_bench", Vector3(15.0, 0.0, -3.62), 0.0, ["WallBench"]],
	["church_chair", Vector3(33.2, 0.36, -3.1), 20.0, []],   # celebrant's seat (sedilia stand-in), north of the altar
	["church_madonna", Vector3(34.3, 0.36, -3.55), 0.0, []],   # Our Lady on a bracket in the apse, north side
]


static func spawn(prop: String, parent: Node, pos: Vector3, yaw_deg := 0.0, scale := 1.0) -> Node3D:
	var ps := _scene(prop)
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	n.name = prop
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	if scale != 1.0:
		n.scale = Vector3.ONE * scale
	_paint(n, prop)
	parent.add_child(n)
	return n


static func _scene(prop: String) -> PackedScene:
	if _scene_cache.has(prop):
		return _scene_cache[prop]
	var set_dir: String = SETS["church"] if prop.begins_with("church_") else SETS["town"]
	var path := DIR + set_dir + prop + ".glb"
	var ps: PackedScene = load(path) if ResourceLoader.exists(path) else null
	_scene_cache[prop] = ps
	return ps


static func _paint(n: Node, prop: String) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			var key := "%s_%d" % [prop, i]
			if not _mat_cache.has(key):
				var m := ShaderMaterial.new()
				m.shader = PROP_SHADER
				m.resource_name = "envprop_" + prop
				if src is BaseMaterial3D and src.albedo_texture:
					m.set_shader_parameter("albedo_tex", src.albedo_texture)
				else:
					push_warning("EnvProps: %s surface %d has no albedo texture (GLB image failed to import?)" % [prop, i])
				_mat_cache[key] = m
			mi.set_surface_override_material(i, _mat_cache[key])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Place the church furnishings and hide the primitive stand-ins they replace (if present by name).
static func dress_church(root: Node3D) -> Array:
	var out := []
	var hidden := {}
	for row in CHURCH:
		var n := spawn(row[0], root, row[1], row[2])
		if n == null:
			continue
		n.add_to_group("env_props")
		out.append(n)
		for r in row[3]:
			if hidden.has(r):
				continue
			hidden[r] = true
			for old in root.find_children(r, "", true, false):
				if old != n and old.get_parent() != n:
					old.visible = false
	return out


## Hang a prop (church_lamp) from a chain of iron links whose top is at world-local height top_y
## (a beam, bracket ring or vault). The prop's own top is pos.y + its height. Never leave a lamp
## floating: always give the real fixing point.
static func hang(prop: String, parent: Node, pos: Vector3, top_y: float, yaw_deg := 0.0) -> Node3D:
	var n := spawn(prop, parent, pos, yaw_deg)
	if n == null:
		return null
	var h := 0.0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		h = maxf(h, b.end.y)
	var y0 := pos.y + h - 0.01
	var length := top_y - y0
	if length <= 0.02:
		return n
	var link := TorusMesh.new()
	link.inner_radius = 0.006
	link.outer_radius = 0.016
	link.rings = 8
	link.ring_segments = 6
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.12, 0.12)
	iron.roughness = 0.55
	iron.metallic = 0.5
	link.material = iron
	var pitch := 0.026
	var count := int(ceil(length / pitch))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link
	mm.instance_count = count
	for k in count:
		# torus axis is +Y; stand each link up (rotate about X) and alternate 90 degrees about Y
		var b := Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(1.0, 1.0, 1.6))
		if k % 2 == 1:
			b = Basis(Vector3.UP, PI * 0.5) * b
		mm.set_instance_transform(k, Transform3D(b, Vector3(0, h + pitch * (k + 0.5), 0)))
	var chain := MultiMeshInstance3D.new()
	chain.name = "Chain"
	chain.multimesh = mm
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(chain)
	return n


## Town: pts = [{"name": "town_barrel", "pos": Vector3, "yaw": deg}], e.g. from TOWN_DRESS below.
static func dress_town(root: Node3D, pts: Array) -> Array:
	var out := []
	for p in pts:
		var n := spawn(p["name"], root, p["pos"], p.get("yaw", 0.0), p.get("scale", 1.0))
		if n:
			n.add_to_group("env_props")
			out.append(n)
	return out
