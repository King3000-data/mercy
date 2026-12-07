class_name SliceLevel
extends Node3D
## MERCY vertical slice: Monteriggioni, along the real main street (Via Primo Maggio, gate to gate).
## Builds the ENVIRONMENT agent's village (env_kit.gd, village mode, no lighting), lays a 2.5D rail on
## the street centre line from the layout JSON, and runs the slice beats:
##   Porta Franca -> Tomas gives the sword (portrait dialogue) -> the Remnant attack in the piazza ->
##   first demonic manifestation (banished: EXPULSUS) -> Remnant pair -> Corrado da Cave at Porta
##   Fiorentina (mid-boss, yields: spare / execute) -> end card.
## Shrines (wayside crosses) heal and save. GameClock drives a slow light shift.

const ENV_SCENE := "res://scenes/env_test/monteriggioni_1300.tscn"
const LAYOUT := "res://assets/environment/monteriggioni_1300_layout.json"
const LEVEL_ID := "monteriggioni_slice"
const Justice = preload("res://scripts/story/justice.gd")

const SHRINES := [{"u": 8.0, "name": "Wayside cross, Via Francigena"}, {"u": 134.0, "name": "Cross by the cistern"}, {"u": 187.0, "name": "Cross on the north street"}]
const ENCOUNTERS := [
	{"id": "remnant_piazza", "trigger": 96.0, "lock": [84.0, 128.0], "music": "legion",
		"spawn": [["spearman", 120.0], ["spearman", 89.0], ["crossbow", 126.0]]},
	{"id": "manifestation", "trigger": 156.0, "lock": [146.0, 186.0], "music": "dread",
		"spawn": [["larva", 176.0]]},
	{"id": "remnant_lane", "trigger": 196.0, "lock": [188.0, 222.0], "music": "combat",
		"spawn": [["spearman", 214.0], ["crossbow", 220.0]]},
	{"id": "corrado", "trigger": 212.0, "lock": [199.0, 219.0], "music": "boss_corrado",
		"spawn": [["corrado", 216.0]]},
]
const TOMAS_U := 70.0
const END_U := 217.0

var rail: Rail
var ambient: Node3D
var env: Node3D
var player: Player
var cam: Camera3D
var hud: SliceHud
var dialogue: DialogueBox
var clock: GameClock
var sun: DirectionalLight3D
var key_light: DirectionalLight3D
var world_env: WorldEnvironment
var u_min := 0.0
var u_max := 270.0
var enemies: Array = []
var active_enc := -1
var lock := Vector2(-1, -1)
var tomas: CharacterModel
var tomas_u := TOMAS_U + 3.0
var shrine_nodes: Array = []
var cam_u := 0.0
var cam_shake := 0.0
var zone_music := "road"
var boss: Enemy
var busy := false ## scripted scene running
var ended := false
var args := {}
var fps_log: Array = []
var _fps_t := 0.0
var _ambient_u := -1.0
var auto: Node = null
var occlusion: OccluderFade
var style_fork: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() == 2 else "1"
	Game.level = self
	Game.in_run = true
	if SaveSystem.state.is_empty():
		SaveSystem.new_game(1, "normal")
	_build_world()
	_build_player()
	_build_camera()
	occlusion = OccluderFade.new()
	add_child(occlusion)
	occlusion.setup(self, cam, env)
	_build_ui()
	_build_shrines()
	_build_tomas()
	_prewarm()
	Game.shake_requested.connect(func(a): cam_shake = maxf(cam_shake, a))
	SaveSystem.state["location"] = "Monteriggioni"
	SaveSystem.state["chapter"] = "Slice: The Remnant at the gate"
	SaveSystem.state["date_label"] = "Thursday 10 March 1300"
	if args.has("styleout"):
		StoryState.set_flag("slice_intro_seen")
		StoryState.set_flag("slice_tomas_done")
	if not StoryState.flag("slice_intro_seen"):
		_intro_card()
	if args.has("banishtest"):
		auto = preload("res://scripts/debug/style_banish_test.gd").new()
		add_child(auto)
	elif args.has("forktest"):
		auto = preload("res://scripts/debug/style_fork_test.gd").new()
		add_child(auto)
	elif args.has("styleout"):
		auto = preload("res://scripts/debug/style_capture.gd").new()
		add_child(auto)
	elif args.has("spawnprobe"):
		auto = preload("res://scripts/debug/spawn_probe.gd").new()
		add_child(auto)
	elif args.has("autotest"):
		auto = preload("res://scripts/debug/slice_autotest.gd").new()
		add_child(auto)


