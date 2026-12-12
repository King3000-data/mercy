extends Node
## Dev: station capture. `stations shots=<dir> [at=12,60,100,160,205] [mood=<name>]` warps Elias to
## each rail position, lets lights/moods settle, saves slice_st_<u>.png, quits. Used for
## perspective-vs-ortho and mood lookdev comparisons. Never active in normal play.

var level


func _ready() -> void:
	level = get_parent()
	await get_tree().create_timer(1.5).timeout
	var dir: String = level.args.get("shots", "user://stations/")
	DirAccess.make_dir_recursive_absolute(dir if dir.contains(":") else ProjectSettings.globalize_path(dir))
	var at := String(level.args.get("at", "12,60,100,160,205")).split(",")
	# quality=0..3: run the stations on that Settings preset (not saved)
	if level.args.has("quality"):
		Settings.set_quality(int(level.args["quality"]), false)
		Settings.apply_environment(level.world_env.environment)
		level.world_env.environment.volumetric_fog_enabled = false
		Settings.apply_light(level.key_light)
		print("QUALITY ", Settings.preset().name)
	if level.args.has("fps"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# encounters clamp the player to their arena; skip them unless the fights are wanted (fights=1)
	if not level.args.has("fights"):
		for enc in level.ENCOUNTERS:
			StoryState.set_flag("enc_" + enc.id)
	for s in at:
		var u := float(s)
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		var p = level.player
		p.set_cutscene(false)
		p.u = u
		p.y = level.ground_at(u, 0.0, 0.0)
		p.vy = 0.0
		p._place()   # Actor re-derives u from global_position every step: move the body too
		p.reset_physics_interpolation()
		level.cam_u = u
		level.cam_y = p.y
		level.busy = false
		if level.args.has("mood") and level.mood:
			level.mood.set_layer("beat", String(level.args["mood"]), 0.01)
		_toggle(String(level.args.get("toggle", "")))
		await get_tree().create_timer(2.0).timeout
		if level.dialogue and level.dialogue.has_method("close"):
			level.dialogue.close()
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path: String = dir.path_join("slice_st_%03d.png" % int(u))
		img.save_png(path)
		print("STATION ", u, " -> ", path, " mood=", level.mood.current if level.mood else "", " proj=", level.cam.projection, " size=", level.cam.size, " fov=", level.cam.fov, " voff=", level.cam.v_offset, " pdist=", level.cam.global_position.distance_to(level.player.global_position))
		# seq=N: N more frames 1 s apart at this station (cloud / smoke motion checks)
		for k in int(level.args.get("seq", "0")):
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("slice_st_%03d_t%02d.png" % [int(u), k + 1]))
		# pick=x:y;x:y (1920x1080 viewport px): list the geometry under those screen points
		if level.args.has("pick"):
			_pick(String(level.args["pick"]))
		# fps=1: frame times with the raid fires running, then with every fire hidden (same view)
		if level.args.has("fps"):
			# helper #5: fpsrep=N repeats the fire measurement (single 3 s runs vary +-3 fps)
			for rep in maxi(0, int(level.args.get("fpsrep", "1")) - 1):
				var r := await _measure(3.0)
				print("FPSREP u=%d q=%s fire: avg=%.1f p95ms=%.1f gpu=%.1f" % [int(u), Settings.preset().name, r[0], r[1], r[3]])
			var a := await _measure(3.0)
			_set_fires(false)
			await get_tree().create_timer(0.5).timeout
			var b := await _measure(3.0)
			_set_fires(true)
			print("FPS u=%d q=%s fire: avg=%.1f p95ms=%.1f cpu=%.1f gpu=%.1f | nofire: avg=%.1f p95ms=%.1f cpu=%.1f gpu=%.1f" % [int(u), Settings.preset().name, a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3]])
		# perf=1: GPU cost breakdown -- hide one category at a time at this view, measure, restore
		if level.args.has("perf"):
			await _perf_breakdown(int(u))
		# banish=1: a smoke hound beside Elias, then the banish burn-away captured at 4 times
		if level.args.has("banish"):
			var h := Enemy.new()
			level.add_child(h)
			h.setup_enemy(level, "hound", p.u + 2.6)
			h.set_physics_process(false)
			for mm in h.visual.meshes:
				print("BANISH mesh ", mm.name, " override=", mm.material_override, " overlay=", mm.material_overlay, " beast_mat=", h.beast_mat, " scale=", h.visual.scale)
			await get_tree().create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("banish_%03d_0.png" % int(u)))
			h.banish()
			var last := 0.0
			for k in [0.15, 0.45, 0.8, 1.3]:
				await get_tree().create_timer(k - last).timeout
				last = k
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(dir.path_join("banish_%03d_%d.png" % [int(u), int(k * 100)]))
				if is_instance_valid(h) and h.beast_mat:
					print("BANISH t=%.2f dissolve=%s" % [k, h.beast_mat.get_shader_parameter("dissolve")])
	print("STATIONS done")
	get_tree().quit()


