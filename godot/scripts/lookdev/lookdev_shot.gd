extends Node3D
## LOOKDEV: one Monteriggioni dusk gameplay shot in three looks.
##   A = realistic, B = painted realism (Sienese c.1300 palette), C = Belmont's Curse-like (amber/rose/violet).
## Run (offscreen window, never --headless):
##   godot --path godot --position 10000,10000 --resolution 320x180 res://scenes/lookdev/lookdev_shot.tscn -- look=A out=<abs png>
## Args: look=A|B|C  out=<png>  w=1920 h=1080  warm=<frames before capture>  perf=<frames timed>  dbg=1
## The shot renders in a 1920x1080 SubViewport, so the window size does not matter.

const ENV_SCENE := "res://scenes/env_test/monteriggioni_1300.tscn"
const SH := "res://shaders/lookdev/"
const VEG := "res://assets/environment/vegetation/"
const TEX := "res://assets/textures/"
const SRC := preload("res://scripts/lookdev/lookdev_dressing.gd")

# --- shot (gameplay side-on camera; same for every look)
const SHOT_U := 242.0        # metres along MainLane (outside Porta Fiorentina)
const SHOT_SIDE := 1.0       # camera on the north side of the lane, looking south over the valley
const CAM_DIST := 12.0
const CAM_H := 3.0
const LOOK_H := 3.4
const LEAD := 2.5            # camera centre ahead of Elias -> Elias sits in the left-middle third
const FOV := 40.0

var args := {}
var look := "A"
var env: Node3D
var vp: SubViewport
var cam: Camera3D
var lane: Curve3D
var frame := 0
var warm := 90
var perf_frames := 180
var gpu_ms: Array = []
var cpu_ms: Array = []
var saved := false
var frame_ms: Array = []
var last_us := 0
var capture_skip := 4
var t_start := 0
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var post_mat: ShaderMaterial
var elias_pos := Vector3.ZERO
var lane_t := Vector3.ZERO
var lane_side := Vector3.ZERO
var horizon_meshes: Array = []


func _ready() -> void:
	t_start = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	look = String(args.get("look", "A")).to_upper()
	warm = int(args.get("warm", "90"))
	perf_frames = int(args.get("perf", "180"))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	vp = SubViewport.new()
	vp.size = Vector2i(int(args.get("w", "1920")), int(args.get("h", "1080")))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.use_taa = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_debanding = true
	vp.positional_shadow_atlas_size = 4096
	add_child(vp)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	env = (load(ENV_SCENE) as PackedScene).instantiate()
	env.set("add_lighting", false)
	env.set("build_collision", false)
	vp.add_child(env)
	print("LOOKDEV env built ms=", Time.get_ticks_msec() - t_start)
	lane = (env.get_node("MainLane") as Path3D).curve
	_setup_camera()
	var cfg := _look_cfg(look)
	_lighting(cfg)
	_materials(cfg)
	var dress: Node = SRC.new()
	dress.name = "Dressing"
	vp.add_child(dress)
	dress.call("build", self, cfg)
	if args.get("nopost", "0") != "1":
		_post(cfg)
	else:
		world_env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	var cf := -cam.global_transform.basis.z
	var sdir := sun.global_transform.basis.z   # direction toward the sun
	print("LOOKDEV cam az=%.1f  sun az=%.1f el=%.1f  elias=%s" % [rad_to_deg(atan2(cf.x, -cf.z)), rad_to_deg(atan2(sdir.x, -sdir.z)), rad_to_deg(asin(sdir.y)), elias_pos])
	print("LOOKDEV ready ms=", Time.get_ticks_msec() - t_start, " look=", look)


# ---------------------------------------------------------------- lane / camera
func lane_frame(u: float) -> Array:
	var a := lane.sample_baked(clampf(u - 1.5, 0.0, lane.get_baked_length()))
	var b := lane.sample_baked(clampf(u + 1.5, 0.0, lane.get_baked_length()))
	var p := lane.sample_baked(u)
	var t := b - a
	t.y = 0.0
	t = t.normalized()
	var side := t.cross(Vector3.UP).normalized()
	return [Vector3(p.x, ground(p.x, p.z), p.z), t, side]


func ground(x: float, z: float) -> float:
	return float(env.call("height_at", x, z))