func _build_world() -> void:
	var f := FileAccess.open(LAYOUT, FileAccess.READ)
	var lay: Dictionary = JSON.parse_string(f.get_as_text())
	var pts := PackedVector3Array()
	for p in lay["main_lane"]["points"]:
		pts.append(Vector3(p[0], p[1], p[2]))
	rail = Rail.new(pts)
	var ps: PackedScene = load(ENV_SCENE)
	env = ps.instantiate()
	env.set("add_lighting", false)
	env.set("build_collision", true)
	if args.get("veg", "0") == "0":
		env.set("build_vegetation", false)
	add_child(env)
	# v0.3: the drawn (Belmont's Curse) world look is the default; `world=painted` shows the v0.2 look
	RenderingServer.global_shader_parameter_set("mercy_drawn_world", 0.0 if args.get("world", "drawn") == "painted" else 1.0)
	preload("res://scripts/world/style_world.gd").apply(env)
	if env.has_method("height_at"):
		rail.sample_heights(Callable(env, "height_at"), 2)
	u_max = minf(rail.length - 2.0, 219.0)
	var dressing := preload("res://scripts/world/style_dressing.gd").new()
	env.add_child(dressing)
	dressing.build(self, lay)
	style_fork = preload("res://scripts/level/style_fork.gd").new()
	env.add_child(style_fork)
	style_fork.build(self)
	# Round 3: wind, drifting motes/petals/leaves, perched birds, flowing water, flicker
	ambient = preload("res://scripts/world/ambient_life.gd").new()
	env.add_child(ambient)
	ambient.setup(self, rail, lay)
	# lighting
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	e.set_meta("painted_style", true)
	var sky := Sky.new()
	# v0.3 perf: ambient is a flat colour (painted style) and materials are rough, so the sky only
	# feeds faint reflections; a 64 px radiance map is indistinguishable and ~16x cheaper to re-bake.
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var psm := ProceduralSkyMaterial.new()
	sky.sky_material = psm
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.27, 0.29, 0.50)
	e.ambient_light_sky_contribution = 0.15
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	e.tonemap_exposure = 0.76   # Round 3: highlights down (no near-white plaster)
	e.ssao_enabled = false
	e.ssil_enabled = false
	e.volumetric_fog_enabled = false
	e.glow_enabled = true
	e.glow_intensity = 0.28
	e.glow_bloom = 0.05
	e.fog_enabled = true
	e.fog_density = 0.000035
	e.fog_aerial_perspective = 0.0
	e.fog_sky_affect = 0.08
	e.volumetric_fog_density = 0.00015
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.16
	e.adjustment_saturation = 1.06
	world_env.environment = e
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	if Engine.has_singleton("Settings") or get_node_or_null("/root/Settings"):
		Settings.apply_environment(e)
		Settings.apply_light(sun)
	# v0.3 perf: the slice wants no volumetric fog (line above sets density ~0); the quality preset
	# re-enabled it, which cost 1.3-1.6 ms GPU per frame on the target iGPU for an invisible effect.
	e.volumetric_fog_enabled = false
	clock = GameClock.new()
	clock.name = "GameClock"
	add_child(clock)
	clock.hour = float(SaveSystem.state.get("clock", {}).get("hour", 16.5))
	clock.bind(sun, e, psm)
	var painted_sky := ShaderMaterial.new()
	painted_sky.shader = preload("res://shaders/lookdev/lookdev_sky.gdshader")
	painted_sky.set_shader_parameter("mid_col", Color("c99a86"))
	painted_sky.set_shader_parameter("zenith_col", Color(0.08, 0.10, 0.27))
	painted_sky.set_shader_parameter("glow_strength", 1.1)
	painted_sky.set_shader_parameter("cloud_dark_col", Color(0.26, 0.20, 0.34))
	painted_sky.set_shader_parameter("anti_sun_col", Color(0.48, 0.42, 0.62))
	painted_sky.set_shader_parameter("horizon_col", Color(0.98, 0.66, 0.42))
	painted_sky.set_shader_parameter("cloud_cover", 0.42)
	painted_sky.set_shader_parameter("shafts", 0.7)
	painted_sky.set_shader_parameter("cloud_scale", 0.7)
	sky.sky_material = painted_sky
	var fill := DirectionalLight3D.new()
	fill.name = "VioletBounce"
	fill.rotation_degrees = Vector3(-25, 160, 0)
	fill.light_color = Color("7f8fd6")
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)
	# Round 2 key light: the clock's sun keeps drawing the sky (glow, shafts) but stops lighting;
	# a camera-relative key with the sun's colour lights the set from upper-left-front, so faces
	# turned to the player read warm gold and shadows fall back and to the right (Belmont method).
	key_light = DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.shadow_enabled = true
	# v0.3 perf: 40 m covers everything the side-on camera frames with readable cast shadows and
	# gives the two splits ~1.5x the texel density of the old 60 m.
	key_light.directional_shadow_max_distance = 40.0
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	if Settings.has_method("apply_light"):
		Settings.apply_light(key_light)
	add_child(key_light)
	sun.sky_mode = DirectionalLight3D.SKY_MODE_SKY_ONLY
	sun.shadow_enabled = false


func _build_player() -> void:
	player = Player.new()
	player.name = "Elias"
	add_child(player)
	player.setup_player(self, "res://assets/characters/elias/elias_modular.glb")
	var cp: Dictionary = SaveSystem.state.get("checkpoint", {})
	player.u = float(cp.get("s", 3.0)) if cp.get("level", "") == LEVEL_ID else float(args.get("warp", 3.0))
	if args.has("warp"):
		player.u = float(args["warp"])
	player.y = ground_at(player.u, 0.0, 0.0)
	player.died.connect(_on_player_died)
	Game.player = player
	cam_u = player.u
	_strong_rim(player)
	var fig := preload("res://scripts/actors/style_figure.gd")
	fig.dye_elias(player)
	fig.outline(player, 0.012)


