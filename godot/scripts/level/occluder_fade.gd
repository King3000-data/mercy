class_name OccluderFade
extends Node
## Camera remains at its designed distance. Only intervening obstacles become 12% opaque using
## smooth transparency. Floor/terrain/street meshes are never included.
## MultiMesh chunks use the same hash mode; all gameplay targets, not just Elias, are considered.
var camera: Camera3D
var level: Node3D
var entries: Array = []
var tick := 0.0
var target_count := 0
const OPAQUE = preload("res://shaders/style/painted_world.gdshader")
const FADE = preload("res://shaders/style/painted_world_fade.gdshader")

func setup(lvl: Node3D, cam: Camera3D, environment: Node3D) -> void:
	level = lvl
	camera = cam
	for n in environment.find_children("*", "GeometryInstance3D", true, false):
		if not (n is MeshInstance3D or n is MultiMeshInstance3D):
			continue
		if not n.is_visible_in_tree():
			continue   # Round 2: corridor cut-away buildings never fade and never count as blockers
		var path := str(n.get_path()).to_lower()
		if path.contains("painteddressing"):
			continue   # dressing is placed outside the view corridor by construction
		if _dressed(n):
			continue   # v0.3: a dressed house must not fade away from under its (opaque) eave and openings
		if path.contains("terrain") or path.contains("street") or path.contains("field") or path.contains("ground") or path.contains("backdrop") or path.contains("piazza") or str(n.name) in ["grass", "flowers", "verge_stone"] or str(n.name).begins_with("lip_") or path.contains("foregroundlip"):
			continue
		var mesh: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh
		if mesh == null:
			continue
		n.add_to_group("occluder_fadeable")
		entries.append({"node": n, "box": n.global_transform * n.get_aabb(), "alpha": 1.0, "target": 1.0, "mats": [], "mesh": mesh})

static func _dressed(n: Node) -> bool:
	while n != null:
		if n.has_meta("style_dressed"):
			return true
		n = n.get_parent()
	return false


func targets() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not is_instance_valid(level) or not is_instance_valid(level.player):
		return out
	out.append(level.player.center())
	out.append(level.player.global_position + Vector3.UP * 0.2)
	var nodes: Array = level.enemies.duplicate()
	for group in ["history_collectible", "gameplay_visible", "interactable", "hazard", "pickup"]:
		nodes.append_array(get_tree().get_nodes_in_group(group))
	for n in nodes:
		if not is_instance_valid(n) or not n is Node3D:
			continue
		var p: Vector3 = n.center() if n.has_method("center") else n.global_position + Vector3.UP * 0.5
		if camera.global_position.distance_to(p) < 38.0 and camera.is_position_in_frustum(p):
			out.append(p)
	return out

func _process(delta: float) -> void:
	if camera == null:
		return
	tick -= delta
	if tick <= 0:
		tick = 0.08
		var points := targets()
		target_count = points.size()
		for e in entries:
			e.target = 1.0
			for p in points:
				# Broad phase includes roofs/edges, so telegraphs are never narrowly missed by one ray.
				if e.box.grow(0.35).intersects_segment(camera.global_position, p) != null:
					e.target = 0.0   # Round 3: screen-door cut-away (BC-style), no dotted veil
					break
	for e in entries:
		if is_equal_approx(e.alpha, e.target):
			continue
		if e.mats.is_empty():
			_make_local_materials(e)
		e.alpha = move_toward(e.alpha, e.target, delta * (9.0 if e.target < e.alpha else 2.0))
		for m in e.mats:
			if m is ShaderMaterial:
				m.set_shader_parameter("fade_alpha", e.alpha)
				# Back to the opaque shader once fully restored: no lingering sorted transparency.
				m.shader = OPAQUE if e.alpha >= 0.999 else FADE
			else:
				m.albedo_color.a = e.alpha * float(m.get_meta("base_alpha", 1.0))
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if e.alpha < 0.999 else int(m.get_meta("base_transparency", BaseMaterial3D.TRANSPARENCY_DISABLED))
		# Fully cut away: draw shadows only (keeps the cast shadow on the lane, skips shading a
		# half-screen of discarded fragments).
		var gi: GeometryInstance3D = e.node
		if e.alpha <= 0.001:
			if not e.has("cast"):
				e["cast"] = gi.cast_shadow
			if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			else:
				gi.visible = false
		elif e.has("cast"):
			gi.cast_shadow = e["cast"]
			gi.visible = true
			e.erase("cast")

func _make_local_materials(e: Dictionary) -> void:
	var n: GeometryInstance3D = e.node
	if n is MultiMeshInstance3D:
		n.multimesh = n.multimesh.duplicate()
		n.multimesh.mesh = n.multimesh.mesh.duplicate()
	for i in e.mesh.get_surface_count():
		var original: Material = n.get_active_material(i) if n is MeshInstance3D else n.multimesh.mesh.surface_get_material(i)
		var m: Material
		if original is ShaderMaterial and original.get_meta("style_painted", false):
			m = original.duplicate()
			# Opaque painted shader by default; the alpha variant only while this occluder fades.
			(m as ShaderMaterial).shader = preload("res://shaders/style/painted_world_fade.gdshader")
		elif original is BaseMaterial3D:
			m = original.duplicate()
			m.set_meta("base_transparency", original.transparency)
			m.set_meta("base_alpha", original.albedo_color.a)
		else:
			continue
		if n is MeshInstance3D:
			n.set_surface_override_material(i, m)
		else:
			n.multimesh.mesh.surface_set_material(i, m)
		e.mats.append(m)

func opaque_blockers_for(p: Vector3) -> int:
	var count := 0
	for e in entries:
		if e.box.intersects_segment(camera.global_position, p) != null and e.alpha > 0.25:
			count += 1
	return count