func _setup_camera() -> void:
	var f := lane_frame(SHOT_U)
	elias_pos = f[0]
	lane_t = f[1]
	lane_side = f[2]
	cam = Camera3D.new()
	cam.fov = float(args.get("fov", str(FOV)))
	cam.near = 0.1
	cam.far = 30000.0
	var sd := float(args.get("side", str(SHOT_SIDE)))
	var base: Vector3 = elias_pos + lane_t * float(args.get("lead", str(LEAD))) * sd
	cam.position = base + lane_side * float(args.get("dist", str(CAM_DIST))) * sd + Vector3.UP * float(args.get("cam_h", str(CAM_H)))
	vp.add_child(cam)
	cam.look_at(base + Vector3.UP * float(args.get("look_h", str(LOOK_H))))
	cam.rotate_y(deg_to_rad(float(args.get("yaw", "-3"))))
	cam.current = true


# ---------------------------------------------------------------- looks
func _look_cfg(l: String) -> Dictionary:
	# Art-directed WSW dusk, not an astronomical reconstruction; date/context is 10 March 1300.
	var c := {
		"sun_rot": Vector3(-6.5, -66.0, 0.0),
		"sun_col": Color(1.0, 0.72, 0.46), "sun_energy": 4.2,
		"sky_energy": 1.25, "ambient_energy": 1.25,
		"zenith": Color(0.12, 0.26, 0.62), "horizon": Color(1.3, 0.85, 0.55),
		"sun_side": Color(1.4, 0.65, 0.25), "anti_sun": Color(0.62, 0.62, 0.78),
		"cloud_lit": Color(1.5, 0.72, 0.42), "cloud_dark": Color(0.55, 0.36, 0.42), "cloud_cover": 0.42,
		"fog_col": Color(0.86, 0.60, 0.48), "fog_density": 0.00018, "fog_sun_scatter": 0.25,
		"fog_height": -25.0, "fog_height_density": 0.0015, "fog_aerial": 0.5,
		"vol_density": 0.0007, "vol_albedo": Color(1.0, 0.82, 0.7), "vol_aniso": 0.7, "vol_length": 90.0,
		"ssao": 1.4, "ssil": 0.8, "glow": 0.35,
		"terrain_contrast": 1.0, "grass_tip": Color(0.30, 0.44, 0.12), "grass_root": Color(0.09, 0.12, 0.04),
		"post": {"exposure": 1.15, "contrast": 1.08, "saturation": 1.05, "vignette": 0.28, "grain_amount": 0.012,
			"split_amount": 0.25, "shadow_tint": Color(0.40, 0.44, 0.58), "highlight_tint": Color(0.62, 0.54, 0.44)},
		"painted_chars": false,
	}
	if l == "B":
		c["post"] = {"exposure": 1.05, "kuwahara_radius": 2, "brush_warp": 0.7, "brush_scale": 120.0,
			"outline_strength": 0.35, "outline_width": 1.0, "outline_col": Color(0.22, 0.12, 0.08), "outline_far": 120.0,
			"layer_amount": 0.35, "layer_col": Color(0.86, 0.72, 0.58), "layer_near": 40.0, "layer_far": 4000.0, "layer_flatten": 0.3,
			"contrast": 1.0, "saturation": 1.08, "split_amount": 0.45,
			"shadow_tint": Color(0.30, 0.36, 0.62), "highlight_tint": Color(0.70, 0.58, 0.36),
			"bands": 5.0, "band_soft": 0.3, "band_amount": 0.35,
			"paper_amount": 0.10, "stroke_amount": 0.025, "vignette": 0.22}
		c["painted_chars"] = true
		c["terrain_contrast"] = 0.45
	elif l == "C":
		c["sun_col"] = Color(1.0, 0.55, 0.30)
		c["sun_energy"] = 3.6
		c["fog_col"] = Color(0.95, 0.52, 0.45)
		c["anti_sun"] = Color(0.50, 0.30, 0.52)
		c["post"] = {"exposure": 1.1, "kuwahara_radius": 3, "brush_warp": 1.1, "brush_scale": 90.0,
			"outline_strength": 0.65, "outline_width": 1.4, "outline_col": Color(0.10, 0.04, 0.10), "outline_far": 250.0,
			"outline_depth_thr": 0.05, "outline_normal_thr": 0.3,
			"layer_amount": 0.55, "layer_col": Color(0.92, 0.55, 0.52), "layer_near": 30.0, "layer_far": 3000.0,
			"layer_steps": 4.0, "layer_flatten": 0.65,
			"contrast": 1.04, "saturation": 1.1, "gamma_": 1.1, "split_amount": 0.35,
			"shadow_tint": Color(0.36, 0.22, 0.55), "highlight_tint": Color(0.75, 0.52, 0.32),
			"palette_amount": 0.38, "palette_keep_chroma": 0.45,
			"pal0": Color(0.07, 0.04, 0.12), "pal1": Color(0.30, 0.12, 0.30), "pal2": Color(0.88, 0.50, 0.32), "pal3": Color(1.0, 0.88, 0.64),
			"bands": 5.0, "band_soft": 0.28, "band_amount": 0.45,
			"stroke_amount": 0.045, "paper_amount": 0.10, "vignette": 0.22}
		c["painted_chars"] = true
		c["terrain_contrast"] = 0.3
	# Final review: preserve ground detail and separate value planes without outlining every blade.
	c["fog_aerial"] = 0.15
	c["fog_density"] = 0.00012
	c["vol_density"] = 0.0004
	if l == "B":
		c["terrain_contrast"] = 0.8
		c["post"]["band_amount"] = 0.22
		c["post"]["gamma_"] = 1.06
		c["post"]["stroke_amount"] = 0.035
	elif l == "C":
		c["terrain_contrast"] = 0.7
		c["sky_mid"] = Color(0.90, 0.67, 0.54)
		c["vol_density"] = 0.0011
		c["post"]["palette_amount"] = 0.32
		c["post"]["gamma_"] = 1.16
		c["post"]["band_amount"] = 0.32
		c["post"]["outline_strength"] = 0.55
	return c