## Elias carries the strongest warm rim so he cuts out of every background (Belmont-style read).
func _strong_rim(root: Node) -> void:
	for gi in root.find_children("*", "MeshInstance3D", true, false):
		var mi := gi as MeshInstance3D
		var mats: Array = [mi.material_override]
		for i in mi.get_surface_override_material_count():
			mats.append(mi.get_surface_override_material(i))
		for m in mats:
			if m is ShaderMaterial and m.shader:
				var names := (m.shader as Shader).get_shader_uniform_list(true).map(func(u): return u.name)
				if "rim_strength" in names:
					m.set_shader_parameter("rim_strength", 1.6)
				if "rim_scale" in names:   # Round 3: painted_common rim (via #include)
					m.set_shader_parameter("rim_scale", 2.6)
					m.set_shader_parameter("rim_power", 2.2)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.current = true
	add_child(cam)
	Game.camera = cam
	preload("res://scripts/world/style_world.gd").ink_camera(cam)


func _build_ui() -> void:
	hud = SliceHud.new()
	add_child(hud)
	hud.bind(self)
	dialogue = DialogueBox.new()
	add_child(dialogue)


func _build_shrines() -> void:
	for s in SHRINES:
		var n := _make_wayside_cross()
		add_child(n)
		n.global_position = rail.pos(s.u, -2.2)
		n.rotation.y = atan2(rail.tangent(s.u).x, rail.tangent(s.u).z) + PI * 0.5
		shrine_nodes.append(n)


## A plain chestnut wayside cross on a stone step with a votive lamp. (Placeholder until ARTIST/ENV
## deliver the painted wayside crucifix; a plain cross avoids iconographic errors in the meantime.)
func _make_wayside_cross() -> Node3D:
	var root := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.22, 0.13)
	wood.roughness = 0.85
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.58, 0.5)
	stone.roughness = 0.95
	var step := MeshInstance3D.new()
	step.mesh = BoxMesh.new()
	(step.mesh as BoxMesh).size = Vector3(1.0, 0.35, 1.0)
	step.material_override = stone
	step.position.y = 0.17
	root.add_child(step)
	var post := MeshInstance3D.new()
	post.mesh = BoxMesh.new()
	(post.mesh as BoxMesh).size = Vector3(0.14, 2.6, 0.14)
	post.material_override = wood
	post.position.y = 1.6
	root.add_child(post)
	var arm := MeshInstance3D.new()
	arm.mesh = BoxMesh.new()
	(arm.mesh as BoxMesh).size = Vector3(1.1, 0.13, 0.13)
	arm.material_override = wood
	arm.position.y = 2.3
	root.add_child(arm)
	var lamp := OmniLight3D.new()
	lamp.add_to_group("flicker")
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 1.2
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 0.6, 0.45)
	root.add_child(lamp)
	var flame := MeshInstance3D.new()
	flame.mesh = SphereMesh.new()
	(flame.mesh as SphereMesh).radius = 0.05
	(flame.mesh as SphereMesh).height = 0.1
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.75, 0.35)
	flame.material_override = fm
	flame.position = Vector3(0, 0.42, 0.45)
	root.add_child(flame)
	return root


func _build_tomas() -> void:
	if StoryState.flag("slice_tomas_done"):
		return
	tomas = CharacterModel.new()
	add_child(tomas)
	tomas.setup("res://assets/characters/tomas/tomas.glb", ["Idle", "Idle_Talking", "Walk"])
	var materials := EliasLook.new()
	for mi in tomas.meshes:materials._convert_materials(mi)
	materials.free()
	tomas.global_position = rail.pos(tomas_u, 0.0)
	tomas.snap_to_ground.call_deferred()
	var t := rail.tangent(tomas_u) * -1.0
	tomas.rotation.y = atan2(t.x, t.z)
	tomas.play("Idle")


# ------------------------------------------------------------------ queries used by actors

func ground_at(u: float, _lat: float, _y: float) -> float:
	return rail.ground(u)


func lanes_at(_u: float) -> Array:
	return [0.0]


func clamp_blockers(_old_u: float, new_u: float, _lat: float) -> float:
	if lock.x >= 0.0:
		return clampf(new_u, lock.x, lock.y)
	return new_u


func surface_at(u: float) -> String:
	return "cobbles" if u > 38.0 and u < 246.0 else "earth"


func damage_mult() -> float:
	match str(SaveSystem.state.get("difficulty", "normal")):
		"easy":
			return 0.5
		"hard":
			return 1.5
	return 1.0


## Dark path hook (06 §4b): demons leave alone a soul that is already theirs, unless he turns back.
func demons_passive() -> bool:
	return StoryState.meter() <= -0.5 and not StoryState.flag("turned_back")


func should_yield(e: Enemy) -> bool:
	if e.get_meta("asked", false):
		return false
	e.set_meta("asked", true)
	return randf() < 0.5


# ------------------------------------------------------------------ main loop

func _physics_process(delta: float) -> void:
	if player == null:
		return
	_update_camera(delta)
	style_fork.update(delta)
	if style_fork.active:
		return
	_beats()
	_area_titles()
	_music()
	_shrine_check(delta)
	enemies = enemies.filter(func(x): return is_instance_valid(x) and x.state != "gone")
	if active_enc >= 0 and _encounter_clear():
		_end_encounter()


var audio_space := ""
var ambience_handle: Node

func set_audio_space(space: String) -> void:
	if audio_space == space:
		return
	audio_space = space
	var s := SfxManager.get_instance()
	s.set_space(space)
	if is_instance_valid(ambience_handle):
		s.stop(ambience_handle, 0.5)
	var bed := "amb.church" if space == "church" else ("amb.village" if space == "street" else "amb.wind")
	ambience_handle = s.play(bed)