func _set_fires(on: bool) -> void:
	var t: Node = level.get_node_or_null("FireCull")
	if t:
		if on:
			t.start()
		else:
			t.stop()
	for ch in level.get_children():
		if str(ch.name).begins_with("RaidFire"):
			ch.visible = on
	if on and level.has_method("_cull_fires"):
		level._cull_fires()


func _pick(spec: String) -> void:
	var cam := get_viewport().get_camera_3d()
	for pt in spec.split(";", false):
		var xy := pt.split(":")
		var sp := Vector2(float(xy[0]), float(xy[1]))
		var o := cam.project_ray_origin(sp)
		var d := cam.project_ray_normal(sp)
		var hits: Array = []
		for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			if not n.is_visible_in_tree():
				continue
			var bb: AABB = n.global_transform * n.get_aabb()
			if bb.size.length() > 300.0:
				continue
			var hit = bb.intersects_segment(o, o + d * 90.0)
			if hit != null:
				hits.append([o.distance_to(hit), n])
		hits.sort_custom(func(a, b): return a[0] < b[0])
		for k in mini(hits.size(), 8):
			var n: GeometryInstance3D = hits[k][1]
			var mesh_name := ""
			if n is MeshInstance3D and n.mesh:
				mesh_name = n.mesh.resource_path.get_file() + "/" + n.mesh.resource_name
			elif n is MultiMeshInstance3D and n.multimesh:
				mesh_name = "key=%s mm=%s n=%d" % [n.get_meta("key", "?"), n.multimesh.mesh.resource_name if n.multimesh.mesh else "", n.multimesh.instance_count]
				# nearest instance to the ray (which piece of the batch is it)
				var best := 1e9
				var bp := Vector3.ZERO
				for i in n.multimesh.instance_count:
					var ip: Vector3 = n.global_transform * n.multimesh.get_instance_transform(i).origin
					var dd := (ip - o).cross(d).length()
					if dd < best:
						best = dd
						bp = ip
				mesh_name += " nearest_inst=%s off_ray=%.2f" % [bp, best]
			print("PICK %s d=%.1f %s %s size=%s mesh=%s" % [pt, hits[k][0], n.get_class(), n.get_path(), (n.global_transform * n.get_aabb()).size, mesh_name])
		# helper #5: triangle-exact hit (AABB picks list every big batch first)
		var best_t := 1e9
		var best_s := ""
		for h in hits:
			var n: GeometryInstance3D = h[1]
			var xfs: Array = []
			var mesh: Mesh = null
			if n is MeshInstance3D and n.mesh:
				mesh = n.mesh
				xfs.append(n.global_transform)
			elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
				mesh = n.multimesh.mesh
				var mab := mesh.get_aabb()
				for i in n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count:
					var xf: Transform3D = n.global_transform * n.multimesh.get_instance_transform(i)
					if (xf * mab).intersects_segment(o, o + d * 90.0) != null:
						xfs.append(xf)
			if mesh == null or n.get_path().get_concatenated_names().contains("DepthNormalInk"):
				continue
			var faces := mesh.get_faces()
			for xf in xfs:
				var inv: Transform3D = xf.affine_inverse()
				var lo: Vector3 = inv * o
				var ld: Vector3 = (inv.basis * d).normalized()
				for f in range(0, faces.size(), 3):
					var r = Geometry3D.ray_intersects_triangle(lo, ld, faces[f], faces[f + 1], faces[f + 2])
					if r != null:
						var t := o.distance_to(xf * (r as Vector3))
						if t < best_t:
							best_t = t
							var mat_s := ""
							if n is MeshInstance3D and n.mesh:
								var mo: Material = n.material_override if n.material_override else n.get_active_material(0)
								mat_s = str(mo.resource_path if mo else "") + (" shader=" + str((mo as ShaderMaterial).shader.resource_path) if mo is ShaderMaterial and (mo as ShaderMaterial).shader else "")
							best_s = "%s %s inst_origin=%s mesh=%s/%s mat=%s" % [n.get_class(), n.get_path(), xf.origin, mesh.resource_path.get_file(), mesh.resource_name, mat_s]
		print("PICKX %s d=%.2f %s" % [pt, best_t, best_s])