func _lighting(c: Dictionary) -> void:
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load(SH + "lookdev_sky.gdshader")
	sm.set_shader_parameter("zenith_col", c["zenith"])
	sm.set_shader_parameter("mid_col", c.get("sky_mid", Color(0.70, 0.74, 0.76)))
	sm.set_shader_parameter("horizon_col", c["horizon"])
	sm.set_shader_parameter("sun_side_col", c["sun_side"])
	sm.set_shader_parameter("anti_sun_col", c["anti_sun"])
	sm.set_shader_parameter("cloud_lit_col", c["cloud_lit"])
	sm.set_shader_parameter("cloud_dark_col", c["cloud_dark"])
	sm.set_shader_parameter("cloud_cover", c["cloud_cover"])
	sm.set_shader_parameter("energy", c["sky_energy"])
	sm.set_shader_parameter("cloud_scale", 0.6)
	for k in args:
		if String(k).begins_with("sky_"):
			sm.set_shader_parameter(String(k).substr(4), float(args[k]))
	sky.sky_material = sm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = c["ambient_energy"]
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX   # complete all 3D passes before the canvas grade
	e.tonemap_exposure = c["post"].get("exposure", 1.0)
	e.ssao_enabled = true
	e.ssao_intensity = c["ssao"]
	e.ssao_radius = 1.2
	e.ssil_enabled = true
	e.ssil_intensity = c["ssil"]
	e.ssil_radius = 4.0
	e.glow_enabled = true
	e.glow_intensity = c["glow"]
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.2
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = c["fog_col"]
	e.fog_light_energy = 1.0
	e.fog_density = c["fog_density"]
	e.fog_sun_scatter = c["fog_sun_scatter"]
	e.fog_aerial_perspective = c["fog_aerial"]
	e.fog_sky_affect = 0.0
	e.fog_height = c["fog_height"]
	e.fog_height_density = c["fog_height_density"]
	e.volumetric_fog_enabled = float(c["vol_density"]) > 0.0
	e.volumetric_fog_density = c["vol_density"]
	e.volumetric_fog_albedo = c["vol_albedo"]
	e.volumetric_fog_anisotropy = c["vol_aniso"]
	e.volumetric_fog_length = c["vol_length"]
	e.volumetric_fog_detail_spread = 2.0
	e.volumetric_fog_sky_affect = 0.0
	e.volumetric_fog_ambient_inject = 0.3
	e.volumetric_fog_temporal_reprojection_enabled = true
	if args.get("novol", "0") == "1":
		e.volumetric_fog_enabled = false
	if args.get("noexp", "0") == "1":
		e.fog_enabled = false
	if args.get("nofog", "0") == "1":
		e.fog_enabled = false
		e.volumetric_fog_enabled = false
	world_env.environment = e
	vp.add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = c["sun_rot"]
	sun.light_color = c["sun_col"]
	sun.light_energy = c["sun_energy"]
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 220.0
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.6
	sun.light_volumetric_fog_energy = 1.4
	vp.add_child(sun)