# v0.3 perf: dynamic 3D resolution for the FSR presets (Low/Medium). The GPU time of the main viewport
# is measured every frame; when the 1 s average goes over the budget the internal render scale steps
# down (to at most 0.12 under the preset), and climbs back when there is headroom. Light scenes keep
# the preset's full quality; only the heaviest encounters drop a few percent of internal pixels.
const DYNRES_HIGH_MS := 13.6
const DYNRES_LOW_MS := 11.4
var _dyn_acc := 0.0
var _dyn_n := 0
var _dyn_t := 0.0
var _dyn_base := -1.0

func _dynres(delta: float) -> void:
	if args.has("nodynres"):
		return
	var vp := get_viewport()
	if vp.scaling_3d_mode != Viewport.SCALING_3D_MODE_FSR and vp.scaling_3d_mode != Viewport.SCALING_3D_MODE_FSR2:
		return
	if _dyn_base < 0.0:
		_dyn_base = vp.scaling_3d_scale
		_measuring = true
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		return
	var g := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	if g > 0.0:
		_dyn_acc += g
		_dyn_n += 1
	_dyn_t += delta
	if _dyn_t < 1.0 or _dyn_n == 0:
		return
	var avg := _dyn_acc / _dyn_n
	_dyn_acc = 0.0
	_dyn_n = 0
	_dyn_t = 0.0
	var s := vp.scaling_3d_scale
	if avg > DYNRES_HIGH_MS:
		s = maxf(_dyn_base - 0.12, s - 0.04)
	elif avg < DYNRES_LOW_MS:
		s = minf(_dyn_base, s + 0.02)
	if not is_equal_approx(s, vp.scaling_3d_scale):
		vp.scaling_3d_scale = s


func _process(delta: float) -> void:
	if player:
		set_audio_space("road" if player.u < 38.0 else "street")
		if clock:
			clock.palette = ColourScript.at(player.u, style_fork != null and style_fork.active)
		if key_light and rail:
			var to_cam := rail.side(cam_u)
			var to_light := (to_cam * 0.42 - rail.tangent(cam_u) * 0.78 + Vector3.UP * 0.42).normalized()
			key_light.look_at_from_position(Vector3.ZERO, -to_light, Vector3.UP)
			key_light.light_color = sun.light_color
			key_light.light_energy = sun.light_energy * (1.0 if sun.visible else 0.0)
	_fps_t += delta
	_dynres(delta)
	if _fps_t >= 1.0:
		_fps_t = 0.0
		fps_log.append(Engine.get_frames_per_second())
		if args.has("autotest"):
			# perf diagnosis: u, nodes, draws, primitives per second (accumulation vs location vs thermal)
			# v0.3: + per-frame CPU (process/physics) and measured render CPU/GPU ms for the main viewport,
			# so dips can be attributed (script vs render submission vs GPU fill).
			var vp := get_viewport().get_viewport_rid()
			if not _measuring:
				_measuring = true
				RenderingServer.viewport_set_measure_render_time(vp, true)
			print("PERFTICK u=%.0f fps=%d nodes=%d draws=%d prims=%d proc=%.2f phys=%.2f rcpu=%.2f rgpu=%.2f enem=%d scale=%.2f" % [player.u if player else -1.0, Engine.get_frames_per_second(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vp), enemies.size(), get_viewport().scaling_3d_scale])
	if Input.is_action_just_pressed("pause") and not busy and not ended:
		hud.toggle_pause()


func _update_camera(delta: float) -> void:
	var lead := player.facing * 1.6
	cam_u = lerpf(cam_u, player.u + lead, 1.0 - exp(-delta * 3.2))
	var frame: Dictionary = preload("res://scripts/camera/side_on_frame.gd").solve(rail, cam_u, player.y, player.lat)
	# Smooth arc position, not a world-space chord: never introduce a diagonal camera on bends.
	var shake := Vector2.ZERO
	if cam_shake > 0.0:
		shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * cam_shake * 0.016
		cam_shake = move_toward(cam_shake, 0.0, delta * 2.2)
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	preload("res://scripts/camera/side_on_frame.gd").apply(cam, frame, shake)


func _music() -> void:
	var u := player.u
	zone_music = "road" if u < 40.0 else ("orchard" if u < 230.0 else "gate")
	Music.request("zone", zone_music)
	if active_enc >= 0:
		var m: String = ENCOUNTERS[active_enc].music
		Music.request("boss" if ENCOUNTERS[active_enc].id == "corrado" else "combat", m)
	if player.dead:
		Music.request("death", "requiem")


# ------------------------------------------------------------------ encounter staging
# v0.3 perf: building an enemy (model instance, outfit, outline, weapons) costs 30-75 ms, so an
# encounter that spawned three at once dropped ~10 frames. Each encounter is now built ahead of
# time, one enemy per frame, while the player is still 30 m out; the enemies wait hidden, inert and
# without collision, and the trigger only switches them on.

const STAGE_AHEAD := 30.0
var _staged := {}      # encounter index -> Array[Enemy]
var _staging := false

func _stage_ahead(u: float) -> void:
	if _staging or args.has("nostage"):
		return
	for i in ENCOUNTERS.size():
		var enc: Dictionary = ENCOUNTERS[i]
		if _staged.has(i) or i == active_enc or StoryState.flag("enc_" + enc.id):
			continue
		if u >= float(enc.trigger) - STAGE_AHEAD:
			_stage(i)
			return