## [avg fps, p95 frame ms, avg cpu ms, avg gpu ms] over `secs`
func _perf_breakdown(u: int) -> void:
	var root := get_tree().root
	var vp := get_viewport()
	print("PERF u=%d viewport=%s scale=%.2f window=%s" % [u, vp.get_visible_rect().size, vp.scaling_3d_scale, DisplayServer.window_get_size()])
	var base := await _measure(2.5)
	print("PERF u=%d base gpu=%.1f fps=%.1f" % [u, base[3], base[0]])
	var cats := {
		"particles": func(n): return n is GPUParticles3D or n is CPUParticles3D,
		"omni": func(n): return n is OmniLight3D or n is SpotLight3D,
		"backdrop": func(n): return String(n.name).begins_with("PaintedBackdrop") or String(n.name).begins_with("Vista"),
		"multimesh": func(n): return n is MultiMeshInstance3D,
		"transparent_cards": func(n): return n is MeshInstance3D and n.material_override is ShaderMaterial and String((n.material_override as ShaderMaterial).shader.resource_path).contains("foliage"),
		"actors": func(n): return n is CharacterBody3D or n.get_class() == "Actor" or String(n.name) in ["Player", "Elias"],
		"ink_post": func(n): return String(n.name) == "DepthNormalInk",
		"sun": func(n): return n is DirectionalLight3D,
		"grass_mm": func(n): return n is MultiMeshInstance3D and String(n.name).to_lower().contains("grass"),
		"smoke": func(n): return (n is GPUParticles3D or n is CPUParticles3D) and String(n.name).to_lower().contains("smoke"),
	}
	for c in cats:
		var f: Callable = cats[c]
		var hidden: Array = []
		for n in root.find_children("*", "Node3D", true, false):
			if n.visible and f.call(n):
				n.visible = false
				hidden.append(n)
		await get_tree().create_timer(0.3).timeout
		var m := await _measure(2.0)
		for n in hidden:
			if is_instance_valid(n):
				n.visible = true
		print("PERF u=%d -%s (%d nodes) gpu=%.1f (saves %.1f ms) fps=%.1f" % [u, c, hidden.size(), m[3], base[3] - m[3], m[0]])
	var env: Environment = level.world_env.environment
	for prop in ["fog_enabled", "glow_enabled", "ssao_enabled", "volumetric_fog_enabled"]:
		var was = env.get(prop)
		if not was:
			continue
		env.set(prop, false)
		await get_tree().create_timer(0.3).timeout
		var m := await _measure(2.0)
		env.set(prop, was)
		print("PERF u=%d -%s gpu=%.1f (saves %.1f ms) fps=%.1f" % [u, prop, m[3], base[3] - m[3], m[0]])
	var was_aa := vp.screen_space_aa
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	await get_tree().create_timer(0.3).timeout
	var maa := await _measure(2.0)
	print("PERF u=%d -screen_aa gpu=%.1f (saves %.1f ms) fps=%.1f" % [u, maa[3], base[3] - maa[3], maa[0]])
	vp.screen_space_aa = was_aa
	var was_s := vp.scaling_3d_scale
	vp.scaling_3d_scale = 0.5
	await get_tree().create_timer(0.3).timeout
	var ms := await _measure(2.0)
	vp.scaling_3d_scale = was_s
	print("PERF u=%d scale0.5 gpu=%.1f (saves %.1f ms) fps=%.1f" % [u, ms[3], base[3] - ms[3], ms[0]])
	# what fills the frame: count visible instances by class/shader
	var counts := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var k: String = n.get_class()
		if n is MeshInstance3D and n.material_override is ShaderMaterial and (n.material_override as ShaderMaterial).shader:
			k += ":" + String((n.material_override as ShaderMaterial).shader.resource_path).get_file()
		counts[k] = counts.get(k, 0) + 1
	print("PERF u=%d instances %s" % [u, counts])