func _materials(c: Dictionary) -> void:
	# terrain
	var terr := env.get_node_or_null("Terrain") as MeshInstance3D
	if terr:
		var tm := ShaderMaterial.new()
		tm.shader = load(SH + "lookdev_terrain.gdshader")
		tm.set_shader_parameter("grass_alb", load(TEX + "ground/meadow/meadow_albedo.jpg"))
		tm.set_shader_parameter("grass_nrm", load(TEX + "ground/meadow/meadow_normal.jpg"))
		tm.set_shader_parameter("dirt_alb", load(TEX + "ground/dry_ground/dry_ground_albedo.jpg"))
		tm.set_shader_parameter("dirt_nrm", load(TEX + "ground/dry_ground/dry_ground_normal.jpg"))
		tm.set_shader_parameter("litter_alb", load(TEX + "ground/leaf_litter/leaf_litter_albedo.jpg"))
		tm.set_shader_parameter("tex_contrast", c["terrain_contrast"])
		terr.material_override = tm
	var mc: Dictionary = env.get("mat_cache")
	if args.get("dbg", "0") == "3":
		for k in ["city_wall", "earth_road", "ashlar_travertine", "rubble_wall"]:
			var m3 := mc[k] as BaseMaterial3D
			print("MAT ", k, " uv1=", m3.uv1_scale, " tri=", m3.uv1_triplanar, " sharp=", m3.uv1_triplanar_sharpness, " world=", m3.uv1_world_triplanar, " col=", m3.albedo_color, " nrm=", m3.normal_scale)
	if args.get("dbg", "0") == "2":
		var ol := mc["olive_leaves"] as StandardMaterial3D
		print("OLIVE transp=", ol.transparency, " shading=", ol.shading_mode, " cull=", ol.cull_mode, " vc=", ol.vertex_color_use_as_albedo, " col=", ol.albedo_color, " backlight=", ol.backlight_enabled, " normal=", ol.normal_enabled, " rough=", ol.roughness, " metal=", ol.metallic, " emission=", ol.emission_enabled, " depthdraw=", ol.depth_draw_mode, " fog=", ol.disable_fog, " recv=", ol.disable_receive_shadows, " amb=", ol.disable_ambient_light)
	if args.get("dbg", "0") == "1":
		for k in mc:
			var m0 = mc[k]
			print("LOOKDEV mat ", k, " ", m0.get_class(), " ", (m0 as BaseMaterial3D).albedo_texture.resource_path if m0 is BaseMaterial3D and (m0 as BaseMaterial3D).albedo_texture else "")
	# olive canopy: darker, greener silver-green (was large and pale)
	for k in mc:
		var m = mc[k]
		if not (m is BaseMaterial3D):
			continue
		var bm := m as BaseMaterial3D
		var key := String(k)
		if args.has("leaffix") and bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			var lf := String(args["leaffix"])
			if lf.contains("b"):
				bm.backlight_enabled = false
			if lf.contains("h"):
				bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
			if lf.contains("n"):
				bm.normal_enabled = false
		if key == "city_wall":
			bm.albedo_texture = load(TEX + "stone_masonry/ashlar_travertine/ashlar_travertine_albedo.jpg")
			bm.normal_texture = load(TEX + "stone_masonry/ashlar_travertine/ashlar_travertine_normal.jpg")
			bm.uv1_triplanar = true
			bm.uv1_world_triplanar = true
			bm.uv1_scale = Vector3.ONE * 0.50
			bm.uv1_triplanar_sharpness = 8.0
			(bm as ORMMaterial3D).orm_texture = load(TEX + "stone_masonry/ashlar_travertine/ashlar_travertine_orm.jpg")
			bm.albedo_color = Color(0.85, 0.79, 0.65)
		if key == "olive_leaves":
			bm.albedo_color = Color(0.38, 0.46, 0.30)
			bm.uv1_scale = Vector3(2.0, 2.0, 1.0)
			bm.backlight_enabled = false
		elif key.ends_with("_leaves") or key.ends_with("_sprays") or key.ends_with("_sprigs"):
			bm.albedo_color = Color(0.85, 0.88, 0.8)
	# impostors (far trees): same tint so far olives are not chalky
	for mmi in env.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (mmi as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null:
			continue
		for i in mm.mesh.get_surface_count():
			var sm := mm.mesh.surface_get_material(i)
			if sm is StandardMaterial3D and (sm as StandardMaterial3D).albedo_texture and String((sm as StandardMaterial3D).albedo_texture.resource_path).contains("_impostor"):
				(sm as StandardMaterial3D).albedo_color = Color(0.6, 0.64, 0.52)
	# distant horizon ring: lookdev landscape shader (field patchwork, hedgerows, woods, canopy bump)
	var hz := ShaderMaterial.new()
	hz.shader = load(SH + "lookdev_horizon.gdshader")
	hz.set_shader_parameter("detail", c.get("horizon_detail", 1.0))
	for mi in env.find_children("*", "MeshInstance3D", true, false):
		var om := (mi as MeshInstance3D).material_override
		if om is ShaderMaterial and (om as ShaderMaterial).shader and String((om as ShaderMaterial).shader.resource_path).contains("horizon_terrain"):
			(mi as MeshInstance3D).material_override = hz
			horizon_meshes.append(mi)


func _post(c: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	vp.add_child(layer)
	var rect := ColorRect.new()
	rect.size = Vector2(vp.size)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load(SH + "lookdev_canvas.gdshader")
	var p: Dictionary = c["post"]
	for k in p:
		post_mat.set_shader_parameter(k, p[k])
	rect.material = post_mat
	layer.add_child(rect)


# ---------------------------------------------------------------- capture + perf
func _process(_d: float) -> void:
	frame += 1
	if frame > warm and not saved:
		var out: String = args.get("out", "C:/Users/Jared King/AppData/Local/hermes/cache/scratch/lookdev/shot_%s.png" % look)
		var img := vp.get_texture().get_image()
		img.save_png(out)
		saved = true
		print("LOOKDEV saved ", out, " ", img.get_width(), "x", img.get_height(), " total_ms=", Time.get_ticks_msec() - t_start)
		return
	if saved:
		var now_us := Time.get_ticks_usec()
		if capture_skip > 0:
			capture_skip -= 1
			last_us = now_us
			return
		frame_ms.append(float(now_us - last_us) / 1000.0)
		last_us = now_us
		var rid := vp.get_viewport_rid()
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
		if gpu_ms.size() >= perf_frames:
			gpu_ms.sort()
			cpu_ms.sort()
			var g: float = gpu_ms[gpu_ms.size() / 2]
			var cc: float = cpu_ms[cpu_ms.size() / 2]
			print("LOOKDEV perf look=%s gpu_ms_median=%.2f gpu_ms_p90=%.2f cpu_ms_median=%.2f fps=%d draw_calls=%d prims=%d" % [look, g, gpu_ms[int(gpu_ms.size() * 0.9)], cc,
				Engine.get_frames_per_second(),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			frame_ms.sort()
			var med: float = frame_ms[frame_ms.size() / 2]
			var report := {"look": look, "resolution": [vp.size.x, vp.size.y], "device": RenderingServer.get_video_adapter_name(), "samples": frame_ms.size(), "frame_ms_median": med, "frame_ms_p90": frame_ms[int(frame_ms.size() * 0.9)], "fps_from_median": 1000.0 / med, "gpu_ms_median": g, "gpu_ms_p90": gpu_ms[int(gpu_ms.size() * 0.9)], "cpu_ms_median": cc}
			print("LOOKDEV_METRICS ", JSON.stringify(report))
			if args.has("metrics"):
				var report_file := FileAccess.open(String(args["metrics"]), FileAccess.WRITE)
				report_file.store_string(JSON.stringify(report, "	"))
			Retarget._cache.clear()
			if is_instance_valid(Retarget._src_scene):
				Retarget._src_scene.free()
				Retarget._src_scene = null
			get_tree().quit()