func _stage(i: int) -> void:
	_staging = true
	var list: Array = []
	_staged[i] = list
	for s in ENCOUNTERS[i].spawn:
		await get_tree().process_frame
		if not is_inside_tree() or i == active_enc:
			break   # trigger beat us to it: the remaining ones spawn the normal way
		list.append(_stage_one(s))
	_staging = false


## Builds every encounter's enemies up front (hidden, inert); called from the load prewarm so no
## enemy is ever constructed during play on the normal route.
func _stage_all() -> void:
	for i in ENCOUNTERS.size():
		if StoryState.flag("enc_" + ENCOUNTERS[i].id):
			continue
		var list: Array = []
		for s in ENCOUNTERS[i].spawn:
			list.append(_stage_one(s))
		_staged[i] = list


func _stage_one(s: Array) -> Enemy:
	var e := Enemy.new()
	e.name = "Staged_%s" % s[0]
	add_child(e)
	e.setup_enemy(self, s[0], float(s[1]), 0.0)
	e.visible = false
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.set_meta("staged_mask", e.collision_mask)
	e.collision_layer = 0
	e.collision_mask = 0
	if is_instance_valid(e.breath_handle):
		SfxManager.get_instance().stop(e.breath_handle, 0.0)
		e.breath_handle = null
	return e


func _unstage(e: Enemy) -> void:
	e.visible = true
	e.process_mode = Node.PROCESS_MODE_INHERIT
	e.collision_layer = 4
	e.collision_mask = int(e.get_meta("staged_mask", e.collision_mask))
	e.remove_meta("staged_mask")
	e.y = ground_at(e.u, e.lat, 100.0)
	e.reset_physics_interpolation()
	if e.is_demon():
		e.breath_handle = SfxManager.get_instance().play("demon.breath", {"node": e})


# ------------------------------------------------------------------ prewarm
# v0.3 perf: the first appearance of each enemy kind cost 180-280 ms (model instance + animation
# retarget bake + hat/weapon/demon meshes) and the first draw of each new material another
# ~400 ms of pipeline compilation. Do all of it during the load frame instead: build one of every
# encounter kind and every FX material variant, draw them for a few frames at 1/50 scale just in front
# of the camera (a few pixels, under the fade-in), then free them. Retarget libraries stay cached.

func _prewarm() -> void:
	if args.has("noprewarm"):
		return
	var t0 := Time.get_ticks_msec()
	var kinds := {}
	for enc in ENCOUNTERS:
		for s in enc.spawn:
			kinds[s[0]] = true
	_stage_all()
	var holder := Node3D.new()
	holder.name = "Prewarm"
	add_child(holder)
	var warm: Array = []
	for k in kinds:
		var e := Enemy.new()
		e.name = "Prewarm_" + k
		holder.add_child(e)
		e.setup_enemy(self, k, player.u, 0.0)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.collision_layer = 0
		e.collision_mask = 0
		warm.append(e)
		if e.visual:
			for clip in ["Walk", "Run", "Attack", "Hit", "Death01"]:
				if e.visual.anim and e.visual.anim.has_animation(clip):
					e.visual.play(clip, 0.0)
	# FX material variants (emissive / non-emissive particles, flash light)
	Fx.burst(holder, player.global_position, Color(0.8, 0.1, 0.05), 4, 1.0, 0.3, 0.05, -9.0, true)
	Fx.burst(holder, player.global_position, Color(0.4, 0.35, 0.3), 4, 1.0, 0.3, 0.05, -9.0, false)
	Fx.flash_light(holder, player.global_position + Vector3.UP, Color(1, 0.8, 0.5), 0.01, 0.5, 0.2)
	for w in [Fx.make_spear(), Fx.make_crossbow(), Fx.make_sword(), Fx.make_buckler(), Fx.make_staff()]:
		holder.add_child(w)
	_prewarm_place.call_deferred(holder, warm, t0)


func _prewarm_place(holder: Node3D, warm: Array, t0: int) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		holder.queue_free()
		return
	var i := 0
	for n in holder.get_children():
		if n is Node3D:
			var nd := n as Node3D
			nd.top_level = true
			var fwd := -c.global_basis.z
			nd.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.02), c.global_position + fwd * 1.2 + c.global_basis.x * (float(i) * 0.03 - 0.1) - c.global_basis.y * 0.3)
			i += 1
	for f in 4:
		await get_tree().process_frame
	holder.queue_free()
	print("PREWARM kinds=%d ms=%d" % [warm.size(), Time.get_ticks_msec() - t0])


# ------------------------------------------------------------------ area titles
# v0.2c: real world triggers for the HUD area banner. Each place is located from the OSM layout
# (gate / church positions) and projected onto the street rail; the banner fires once when the
# player first crosses it moving forward and the place is genuinely beside the route (< 14 m).

var _areas: Array = []
var _measuring := false
var _areas_built := false