func _measure(secs: float) -> Array:
	var ft: Array = []
	var cpu := 0.0
	var gpu := 0.0
	var vp := get_viewport().get_viewport_rid()
	var t0 := Time.get_ticks_usec()
	var prev := t0
	while Time.get_ticks_usec() - t0 < int(secs * 1e6):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		ft.append((now - prev) / 1000.0)
		prev = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	ft.sort()
	var n := ft.size()
	var tot := 0.0
	for x in ft:
		tot += x
	return [n / (tot / 1000.0), ft[int(n * 0.95)], cpu / n, gpu / n]


## Lighting diagnosis (demo-gaps 2026-12-11): switch ONE suspect off before the capture.
## noomni = hide every Omni/SpotLight3D; noshadow = all light shadows off; nosun = hide directional
## lights; nofx = hide fire/particle/billboard FX; scale1 = 3D scaling 1.0 bilinear off.
func _toggle(t: String) -> void:
	for pat in String(level.args.get("hide", "")).split(",", false):
		for n in get_tree().root.find_children(pat, "Node3D", true, false):
			n.visible = false
			print("HIDE ", n.get_path())
	if t == "":
		return
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		match t:
			"noomni":
				if n is OmniLight3D or n is SpotLight3D:
					n.visible = false
			"noshadow":
				if n is Light3D:
					n.shadow_enabled = false
			"nosun":
				if n is DirectionalLight3D:
					n.visible = false
			"nofx":
				if n is GPUParticles3D or n is CPUParticles3D or String(n.name).begins_with("Fire_") or String(n.name).begins_with("RaidFire"):
					n.visible = false
	if t == "lights" or t == "none":
		var cam := get_viewport().get_camera_3d()
		for l in get_tree().root.find_children("*", "Light3D", true, false):
			if l is DirectionalLight3D or not l.is_visible_in_tree():
				continue
			var dd: float = cam.global_position.distance_to(l.global_position) if cam else -1.0
			var rr: float = l.omni_range if l is OmniLight3D else l.spot_range
			if dd < rr + 30.0:
				print("LIGHT %s d=%.1f range=%.1f e=%.2f shadow=%s path=%s" % [l.get_class(), dd, rr, l.light_energy, l.shadow_enabled, l.get_path()])
	if t == "far500":
		preload("res://scripts/camera/side_on_frame.gd").dev_far = 500.0
	if t == "near05":
		preload("res://scripts/camera/side_on_frame.gd").dev_near = 0.5
	if t == "scale1":
		get_viewport().scaling_3d_scale = 1.0
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	print("TOGGLE ", t)