func _build_areas() -> void:
	_areas_built = true
	if rail == null:
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	if typeof(d) != TYPE_DICTIONARY:
		return
	var places: Array = []
	var gates: Dictionary = d.get("gates", {})
	if gates.has("porta_franca_romea"):
		var g: Array = gates.porta_franca_romea
		places.append(["Porta Franca", "the Romea gate, facing Siena", Vector3(g[0], g[1], g[2])])
	if d.has("church"):
		var c: Array = d.church.centroid_local
		places.append(["Santa Maria Assunta", "the pieve on the piazza", Vector3(c[0], 0.0, c[1])])
	if gates.has("porta_fiorentina_san_giovanni"):
		var g: Array = gates.porta_fiorentina_san_giovanni
		places.append(["Porta Fiorentina", "the San Giovanni gate, facing Florence", Vector3(g[0], g[1], g[2])])
	for p in places:
		var best_u := 0.0
		var best_d := INF
		var u := 0.0
		while u <= rail.length:
			var cu := rail.closest_u(p[2], u)
			var q := rail.pos(cu)
			var dd := Vector2(q.x - p[2].x, q.z - p[2].z).length()
			if dd < best_d:
				best_d = dd
				best_u = cu
			u += 10.0
		if best_d < 14.0:
			_areas.append({"title": p[0], "sub": p[1], "u": maxf(best_u - 4.0, 0.5), "done": false})


func _area_titles() -> void:
	if not _areas_built:
		_build_areas()
	if busy or ended or player.dead or hud == null or not hud.has_method("show_area"):
		return
	for a in _areas:
		if not a.done and player.u >= float(a.u) and player.u < float(a.u) + 12.0:
			a.done = true
			hud.show_area(a.title, a.sub, 2.6)
			print("AREA ", a.title, " u=", snappedf(player.u, 0.1))
		elif not a.done and player.u >= float(a.u) + 12.0:
			a.done = true   # skipped past (respawn/teleport): never pop a stale banner


# ------------------------------------------------------------------ beats

func _beats() -> void:
	if busy or ended or player.dead:
		return
	var u := player.u
	if tomas and not StoryState.flag("slice_tomas_done") and u > TOMAS_U:
		_tomas_scene()
		return
	_stage_ahead(u)
	if active_enc < 0:
		for i in ENCOUNTERS.size():
			var enc: Dictionary = ENCOUNTERS[i]
			if StoryState.flag("enc_" + enc.id):
				continue
			if i == 0 and not StoryState.flag("slice_tomas_done"):
				continue
			if u >= float(enc.trigger) - (6.0 if i == 0 else 0.0):
				_start_encounter(i)
				return
	if u >= END_U and StoryState.flag("enc_corrado"):
		_end_slice()


func _start_encounter(i: int) -> void:
	active_enc = i
	var enc: Dictionary = ENCOUNTERS[i]
	lock = Vector2(enc.lock[0], enc.lock[1])
	var staged: Array = _staged.get(i, [])
	for si in enc.spawn.size():
		var s: Array = enc.spawn[si]
		var e: Enemy
		if si < staged.size() and is_instance_valid(staged[si]):
			e = staged[si]
			_unstage(e)
		else:
			e = Enemy.new()
			add_child(e)
			e.setup_enemy(self, s[0], float(s[1]), 0.0)
		e.defeated.connect(_on_enemy_defeated)
		enemies.append(e)
		if s[0] == "corrado":
			boss = e
	match enc.id:
		"remnant_piazza":
			Fx.sfx("env.bell.toll")
			Game.show_toast("The Remnant! In the piazza!", 2.0)
			Fx.sfx("voice.alert", rail.pos(120.0, 0.0))
		"manifestation":
			_manifestation_intro()
		"corrado":
			hud.show_boss("Corrado da Cave", "Sergeant of the Remnant")
			_corrado_intro()
		_:
			Fx.sfx("voice.alert.crossbow", rail.pos(214.0, 0.0))


func _manifestation_intro() -> void:
	Fx.sfx("env.crows")
	Game.show_toast("The air thickens. Something takes a shape of smoke.", 2.6)
	clock.dim_for_event(0.35, 2.0)


func _corrado_intro() -> void:
	busy = true
	player.set_cutscene(true)
	await dialogue.play_scene("act1.corrado_gate")
	player.set_cutscene(false)
	busy = false


func _encounter_clear() -> bool:
	for e in enemies:
		if is_instance_valid(e) and e.state not in ["gone", "yield"]:
			return false
	for e in enemies:
		if is_instance_valid(e) and e.state == "yield":
			return false
	return true


func _end_encounter() -> void:
	var enc: Dictionary = ENCOUNTERS[active_enc]
	StoryState.set_flag("enc_" + enc.id)
	active_enc = -1
	lock = Vector2(-1, -1)
	if enc.id == "corrado":
		hud.hide_boss()
		Game.show_toast("The way to Porta Fiorentina is open.", 2.4)
	else:
		Game.show_toast("The lane falls quiet.", 1.4)


func _on_enemy_defeated(e: Enemy, how: String) -> void:
	if how in ["fell", "banished"]:
		Justice.record(e.who, e.kind, e.personality, LEVEL_ID, e.lethal_context if how == "fell" else {"demon": true, "sacramental": true}, [])
	if how == "banished":
		hud.card("EXPULSUS", "Driven out. It is not dead. It does not die.")
		_codex_add("lore", "larva_banished")


func on_enemy_aggro(e: Enemy) -> void:
	if e.is_human():
		Fx.sfx("voice.alert", e.center())


func on_enemy_yield(e: Enemy) -> void:
	Fx.sfx("voice.yield", e.center())
	var txt := "He throws down his weapon and kneels." if e.kind != "corrado" else "Corrado drops to one knee. \"Finish it, then.\""
	Game.show_toast(txt, 2.4)
	hud.mercy_hint(true)


func on_boss_phase(e: Enemy, phase: int) -> void:
	if phase == 2:
		Game.show_toast("Corrado casts the buckler aside and takes up a billhook.", 2.0)
		Fx.sfx("item.weapon.drop", e.center())


func on_demon_broken(e: Enemy) -> void:
	Game.show_toast("The shape breaks apart. Pray, or holy water, before it gathers again.", 2.6)
	hud.mercy_hint(false, true)


func on_demon_banished(_e: Enemy) -> void:
	hud.mercy_hint(false)
	clock.dim_for_event(0.0, 2.0)
	StoryState.add_virtue("faith", 2.0)


## Spare: hold Pray beside a kneeling man (no prompt button, design rule).
func spare_enemy(e: Enemy, how := "spared") -> void:
	if e.state != "yield":
		return
	hud.mercy_hint(false)
	StoryState.record_mercy(e.who, e.kind, e.personality, LEVEL_ID, how)
	StoryState.log_consequence("mercy_context", e.who, how, LEVEL_ID, {"context": Justice.context({"yielded": true, "disarmed": true, "wounded_helpless": true}), "witnesses": []})
	StoryState.add_virtue("prudence" if how == "bound" else "charity", 3.0)
	Fx.sfx("sacred.prayer.end", e.center())
	if e.kind == "corrado":
		StoryState.set_flag("corrado_spared")
		Game.show_toast("Corrado rises slowly. \"I owe you a son.\" He walks out through the gate.", 3.2)
	else:
		Game.show_toast("Spared. He runs into the dark.", 1.8)
	if how == "bound":
		e.state = "gone"
		Game.show_toast("Bound for the town's authority.", 2.0)
		get_tree().create_timer(3.0).timeout.connect(e.queue_free)
	else:
		e.leave()
	_check_after_yield()


## Execute: a fresh heavy strike on a kneeling man. Cut-away to black, no gore (standing rule).
func execute_enemy(e: Enemy) -> void:
	if e.state != "yield":
		return
	hud.mercy_hint(false)
	busy = true
	e.state = "gone"
	await hud.cutaway(0.35)
	Fx.sfx("hit.layer.execute", e.center())
	Justice.record(e.who, e.kind, e.personality, LEVEL_ID, e.lethal_context, [])
	if e.kind == "corrado":
		StoryState.set_flag("corrado_executed")
	e.queue_free()
	await get_tree().create_timer(0.5, false).timeout
	await hud.cutaway_end(0.4)
	busy = false
	Game.show_toast("It is done.", 1.4)
	_check_after_yield()


func near_yielded() -> Enemy:
	for e in enemies:
		if is_instance_valid(e) and e.state == "yield" and absf(e.u - player.u) < 3.0 and absf(e.lat - player.lat) < 1.2:
			return e
	return null

func bind_enemy(e: Enemy) -> void:
	if e.state != "yield":
		return
	if player.cords <= 0:
		Game.show_toast("No cord left. Spare him, or leave him.", 2.0)
		return
	player.cords -= 1
	var prog: Dictionary = SaveSystem.state.get("progression", {})
	prog["cords"] = player.cords
	SaveSystem.state["progression"] = prog
	spare_enemy(e, "bound")

func _check_after_yield() -> void:
	hud.mercy_hint(near_yielded() != null)


# ------------------------------------------------------------------ combat resolution

func on_player_attack_start(_p: Player, _m: String) -> void:
	pass


func player_hit_check(p: Player, m: String, data: Array, hit_set: Dictionary) -> void:
	var reach: float = data[6]
	var heavy := m in ["heavy", "finisher", "staff_heavy"]
	for e in enemies:
		if not is_instance_valid(e) or hit_set.has(e) or e.state == "gone":
			continue
		var du: float = e.u - p.u
		if absf(du) > reach + e.radius or (signf(du) != p.facing and absf(du) > 0.5):
			continue
		if absf(e.lat - p.lat) > 1.3 or absf(e.y - p.y) > 1.8:
			continue
		hit_set[e] = true
		if e.state == "yield" and not (m in ["heavy", "staff_heavy"]):
			continue # light blows do not kill a kneeling man
		var dmg: float = data[5]
		var landed: bool = e.take_damage(dmg, p.facing, float(data[8]), m in ["heavy", "staff_heavy"])
		if landed:
			Game.hitstop(float(data[9]))
			Game.shake(0.25 if heavy else 0.12)
			Devices.rumble(0.25, 0.4 if heavy else 0.2, 0.08)
			var hp: Vector3 = e.center() - p.world_dir() * 0.2
			if e.is_demon():
				SfxManager.get_instance().hit("sword" if p.has_sword else "club", SfxSurface.material_of(e), "heavy" if heavy else "light", hp, float(data[9]))
				Fx.burst(self, hp, Color(0.08, 0.05, 0.08), 14, 3.0, 0.6, 0.08, 0.5, false)
			else:
				SfxManager.get_instance().hit("sword" if p.has_sword else "club", SfxSurface.material_of(e), "heavy" if heavy else "light", hp, float(data[9]))
				Fx.burst(self, hp, Color(1.0, 0.8, 0.45), 8, 5.0, 0.18, 0.035)
			if e.kind == "corrado":
				hud.boss_hp(e.hp / e.max_hp)


func spawn_holy_water(p: Player) -> void:
	var f := HolyWater.new()
	add_child(f)
	f.launch(self, p.center() + p.world_dir() * 0.4 + Vector3.UP * 0.3, p.world_dir() * 7.5 + Vector3.UP * 6.0)
	Fx.sfx("holy.flask.throw", p.center())


func holy_splash(at: Vector3) -> void:
	var aid := StoryState.holy_aid()
	Fx.sfx("holy.flask.break", at)
	Fx.burst(self, at, Color(0.75, 0.88, 1.0), 26, 4.5, 0.6, 0.06, -12.0)
	Fx.flash_light(self, at + Vector3.UP * 0.5, Color(0.85, 0.92, 1.0), 2.5 * aid, 4.0, 0.4)
	for e in enemies:
		if not is_instance_valid(e) or e.state == "gone":
			continue
		if e.global_position.distance_to(at) < 2.4 + 0.6 * aid and e.is_demon():
			e.take_damage(1.6 * aid, signf(e.u - player.u), 3.0, false, true)


func spawn_bolt(from: Enemy, target: Player) -> void:
	var b := Bolt.new()
	add_child(b)
	b.launch(self, from, from.center() + Vector3.UP * 0.2, target.center())


# ------------------------------------------------------------------ shrines & saving

func _shrine_check(delta: float) -> void:
	if busy:
		return
	for i in SHRINES.size():
		var s: Dictionary = SHRINES[i]
		var near := absf(player.u - float(s.u)) < 2.2
		if near:
			hud.prompt(Devices.hint("Hold {pray} to pray at the cross"))
			if player.state == "pray":
				player.pray_hold += delta
				if player.pray_hold >= 1.2:
					player.pray_hold = -999.0
					_shrine_rest(s)
			return
	hud.prompt("")


func _shrine_rest(s: Dictionary) -> void:
	player.heal_full()
	Fx.sfx("ui.save")
	Fx.flash_light(self, player.center(), Color(1.0, 0.85, 0.55), 3.0, 6.0, 1.0)
	SaveSystem.state["clock"] = {"hour": clock.hour}
	var img := get_viewport().get_texture().get_image()
	SaveSystem.checkpoint(LEVEL_ID, "main", float(s.u), str(s.name), img)
	StoryState.set_flag("shrine_" + str(s.name).to_snake_case())
	Game.show_toast("Saved. %s" % s.name, 2.0)


func _codex_add(tab: String, id: String) -> void:
	var prog: Dictionary = SaveSystem.state.get("progression", {})
	var codex: Array = prog.get("codex", [])
	var key := "%s:%s" % [tab, id]
	if key not in codex:
		codex.append(key)
		prog["codex"] = codex


# ------------------------------------------------------------------ scenes

func _intro_card() -> void:
	busy = true
	player.set_cutscene(true)
	await hud.title_card("Monteriggioni, a castle of the Commune of Siena", "Thursday, the tenth day of March, in the Year of Our Lord 1300", 3.6)
	StoryState.set_flag("slice_intro_seen")
	player.set_cutscene(false)
	busy = false
	Game.show_toast(Devices.hint("{move} to walk   {jump} jump   {attack} strike   {roll} roll"), 4.0)


func _tomas_scene() -> void:
	busy = true
	player.set_cutscene(true)
	player.facing = 1.0
	if tomas:
		tomas.play("Idle_Talking")
	await dialogue.play_scene("act1.tomas_sword")
	var prog: Dictionary = SaveSystem.state.get("progression", {})
	var w: Array = prog.get("weapons", ["staff"])
	if "sword" not in w:
		w.append("sword")
	prog["weapons"] = w
	player.set_weapon("sword")
	Fx.sfx("sword.draw", player.center())
	hud.card("THE SWORD", Devices.hint("A three-strike chain. {heavy} thrusts. {guard} at the last instant parries."))
	StoryState.set_flag("slice_tomas_done")
	StoryState.meet("tomas")
	if tomas:
		var tw := create_tween()
		tomas.play("Walk")
		var start := tomas_u
		var departing := tomas
		tw.tween_method(func(v: float): departing.global_position = rail.pos(start - v, 1.5), 0.0, 14.0, 5.0)
		tw.tween_callback(departing.queue_free)
		tomas = null
	player.set_cutscene(false)
	busy = false


func _on_player_died() -> void:
	busy = true
	await get_tree().create_timer(1.4, false).timeout
	await hud.death_screen()
	# respawn at the last cross (keeps story; enemies of the current fight reset)
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for t in Game._tokens.duplicate():
		Game.release_token(t)
	active_enc = -1
	lock = Vector2(-1, -1)
	boss = null
	hud.hide_boss()
	var cp: Dictionary = SaveSystem.state.get("checkpoint", {})
	player.u = float(cp.get("s", 3.0)) if cp.get("level", "") == LEVEL_ID else 3.0
	player.y = ground_at(player.u, 0, 0)
	player.revive()
	cam_u = player.u
	busy = false


func _end_slice() -> void:
	ended = true
	busy = true
	player.set_cutscene(true)
	var spared := StoryState.flag("corrado_spared")
	await hud.title_card("End of the vertical slice", ("Corrado lives, and owes you a son." if spared else "Corrado lies at the gate."), 5.0, true)
	SaveSystem.save_slot(SaveSystem.active_slot, "manual")
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _exit_tree() -> void:
	if is_instance_valid(ambience_handle):
		SfxManager.get_instance().stop(ambience_handle, 0.0)
	Game.in_run = false
	Game.level = null
	Game.player = null
	Engine.time_scale = 1.0
