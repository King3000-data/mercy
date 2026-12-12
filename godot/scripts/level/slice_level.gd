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
	# demo-gaps 2026-12-11 (Jared: "a lot more enemies... think of the original demos"): the chase is a
	# Castlevania gauntlet along the real lane. Spawn = [kind, u, wave]; all staged hidden at load so a
	# wave switching on costs nothing. "early" = trigger this many metres before `trigger`;
	# "after_tomas" = waits for the sword scene; "demon" = demon mood + Legion's eyes in the facades.
	# Kinds: spearman (thrust), crossbow (aimed bolt), torchbearer (sweep / lobbed fire-pot),
	# shieldbearer (blocks light blows from the front, shoves), larva (rake), hound (smoke-dog spring).
	# Breathers: Tomas (70), the cistern shrine (134), the eyes going dark after the manifestation.
	{"id": "gate_outriders", "trigger": 26.0, "lock": [14.0, 46.0], "music": "combat",
		"toast": "Raiders on the Romea road! The Remnant is at the gate.",
		"spawn": [["spearman", 40.0, 0], ["spearman", 16.0, 0], ["crossbow", 45.0, 1], ["torchbearer", 44.0, 1], ["spearman", 18.0, 1]],
		"wave_toast": ["A torch! They mean to fire the gatehouse."]},
	{"id": "street_torchers", "trigger": 79.0, "lock": [74.0, 90.0], "music": "combat", "after_tomas": true,
		"toast": "They are firing the houses!",
		"spawn": [["torchbearer", 88.0, 0], ["spearman", 75.0, 0], ["torchbearer", 89.5, 1], ["crossbow", 90.0, 1], ["shieldbearer", 76.0, 1]],
		"wave_toast": ["More torches up the street."]},
	{"id": "remnant_piazza", "trigger": 96.0, "early": 6.0, "lock": [90.0, 128.0], "music": "legion", "after_tomas": true,
		"spawn": [["spearman", 120.0, 0], ["spearman", 92.0, 0], ["crossbow", 126.0, 0], ["torchbearer", 116.0, 0],
			["shieldbearer", 124.0, 1], ["spearman", 93.0, 1], ["torchbearer", 95.0, 1], ["crossbow", 127.0, 1],
			["shieldbearer", 118.0, 2], ["crossbow", 127.5, 2], ["spearman", 91.0, 2], ["torchbearer", 122.0, 2]],
		"wave_toast": ["More of them, down the church steps!", "Hold! They will not stop coming."]},
	{"id": "cistern_lane", "trigger": 139.0, "lock": [136.0, 150.0], "music": "combat",
		"toast": "Smoke pours down the lane by the cistern.",
		"spawn": [["spearman", 148.0, 0], ["crossbow", 150.0, 0], ["torchbearer", 147.0, 0], ["hound", 137.0, 1], ["larva", 149.0, 1]],
		"wave_toast": ["Something runs on four legs in the smoke behind you."]},
	{"id": "manifestation", "trigger": 156.0, "lock": [150.0, 186.0], "music": "demons", "demon": true,
		"spawn": [["larva", 176.0, 0], ["larva", 163.0, 0], ["hound", 182.0, 0],
			["hound", 152.0, 1], ["larva", 184.0, 1], ["hound", 170.0, 1],
			["larva", 151.0, 2], ["hound", 185.0, 2], ["larva", 168.0, 2]],
		"wave_toast": ["The breathing is everywhere now. Many voices, one breath.", "Pray, boy. Pray as you strike."]},
	{"id": "remnant_lane", "trigger": 196.0, "lock": [188.0, 222.0], "music": "combat",
		"spawn": [["spearman", 214.0, 0], ["crossbow", 220.0, 0], ["shieldbearer", 210.0, 0],
			["spearman", 190.0, 1], ["torchbearer", 212.0, 1], ["crossbow", 219.0, 1], ["shieldbearer", 191.0, 1]],
		"wave_toast": ["The rearguard turns back for you."]},
	# helper #7: the arena sits clear of the gate tower (u>=214 is hidden behind its near wall at the
	# 0.70 arena camera: horses, Elias's knockdown and the grey rider were occluded there)
	{"id": "captain", "trigger": 204.0, "lock": [195.0, 213.0], "music": "boss_captain", "arena_cam": true,
		"spawn": [["captain", 209.5, 0]]},
	# helper #6: Corrado's full two-phase fight (THE TURN, Nuccio, the mercy beat) is the 1300 burnt
	# mill boss now (demo-progression); in 1295 he only hesitates (GateCaptain intro). The encounter
	# is kept intact and relocatable ("mill": skipped by the 1295 lane, still driven by tests/probes).
	{"id": "corrado", "trigger": 212.0, "lock": [199.0, 219.0], "music": "boss_captain", "mill": true, "arena_cam": true,
		"spawn": [["corrado", 216.0, 0]]},
]
const TOMAS_U := 70.0
## VIGIL act1 `spawns` pattern (Jared: "think of the original demos"): besides the locked set pieces,
## lone men and pairs hold the open stretches between them, so the lane is never empty. They are
## staged hidden at load like the encounter spawns, wake when Elias is ~22 m away, and never lock the
## camera or hold up an encounter's clear. [kind, u, lat]. Breathers stay clear: Tomas (64-74),
## the cistern shrine (128-138). Humans only before the manifestation reveal (139).
const ROAMERS := [
	["spearman", 9.5, 0.0],
	["crossbow", 49.0, -0.6], ["spearman", 52.5, 0.0],
	["torchbearer", 57.0, 0.0], ["shieldbearer", 60.5, 0.3],
	["hound", 187.5, 0.0], ["larva", 193.0, 0.0],
]
var _roamers: Array = []   # [Enemy, u] staged, waiting to wake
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
var mood: MoodDirector
var u_min := 0.0
var u_max := 270.0
var enemies: Array = []
var active_enc := -1
var lock := Vector2(-1, -1)
var tomas: CharacterModel
var tomas_u := TOMAS_U + 3.0
var shrine_nodes: Array = []
var cam_u := 0.0
var cam_focus_u := NAN   ## helper #8: scripted beats set this to frame a point on the rail
var cam_focus_k := 1.0
var cam_shake := 0.0
var gate_captain: Node   # helper #6: 1295 gate boss controller (scripts/level/gate_captain.gd)
var _arena_k := 1.0      # boss arena framing: camera distance factor (1 = lane framing)
var cam_lead := 0.0
var cam_y := 0.0
var _cam_y_init := false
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
	if preload("res://scripts/camera/side_on_frame.gd").ortho_enabled():
		var ob := OrthoBackdrop.new()
		add_child(ob)
		ob.setup(self, cam, world_env.environment)
		cam.set_meta("ortho_backdrop", ob)
		print("ORTHO backdrop ", ob.stats)
	_house_interiors()
	_build_ui()
	_build_shrines()
	_build_tomas()
	_prewarm()
	Game.shake_requested.connect(func(a): cam_shake = maxf(cam_shake, a))
	SaveSystem.state["location"] = "Monteriggioni"
	SaveSystem.state["chapter"] = "Prologue: The gate"
	SaveSystem.state["date_label"] = StoryDates.prologue("save_date_label", "Lent")
	if args.has("styleout") or args.has("stations") or args.has("turnprobe"):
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
	elif args.has("turnprobe"):
		for enc in ENCOUNTERS:
			if enc.id != "corrado":
				StoryState.set_flag("enc_" + enc.id)
		auto = preload("res://scripts/debug/turn_probe.gd").new()
		add_child(auto)
	elif args.has("stations"):
		auto = preload("res://scripts/debug/station_shots.gd").new()
		add_child(auto)
	elif args.has("bossprobe"):
		auto = preload("res://scripts/debug/boss_probe.gd").new()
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
	# demo-gaps 2026-12-11 (Jared: "still too much contrast"): neutral base grade; moods add a damped
	# amount on top (MoodDirector.contrast_damp).
	e.adjustment_contrast = 1.0
	e.adjustment_saturation = 1.0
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
	# TOWN-V06 (Jared: "houses lit like daylight"): the 1295 raid and chase happen on one night
	# (10 March 1295, after Compline), so the town always loads at night: moon key + fire light.
	clock.hour = TOWN_HOUR
	clock.game_hours_per_real_second = 0.0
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
	fill.light_energy = 0.55 # v0.5: was 0.35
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
		# TOWN-V06 perf (f2 Medium/u66: the key light's 2-split shadow ~3.5 ms on the Iris Xe): one
		# orthogonal map below Ultra; the side-on frame sits inside 40 m, blur hides the texel change
		if Settings.quality < Settings.Quality.ULTRA:
			key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			# helper #5: 40 -> 30 m (one map over less ground = finer texels; fewer casters drawn)
			key_light.directional_shadow_max_distance = 30.0
	add_child(key_light)
	sun.sky_mode = DirectionalLight3D.SKY_MODE_SKY_ONLY
	sun.shadow_enabled = false
	# v0.5 scene moods: honey sunlight / blue shadows by default (the sky Jared loves stays the base);
	# combat, demon manifestation, Corrado and prayer blend in over 1-3 s. data/moods/moods.json
	mood = MoodDirector.new()
	add_child(mood)
	mood.bind(e, key_light, fill, painted_sky, sun)
	mood.contrast_damp = 0.45   # demo-gaps: softer value range in the town
	_raid_fires()
	_town_props()
	mood.set_layer("base", "town_night", 0.01)


# ---------------------------------------------------------------- the raid burns the town (15 v0.5, 18)
## Roofs burning on the far side of the lane (never between camera and Elias), plus smouldering eaves.
## Uses the shared FireFX set (layered flame, embers, wind-drifted smoke lit orange at the base and
## fading grey-blue, flickering light). Placed by ray on real roofs after physics is up; one light per
## two fires keeps the clustered light count low on the Iris Xe.
const RAID_FIRE_U := [12.0, 33.0, 50.0, 62.0, 84.0, 101.0, 113.0, 125.0, 141.0, 158.0, 172.0, 186.0, 198.0, 210.0]
const TOWN_HOUR := 21.0

func _raid_fires() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var n := 0
	for i in RAID_FIRE_U.size():
		var u: float = RAID_FIRE_U[i]
		var g := rail.pos(u, 0.0)
		var far := -rail.side(u)
		# 1. find the far-side facade at window height (Jared: no flames floating in the sky,
		#    no flat flames stuck on walls: every fire belongs to a building we can see)
		var a := g + Vector3.UP * 2.4
		var q := PhysicsRayQueryParameters3D.create(a, a + far * 24.0)
		q.collision_mask = 1
		var hf := space.intersect_ray(q)
		if hf.is_empty():
			continue
		var fpos: Vector3 = hf.position
		var fn: Vector3 = hf.normal
		# 2. the same building's roof, just behind the facade
		var r0 := fpos - fn * 1.6 + Vector3.UP * 22.0
		var qr := PhysicsRayQueryParameters3D.create(r0, r0 + Vector3.DOWN * 30.0)
		qr.collision_mask = 1
		var hr := space.intersect_ray(qr)
		if hr.is_empty() or (hr.position as Vector3).y < g.y + 3.0 or (hr.position as Vector3).y > g.y + 20.0:
			continue
		var holder := Node3D.new()
		holder.name = "RaidFire%d" % i
		add_child(holder)
		# roof burning through: the env-kit house fire (clump field along the ridge, glow bed of burning
		# rafters, embers, curling lit smoke column on the shared wind), sat INTO the roof, local +X
		# along the ridge (env-assets-integration §1). Every other house fire carries the light.
		var roof := FireFX.make("house" if i % 3 != 2 else "brazier", i % 2 == 0, false)
		holder.add_child(roof)
		roof.global_position = (hr.position as Vector3) - Vector3.UP * 0.35
		# d1 capture: the env-kit house clumps alone read as thin lone tongues at gameplay distance;
		# the 2.2x brazier body reads as a roof burning through (keep both, larger)
		roof.scale = Vector3.ONE * (2.2 if i % 3 == 2 else 1.6)
		var sd := rail.side(u)
		roof.rotation.y = atan2(-sd.z, sd.x) + PI * 0.5
		# TOWN-V06 (Jared: "flat flame sprites stuck on wall faces"): no flame card on the facade;
		# the fire inside shows as a hot ember bed at the threshold and orange light washing the
		# wall and street (shadowless: the shadow atlas stays for the moon)
		var bed := FireFX.make("smoulder", false, false)
		holder.add_child(bed)
		bed.global_position = fpos + fn * 0.5 - Vector3.UP * 2.3
		var wl := OmniLight3D.new()
		wl.name = "Wash"
		# e1 (fps fire vs nofire within noise on every preset): every fire washes its facade and the
		# street now; the warmth on the walls read too weak with one light per two fires
		wl.light_color = Color(1.0, 0.48, 0.20)
		wl.light_energy = 2.3
		wl.omni_range = 9.0
		wl.omni_attenuation = 1.4
		wl.shadow_enabled = false
		holder.add_child(wl)
		wl.global_position = fpos + fn * 1.6 - Vector3.UP * 0.6
		n += 1
	print("RAID fires placed=", n, " of ", RAID_FIRE_U.size())
	# TOWN-V06 perf (env helper: town fire 52-55 fps on Iris Xe): only the nearest few fires run
	var t := Timer.new()
	t.name = "FireCull"
	t.wait_time = 0.25
	t.autostart = true
	add_child(t)
	t.timeout.connect(_cull_fires)
	_cull_fires()


## Fire LOD: holders beyond FIRE_CULL_M of the camera rail position are hidden (no particles, no
## light); of the rest only the FIRE_MAX_VISIBLE nearest run. Hidden CPUParticles stop simulating.
const FIRE_CULL_M := 40.0
const FIRE_MAX_VISIBLE := 4
const FIRE_WASH_LIGHTS := 2

func _cull_fires() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := cam.global_position
	var list: Array = []
	for ch in get_children():
		if ch is Node3D and str(ch.name).begins_with("RaidFire"):
			var d := Vector2(ch.global_position.x - c.x, ch.global_position.z - c.z).length()
			if ch.get_child_count() > 0:
				d = Vector2((ch.get_child(0) as Node3D).global_position.x - c.x, (ch.get_child(0) as Node3D).global_position.z - c.z).length()
			list.append([d, ch])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for k in list.size():
		var on: bool = k < FIRE_MAX_VISIBLE and float(list[k][0]) < FIRE_CULL_M
		var h: Node3D = list[k][1]
		if h.visible != on:
			h.visible = on
			for p in h.find_children("*", "CPUParticles3D", true, false):
				p.emitting = on
		# TOWN-V06 perf (e3: at u66 fire cost 7-10 fps, one wash light per fire): only the
		# FIRE_WASH_LIGHTS nearest fires wash their facade; the farther flames keep their own glow
		var w := h.get_node_or_null("Wash") as Light3D
		if w:
			w.visible = on and k < FIRE_WASH_LIGHTS


## env-assets §4c (town props, round 1): the raid's leavings along the lane -- an abandoned cart, a
## market stall, stacked crates and barrels -- on the FAR side of the lane against the facades (never
## between the camera and the actors), y snapped to the real ground by ray (slopes), each prop
## facing the camera within a few degrees so it reads as a shape. The piazza keeps its layout well.
## [u, prop, yaw jitter deg, scale]
const TOWN_PROPS := [
	[19.0, "town_barrel", 10.0, 1.0], [20.1, "town_barrel", -25.0, 0.95],
	[41.0, "town_crates", 5.0, 1.0], [42.2, "town_barrel", 30.0, 1.0],
	[57.5, "town_cart", 8.0, 1.0],
	[74.0, "town_stall", 0.0, 1.0],
	[88.0, "town_barrel", -12.0, 1.0], [88.9, "town_crates", 14.0, 0.9],
	[106.0, "town_crates", -6.0, 1.05],
	[119.0, "town_cart", -10.0, 1.0],
	[134.0, "town_barrel", 18.0, 1.0],
	[150.5, "town_crates", 4.0, 1.0], [151.6, "town_barrel", -20.0, 0.95],
	[167.0, "town_stall", 0.0, 1.0],
	[181.0, "town_barrel", 6.0, 1.0], [182.0, "town_crates", -12.0, 1.0],
	[195.0, "town_cart", 12.0, 1.0],
]

func _town_props() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var root := Node3D.new()
	root.name = "TownProps"
	add_child(root)
	var placed := 0
	for e in TOWN_PROPS:
		var u: float = e[0]
		var g := rail.pos(u, 0.0)
		var far := -rail.side(u)
		# the facade on the far side at knee height; props sit just in front of it
		var a := g + Vector3.UP * 0.8
		var q := PhysicsRayQueryParameters3D.create(a, a + far * 14.0)
		q.collision_mask = 1
		var hf := space.intersect_ray(q)
		var dist := 3.2
		if not hf.is_empty():
			dist = clampf(a.distance_to(hf.position) - 0.9, 1.6, 6.0)
		var p := g + far * dist
		var qd := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 6.0)
		qd.collision_mask = 1
		var hd := space.intersect_ray(qd)
		if hd.is_empty():
			continue
		p.y = (hd.position as Vector3).y
		var sd := rail.side(u)
		var yaw := rad_to_deg(atan2(sd.x, sd.z)) + float(e[2])   # front (+Z) toward the camera side
		var n: Node3D = EnvProps.spawn(String(e[1]), root, p, yaw, float(e[3]))
		if n:
			n.add_to_group("env_props")
			placed += 1
	print("PROPS town placed=%d of %d" % [placed, TOWN_PROPS.size()])


## TOWN-V06 #4 window depth (Jared: no flat dark rectangles; some lit or burning): an inward-facing
## room box inside every lane-side kit house (shaders/env/house_interior.gdshader), on the same
## render layers as the house so the ortho/backdrop split stays right. Mood per house: burnt
## variants and ~30% of the rest burn inside, ~35% are lit, the rest are dark rooms.
const INTERIOR_SHADER := preload("res://shaders/env/house_interior.gdshader")
func _house_interiors() -> void:
	var n_made := 0
	var counts := [0, 0, 0]
	for mi in find_children("monteriggioni_house*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m == null or m.mesh == null or not m.is_visible_in_tree():
			continue
		var ab := m.mesh.get_aabb()
		var gab: AABB = m.global_transform * ab
		var c := gab.get_center()
		var dist := INF
		var uu := 0.0
		while uu <= END_U + 20.0:
			var rp := rail.pos(uu, 0.0)
			dist = minf(dist, Vector2(c.x, c.z).distance_to(Vector2(rp.x, rp.z)))
			uu += 3.0
		if dist > 40.0:
			continue
		var h := hash(String(m.get_path()))
		var burnt := String(m.name).contains("burnt")
		var mood := 2 if burnt or h % 100 < 30 else (1 if h % 100 < 65 else 0)
		var box := BoxMesh.new()
		# inner room: 70% of the footprint (L-shaped plans never poke out), ground to 72% height
		box.size = Vector3(ab.size.x * 0.7, ab.size.y * 0.72, ab.size.z * 0.7)
		var inner := MeshInstance3D.new()
		inner.name = "Interior"
		inner.mesh = box
		inner.position = Vector3(ab.get_center().x, ab.position.y + ab.size.y * 0.36 + 0.15, ab.get_center().z)
		inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inner.layers = m.layers
		inner.set_meta("ortho_cls", true)
		var mat := ShaderMaterial.new()
		mat.shader = INTERIOR_SHADER
		mat.set_shader_parameter("mood", float(mood))
		mat.set_shader_parameter("seed", float(h % 997) * 0.01)
		mat.set_shader_parameter("floor_y", gab.position.y + 0.15)
		inner.material_override = mat
		m.add_child(inner)
		n_made += 1
		counts[mood] += 1
	print("INTERIORS made=%d dark/lit/burning=%s" % [n_made, counts])


func _strip_shimmer(f: Node) -> void:
	var shim := f.get_node_or_null("Shimmer")
	if shim:   # the shimmer quad read as a dark rectangle against the painted sky
		shim.free()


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
	var fig := preload("res://scripts/actors/style_figure.gd")
	var in_church: bool = get_script().get_global_name() == "ChurchLevel"
	# key light on screen (draw-to-fix §2): church windows upper left; town dusk sun/fire upper right
	Game.key_dir_screen = Vector2(-0.6, 0.8) if in_church else Vector2(0.7, 0.7)
	if not DrawnLook.enabled():
		# the drawn look sets its own cel bands, shadow colour and key-side rim (albedo-only, handoff §2)
		_strong_rim(player)
		fig.dye_elias(player)
	fig.outline(player, 0.012, fig.INK_CHURCH if in_church else fig.INK_TOWN)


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
	var ink_q := cam.get_node_or_null("DepthNormalInk") as MeshInstance3D
	if ink_q:   # demo-gaps 2026-12-11: lighter world line in the town (contrast)
		(ink_q.material_override as ShaderMaterial).set_shader_parameter("strength", 0.62)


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
		# the corpus (local +Z) faces the camera side of the lane
		n.global_basis = Basis.looking_at(-rail.side(s.u), Vector3.UP)
		shrine_nodes.append(n)


## Wayside crucifix (Crucifix.wayside: carved polychrome corpus, Tuscany c.1300) with a votive lamp.
func _make_wayside_cross() -> Node3D:
	var root: Node3D = preload("res://scripts/world/crucifix.gd").wayside(self, 3.2)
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
	flame.position = Vector3(0, 0.5, 0.45)
	root.add_child(flame)
	return root


func _build_tomas() -> void:
	# 1295 Option A: Tomas fell in the church; he is not at the gate. Kept for tests that ask.
	if StoryState.flag("slice_tomas_done") or not args.has("legacy_tomas"):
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


## v0.5 boss QA: fighters keep a body's width apart along the rail. A move that would bring two
## solid bodies closer than BODY_SEP stops at contact; bodies already overlapping (after a roll
## through, a spawn, a knock-back) are eased apart, the enemy yielding first unless it is pinned
## against the arena edge. Rolls pass through (that is what the roll is for); kneeling, broken
## and departed enemies are not solid.
const BODY_SEP := 0.85
const BODY_SEP_ENEMIES := 0.7   # TOWN-V06: enemies keep their own spacing too (no stacked bodies)


func _solid(a: Node) -> bool:
	if a == null or not is_instance_valid(a) or a.dead:
		return false
	if a is Player:
		return a.state not in ["roll", "cutscene", "dead"]
	# helper #7: a mounted rider's gallop pass goes through Elias's line (he must roll or be ridden down)
	if a.has_meta("mounted") and a.state == "attack":
		return false
	# TOWN-V06 (Jared: "actors overlap/clip into Elias"): manifest demons are solid as well; once
	# broken they scatter (not solid) so Elias can step in to banish them
	return a.state not in ["gone", "yield", "broken"]


func clamp_bodies(a: Node, old_u: float, new_u: float) -> float:
	if not _solid(a):
		return new_u
	var others: Array = []
	if a is Player:
		others = enemies
	else:
		others = [player] + enemies
	var lo := lock.x if lock.x >= 0.0 else u_min
	var hi := lock.y if lock.x >= 0.0 else u_max
	for b in others:
		if b == a or not _solid(b):
			continue
		var sep := BODY_SEP if (a is Player or b is Player) else BODY_SEP_ENEMIES
		# a real jump (> 0.9 m) clears a body; a knock-back hop does not
		if absf(b.lat - a.lat) > 1.0 or absf(b.y - a.y) > 0.9:
			continue
		var side: float = signf(old_u - b.u)
		if side == 0.0:
			side = -a.facing if a.facing != 0.0 else 1.0
		var d_old: float = absf(old_u - b.u)
		var d_new: float = absf(new_u - b.u)
		# helper #6 (no soft-locks): a roamer outside a locked set piece never walls the lane for
		# good. Elias can fight it, roll through or jump it; and if he keeps pressing into it for
		# 2 s he shoulders past (it stops being solid to him until they are apart again).
		if a is Player and b.has_meta("roamer") and (lock.x < 0.0 or b.u < lock.x or b.u > lock.y):
			var pt: float = float(b.get_meta("press_t", 0.0))
			if d_old < sep + 0.1 and new_u != old_u and signf(new_u - old_u) == -side:
				pt += get_physics_process_delta_time()
			elif d_old > sep + 0.4:
				pt = 0.0
			b.set_meta("press_t", pt)
			if pt > 2.0:
				continue
		if d_old >= sep:
			if d_new < sep or signf(new_u - b.u) != side:
				new_u = b.u + side * sep
		else:
			# already overlapping: never move further in; enemies are eased out at 3 m/s
			if d_new < d_old and signf(new_u - b.u) == side:
				new_u = old_u
			if not (a is Player):
				var out: float = b.u + side * sep
				var pinned: bool = out < lo + 0.05 or out > hi - 0.05
				if not pinned:
					new_u = move_toward(new_u, out, 3.0 * get_physics_process_delta_time())
			else:
				# Elias is eased out only if the enemy cannot move (pinned at the arena edge)
				var e_out: float = a.u + (-side) * sep
				if e_out < lo + 0.05 or e_out > hi - 0.05:
					new_u = move_toward(new_u, b.u + side * sep, 3.0 * get_physics_process_delta_time())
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
	_boss_turn_watch(delta)
	if player == null:
		return
	_update_camera(delta)
	style_fork.update(delta)
	if style_fork.active:
		_music()   # helper #5: the wall-walk "ridge" cue never fired (early return skipped _music; fork test logged target="")
		return
	_beats()
	_area_titles()
	_music()
	_shrine_check(delta)
	enemies = enemies.filter(func(x): return is_instance_valid(x) and x.state != "gone")
	_process_eyes()
	if active_enc >= 0 and _encounter_clear() and not _next_wave():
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
	# v0.5 perf: OFF by default. Every scale change reallocates the viewport's render buffers; on
	# Iris Xe the GPU sat right at DYNRES_HIGH_MS, so the scale flapped 0.65<->0.77 every second and
	# each flip cost a 0.1-1.7 s hitch (walk12_med log, u=146). The presets now hold 60 fps at their
	# fixed scale, so the opt-in `dynres` arg keeps the old behaviour for experiments only.
	if args.has("nodynres") or not args.has("dynres"):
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
			if mood == null:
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
	if mood and player:
		var mid := ""
		if active_enc >= 0:
			mid = "demon" if ENCOUNTERS[active_enc].get("demon", false) else String(ENCOUNTERS[active_enc].id)
		mood.drive(player, mid)
	if Input.is_action_just_pressed("pause") and not busy and not ended:
		hud.toggle_pause()


func _update_camera(delta: float) -> void:
	# v0.5 anti-jitter: the look-ahead lead used to jump 3.2 m whenever Elias turned (every swing
	# toward an enemy behind him), swinging the camera back and forth in fights. The lead now
	# eases at a fixed rate and is short in combat; height follows a damped value so hit-hops
	# and knock-backs do not bob the frame; shake is smooth noise instead of per-frame random.
	var target_lead := player.facing * (0.6 if active_enc >= 0 else 1.6)
	cam_lead = move_toward(cam_lead, target_lead, 2.4 * delta)
	var cam_target := player.u + cam_lead
	# helper #6 boss arena: the camera locks to the arena, centred between the two fighters and
	# pulled in so both read large mid-screen (no lead swing when Elias turns).
	var arena: bool = active_enc >= 0 and ENCOUNTERS[active_enc].get("arena_cam", false) and is_instance_valid(boss) and boss.state != "gone"
	var want_k := 1.0
	if arena:
		# both fighters stay well inside the frame: pull in when close, widen as they separate
		var sep := absf(player.u - boss.u)
		cam_target = clampf((player.u + boss.u) * 0.5, lock.x + 3.0, lock.y - 3.0)
		want_k = clampf(0.62 + sep * 0.04, 0.7, 1.05)
	# helper #8: a scripted beat (the grey rider with Mira) can own the frame: focus u and distance
	if not is_nan(cam_focus_u):
		cam_target = cam_focus_u
		want_k = cam_focus_k
	_arena_k = move_toward(_arena_k, want_k, 0.6 * delta)
	cam_u = lerpf(cam_u, cam_target, 1.0 - exp(-delta * 3.2))
	if not _cam_y_init:
		cam_y = player.y
		_cam_y_init = true
	cam_y = lerpf(cam_y, player.y, 1.0 - exp(-delta * (6.0 if player.on_ground else 2.5)))
	var frame: Dictionary = preload("res://scripts/camera/side_on_frame.gd").solve(rail, cam_u, cam_y, player.lat)
	if absf(_arena_k - 1.0) > 0.001:
		frame.eye = frame.focus + (frame.eye - frame.focus) * _arena_k
	# Smooth arc position, not a world-space chord: never introduce a diagonal camera on bends.
	var shake := Vector2.ZERO
	if cam_shake > 0.0:
		var tt := Time.get_ticks_msec() * 0.001
		shake = Vector2(sin(tt * 37.0) + 0.5 * sin(tt * 61.0 + 1.3), cos(tt * 43.0) + 0.5 * sin(tt * 71.0 + 0.4)) * 0.67 * cam_shake * 0.016
		cam_shake = move_toward(cam_shake, 0.0, delta * 2.2)
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	preload("res://scripts/camera/side_on_frame.gd").apply(cam, frame, shake)


func _music() -> void:
	var u := player.u
	zone_music = "road" if u < 40.0 else ("chase_town" if u < 230.0 else "gate")
	# helper #6: on the wall-walk the level rail is the wall spur and player.u restarts at 0, so the
	# u-based zone read "road" there and "ridge" never fired; the fork state alone picks the cue.
	if style_fork != null and style_fork.active:
		zone_music = "ridge"
	Music.request("zone", zone_music)   # music v0.6: wall-walk route cue
	if active_enc >= 0:
		var m: String = ENCOUNTERS[active_enc].music
		Music.request("boss" if ENCOUNTERS[active_enc].id in ["corrado", "captain"] else "combat", m)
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
		if _staged.has(i) or i == active_enc or StoryState.flag("enc_" + enc.id) or enc.get("mill", false):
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
		if StoryState.flag("enc_" + ENCOUNTERS[i].id) or ENCOUNTERS[i].get("mill", false):
			continue
		var list: Array = []
		for s in ENCOUNTERS[i].spawn:
			list.append(_stage_one(s))
		_staged[i] = list
	if _roamers.is_empty() and not args.has("noroam"):
		for r in ROAMERS:
			var re := _stage_one([r[0], r[1]])
			re.lat = float(r[2])
			re.set_meta("roamer", true)
			_roamers.append([re, float(r[1])])


func _wake_roamers(u: float) -> void:
	for r in _roamers:
		if r.size() > 2 or not is_instance_valid(r[0]):
			continue
		var re: Enemy = r[0]
		if u >= float(r[1]) - 22.0 and u < float(r[1]) + 6.0:
			r.append(true)
			_unstage(re)
			if not re.defeated.is_connected(_on_enemy_defeated):
				re.defeated.connect(_on_enemy_defeated)
			enemies.append(re)
		elif u >= float(r[1]) + 6.0:
			r.append(true)   # ran past (respawn/teleport): leave it asleep
			re.queue_free()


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

## Kinds to warm: every encounter spawn (overridden by ChurchLevel).
func _prewarm_kinds() -> Array:
	var kinds := {}
	for enc in ENCOUNTERS:
		for sp in enc.spawn:
			kinds[sp[0]] = true
	return kinds.keys()


## Level-specific set pieces to warm (the TURN's burning beam + Nuccio placeholder in the town).
func _prewarm_extras(holder: Node3D) -> void:
	var b := _make_beam()
	beam_root = null
	b.get_parent().remove_child(b)
	holder.add_child(b)
	var nm := CharacterModel.new()
	nm.set_meta("no_cloth", true)
	holder.add_child(nm)
	nm.setup("res://assets/characters/elias/elias_modular.glb", ["Idle"])


var prewarm_done := false
var _veil: CanvasLayer


## v0.5: shader/pipeline warm-up BEHIND a loading veil. The veil (opaque, "…" in the menu's gold)
## covers the first frames while one of every enemy kind, FX variant, weapon, the TURN beam and
## Nuccio are drawn tiny in front of the camera with the level's real lights and environment, so
## their pipelines compile now instead of hitching mid-fight. The veil lifts when the warm frames
## are done (title cards then play as before).
func _prewarm() -> void:
	if args.has("noprewarm"):
		prewarm_done = true
		return
	var t0 := Time.get_ticks_msec()
	_veil = CanvasLayer.new()
	_veil.layer = 120
	_veil.name = "LoadVeil"
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.016, 0.012)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.add_child(bg)
	var lb := Label.new()
	lb.text = "…"
	lb.add_theme_font_size_override("font_size", 34)
	lb.add_theme_color_override("font_color", Color(0.85, 0.7, 0.4))
	lb.set_anchors_preset(Control.PRESET_CENTER)
	lb.position = Vector2(-400, 220)
	lb.size = Vector2(800, 60)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bg.add_child(lb)
	add_child(_veil)
	_stage_all()
	var holder := Node3D.new()
	holder.name = "Prewarm"
	add_child(holder)
	var warm: Array = []
	for k in _prewarm_kinds():
		var e := Enemy.new()
		e.name = "Prewarm_" + str(k)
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
	# FX material variants (emissive / non-emissive particles, flash light, sprite)
	Fx.burst(holder, player.global_position, Color(0.8, 0.1, 0.05), 4, 1.0, 0.3, 0.05, -9.0, true)
	Fx.burst(holder, player.global_position, Color(0.4, 0.35, 0.3), 4, 1.0, 0.3, 0.05, -9.0, false)
	Fx.flash_light(holder, player.global_position + Vector3.UP, Color(1, 0.8, 0.5), 0.01, 0.5, 0.2)
	Fx.flash_sprite(holder, player.global_position + Vector3.UP, Color(1, 0.8, 0.5), 0.2, 0.3)
	for w in [Fx.make_spear(), Fx.make_crossbow(), Fx.make_sword(), Fx.make_buckler(), Fx.make_staff()]:
		holder.add_child(w)
	_prewarm_extras(holder)
	_prewarm_place.call_deferred(holder, warm, t0)


func _prewarm_place(holder: Node3D, warm: Array, t0: int) -> void:
	var c := get_viewport().get_camera_3d()
	if c != null:
		var i := 0
		for n in holder.get_children():
			if n is Node3D:
				var nd := n as Node3D
				nd.top_level = true
				var fwd := -c.global_basis.z
				nd.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.02), c.global_position + fwd * 1.2 + c.global_basis.x * (float(i) * 0.03 - 0.1) - c.global_basis.y * 0.3)
				i += 1
		for f in 6:
			await get_tree().process_frame
	holder.queue_free()
	await get_tree().process_frame
	if is_instance_valid(_veil):
		var tw := create_tween()
		tw.tween_property(_veil.get_child(0), "modulate:a", 0.0, 0.25)
		tw.tween_callback(_veil.queue_free)
	prewarm_done = true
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
	if not StoryState.flag("slice_tomas_done") and u > TOMAS_U:
		_tomas_scene()
		return
	_stage_ahead(u)
	_wake_roamers(u)
	if active_enc < 0:
		for i in ENCOUNTERS.size():
			var enc: Dictionary = ENCOUNTERS[i]
			if StoryState.flag("enc_" + enc.id):
				continue
			if enc.get("mill", false):
				continue
			if enc.get("after_tomas", false) and not StoryState.flag("slice_tomas_done"):
				continue
			if u >= float(enc.trigger) - float(enc.get("early", 0.0)) and u <= float(enc.lock[1]):
				_start_encounter(i)
				return
	if u >= END_U and StoryState.flag("enc_captain"):
		_end_slice()


func _start_encounter(i: int) -> void:
	active_enc = i
	var enc: Dictionary = ENCOUNTERS[i]
	lock = Vector2(enc.lock[0], enc.lock[1])
	wave = 0
	_spawn_wave(i, 0)
	if enc.has("toast"):
		Game.show_toast(String(enc.toast), 2.4)
	if enc.get("demon", false):
		_legion_signs(enc)
	match enc.id:
		"remnant_piazza":
			Fx.sfx("env.bell.toll")
			Game.show_toast("Riders! In the piazza!", 2.0)
			Fx.sfx("voice.alert", rail.pos(120.0, 0.0))
		"manifestation":
			_manifestation_intro()
		"corrado":
			hud.show_boss("Corrado da Cave", "Sword for hire")
			_corrado_intro()
		"captain":
			hud.show_boss("The Masked Captain", "Of the Count's silent riders")
			gate_captain = preload("res://scripts/level/gate_captain.gd").new()
			add_child(gate_captain)
			gate_captain.start(self, boss, lock, 219.0)
		_:
			Fx.sfx("voice.alert.crossbow", rail.pos(float(enc.spawn[0][1]), 0.0))


var wave := 0

static func _wave_of(s: Array) -> int:
	return int(s[2]) if s.size() > 2 else 0


func _waves(enc: Dictionary) -> int:
	var n := 0
	for s in enc.spawn:
		n = maxi(n, _wave_of(s) + 1)
	return n


## Switch on (or build, if staging was skipped) every spawn of wave `w` of encounter `i`.
func _spawn_wave(i: int, w: int) -> void:
	var enc: Dictionary = ENCOUNTERS[i]
	var staged: Array = _staged.get(i, [])
	for si in enc.spawn.size():
		var s: Array = enc.spawn[si]
		if _wave_of(s) != w:
			continue
		var e: Enemy
		if si < staged.size() and is_instance_valid(staged[si]):
			e = staged[si]
			_unstage(e)
		else:
			e = Enemy.new()
			add_child(e)
			e.setup_enemy(self, s[0], float(s[1]), 0.0)
		if not e.defeated.is_connected(_on_enemy_defeated):
			e.defeated.connect(_on_enemy_defeated)
		enemies.append(e)
		if s[0] in ["corrado", "captain"]:
			boss = e
		if w > 0 and e.is_human():
			e.aggro = maxf(e.aggro, 30.0)   # later waves come straight for Elias


## Next wave when the current one is down (yielded men still kneel: they count as down).
func _next_wave() -> bool:
	var enc: Dictionary = ENCOUNTERS[active_enc]
	if wave + 1 >= _waves(enc):
		return false
	for e in enemies:
		if is_instance_valid(e) and e.state == "yield":
			return false   # resolve the mercy beat first
	wave += 1
	_spawn_wave(active_enc, wave)
	var wt: Array = enc.get("wave_toast", [])
	if wave - 1 < wt.size():
		Game.show_toast(String(wt[wave - 1]), 2.2)
	Fx.sfx("demon.growl" if enc.get("demon", false) else "voice.alert", player.center())
	return true


# ---------------------------------------------------------------- Legion signs (06: eyes, breathing)
## Legion is not fought in the town (it kills no one; P10 is the church). Here it is only SEEN: pairs of
## ember eyes open one by one in the facades and timbers on the far side of the lane while the larvae
## fight, blink, follow Elias, and shut when the encounter ends. Eyes are placed on real geometry
## (ray hits), never in the air.
var _eyes: Array = []

func _legion_signs(enc: Dictionary) -> void:
	var space := get_world_3d().direct_space_state
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.42, 0.12)
	var iris := StandardMaterial3D.new()
	iris.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	iris.albedo_color = Color(0.08, 0.0, 0.0)
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.5
	eye_mesh.height = 1.0
	eye_mesh.radial_segments = 12
	eye_mesh.rings = 6
	var u0: float = enc.lock[0]
	var u1: float = enc.lock[1]
	var n := 0
	var k := 0
	while n < 12 and k < 40:
		k += 1
		var u := lerpf(u0, u1, fmod(k * 0.618034, 1.0))
		var base := rail.pos(u, 0.0)
		var h := 1.8 + fmod(k * 1.37, 3.6)
		var from := base + Vector3.UP * h
		var q := PhysicsRayQueryParameters3D.create(from, from - rail.side(u) * 14.0)
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y > 0.4:
			continue
		var pair := Node3D.new()
		pair.name = "LegionEyes"
		add_child(pair)
		var nrm: Vector3 = hit.normal
		pair.global_position = (hit.position as Vector3) + nrm * 0.04
		pair.look_at(pair.global_position + nrm, Vector3.UP)
		var s := 0.7 + fmod(k * 0.41, 0.7)
		for side in [-1.0, 1.0]:
			var e := MeshInstance3D.new()
			e.mesh = eye_mesh
			e.material_override = mat
			e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			e.position = Vector3(side * 0.11 * s, 0.0, 0.0)
			e.scale = Vector3(0.12 * s, 0.0, 0.02)
			e.rotation.z = side * -0.18
			pair.add_child(e)
			var pupil := MeshInstance3D.new()
			pupil.mesh = eye_mesh
			pupil.material_override = iris
			pupil.position = Vector3(0, 0, 0.3)
			pupil.scale = Vector3(0.18, 0.9, 0.5)
			e.add_child(pupil)
			var tw := e.create_tween()
			tw.tween_interval(0.4 + n * 0.35)
			tw.tween_property(e, "scale:y", 0.045 * s, 0.5).set_trans(Tween.TRANS_SINE)
			var blink := e.create_tween().set_loops()
			blink.tween_interval(2.0 + fmod(k * 0.77, 2.5))
			blink.tween_property(e, "scale:y", 0.004, 0.08)
			blink.tween_property(e, "scale:y", 0.045 * s, 0.12)
		_eyes.append(pair)
		n += 1
	Fx.sfx("demon.breath", player.center())


func _close_eyes() -> void:
	for pair in _eyes:
		if is_instance_valid(pair):
			var tw: Tween = pair.create_tween()
			tw.tween_property(pair, "scale", Vector3(1.0, 0.0, 1.0), 0.6)
			tw.tween_callback(pair.queue_free)
	_eyes.clear()


func _process_eyes() -> void:
	# the eyes follow Elias (turn on their facade a little)
	if _eyes.is_empty() or player == null:
		return
	var t := player.center()
	for pair in _eyes:
		if is_instance_valid(pair):
			for e in pair.get_children():
				var pupil: Node3D = e.get_child(0)
				var d: Vector3 = pair.global_transform.affine_inverse() * t
				pupil.position.x = clampf(d.x * 0.05, -0.3, 0.3)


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
		# roamers only count when they fight inside this arena
		if is_instance_valid(e) and e.has_meta("roamer") and (e.u < lock.x or e.u > lock.y):
			continue
		if is_instance_valid(e) and e.state not in ["gone", "yield"]:
			return false
	for e in enemies:
		if is_instance_valid(e) and e.has_meta("roamer") and (e.u < lock.x or e.u > lock.y):
			continue
		if is_instance_valid(e) and e.state == "yield":
			return false
	return true


func _end_encounter() -> void:
	var enc: Dictionary = ENCOUNTERS[active_enc]
	StoryState.set_flag("enc_" + enc.id)
	_close_eyes()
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
		Fx.sfx("item.weapon.drop", e.center())
		if mood:
			mood.set_layer("boss", "boss_corrado_wounded", 1.5)


# ---------------------------------------------------------------- 1295 gate: THE TURN
## Corrado phase 1 is not winnable by design (a boy against a veteran). The first time Elias would
## die in phase 1, or he is at <= guard_hp_frac after guard_min_time s engaged, the fight turns:
## Nuccio cries out, the burning gate timber falls, Corrado shields his son and his sword arm is
## crushed. Then a ~3 s mercy window (strike his exposed back / wait), then phase 2 'Wounded'.
var turn_running := false
var turn_seen := false
var nuccio: CharacterModel


func death_guard(p: Player) -> bool:
	if not _boss_phase1_live():
		return false
	_start_turn.call_deferred()
	p.iframes = 999.0
	return true


func _boss_phase1_live() -> bool:
	return is_instance_valid(boss) and boss.phase == 1 and not boss.turned and not turn_running \
		and boss.state not in ["yield", "gone"] and active_enc >= 0 and ENCOUNTERS[active_enc].id == "corrado"


func _boss_turn_watch(delta: float) -> void:
	if not _boss_phase1_live() or busy:
		return
	boss.fight_t += delta
	var td: Dictionary = Enemy.boss_data().get("turn", {})
	# the turn comes when Elias is worn down, or (a skilled player who never drops) after a hard cap
	if (boss.fight_t >= float(td.get("guard_min_time", 40.0)) and player.hp <= player.max_hp * float(td.get("guard_hp_frac", 0.2))) \
			or boss.fight_t >= float(td.get("max_time", 60.0)):
		_start_turn()


func _start_turn() -> void:
	if turn_running or not is_instance_valid(boss):
		return
	turn_running = true
	busy = true
	var e := boss
	var p := player
	var td: Dictionary = Enemy.boss_data().get("turn", {})
	var skip_ok: bool = bool(td.get("skip_after_first", true)) and bool(SaveSystem.state.get("corrado_turn_seen", false))
	StoryState.set_flag("corrado_turn")
	SaveSystem.state["corrado_turn_seen"] = true
	e.state = "recover"
	e.st_t = -99.0
	e.vu = 0.0
	if mood:
		mood.set_layer("beat", "gate_beam", 0.6)
	# 1. Elias knocked down, the staff/sword skids away, Corrado raises his sword
	p.set_cutscene(true)
	p.iframes = 999.0
	p.hp = maxf(p.hp, 0.5)
	p.visual.play("Death01" if p.visual.has_clip("Death01") else "Hit_Chest", 0.08)
	var skid := Fx.make_sword()
	add_child(skid)
	skid.global_position = p.global_position + Vector3.UP * 0.1
	var away := rail.pos(p.u - signf(e.u - p.u) * 2.6, 0.4) + Vector3.UP * 0.05
	create_tween().tween_property(skid, "global_position", away, 0.5).set_ease(Tween.EASE_OUT)
	Fx.sfx("item.weapon.drop", p.center())
	var skipped := [false]
	var waitf := func(t: float) -> void:
		var k := 0.0
		while k < t and not skipped[0]:
			await get_tree().process_frame
			k += get_process_delta_time()
			if skip_ok and (Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("interact")):
				skipped[0] = true
	e._face(signf(p.u - e.u))
	e.visual.hold("Sword_Attack", 0.2, 0.05)
	await waitf.call(1.4)
	# 2. "Babbo!" Nuccio at the gate; the burning timber cracks above him
	_spawn_nuccio(e.u + signf(e.u - p.u) * 3.2)
	if not skipped[0]:
		dialogue.play_scene("act1.corrado_turn")
	Fx.sfx("env.fire.crack", rail.pos(nuccio_u, 0.0) + Vector3.UP * 4.0)
	# TOWN-V06 boss-staging lesson (Jared: "falling hazards visible overhead for seconds, no boxes
	# appearing from nowhere"): the burning beam is already hanging from the eave above the boy,
	# burning and swaying, ~2.5 s before it breaks loose.
	var fall_u: float = nuccio_u - signf(nuccio_u - e.u) * 0.6
	var beam := _make_beam()
	var hang_at := rail.pos(fall_u, 0.0)
	hang_at.y = ground_at(fall_u, 0, 0) + 4.2
	beam.global_position = hang_at
	beam.rotation = Vector3(0.0, rail_yaw(fall_u), 0.42)
	var sway := create_tween().set_loops(4)
	sway.tween_property(beam, "rotation:z", 0.52, 0.32).set_trans(Tween.TRANS_SINE)
	sway.tween_property(beam, "rotation:z", 0.40, 0.32).set_trans(Tween.TRANS_SINE)
	await waitf.call(1.0)
	Fx.sfx("env.fire.crack", hang_at)
	await waitf.call(1.2)
	if dialogue.has_method("close"):
		dialogue.close()
	# 3. Corrado turns, lunges, shields the boy; the beam falls on his sword arm and shoulder
	e._face(signf(nuccio_u - e.u))
	e.visual.play("Jog_Fwd", 0.1, 1.4)
	var to := rail.pos(nuccio_u - signf(nuccio_u - e.u) * 0.6, 0.0)
	create_tween().tween_property(e, "global_position", Vector3(to.x, e.global_position.y, to.z), 0.45)
	await waitf.call(0.5)
	e.u = nuccio_u - signf(nuccio_u - e.u) * 0.6
	sway.kill()
	var hit_at := e.center() + Vector3.UP * 0.4
	var tw := create_tween()
	tw.tween_property(beam, "global_position", Vector3(hit_at.x, ground_at(e.u, 0, 0) + 0.24, hit_at.z), 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(beam, "rotation:z", 0.14, 0.42)
	await waitf.call(0.43)
	Game.shake(0.8)
	Game.hitstop(0.12)
	Fx.sfx("env.beam.fall", hit_at)
	Fx.sfx("voice.hurt", e.center())
	Fx.burst(level_root(), hit_at, Color(1.0, 0.55, 0.15), 60, 7.0, 0.9, 0.06)
	Fx.burst(level_root(), hit_at, Color(0.35, 0.3, 0.3), 40, 2.0, 1.6, 0.12, 1.0, false)
	Fx.flash_light(self, hit_at, Color(1.0, 0.5, 0.2), 3.0, 4.0, 0.35)
	e.visual.play("Hit_Chest", 0.05, 0.8, true)
	if is_instance_valid(nuccio):
		var push := rail.pos(nuccio_u + signf(nuccio_u - e.u) * 1.6, 0.6)
		create_tween().tween_property(nuccio, "global_position", Vector3(push.x, nuccio.global_position.y, push.z), 0.35)
	e.wound(float(Enemy.boss_data().get("mercy", {}).get("wait_hp_frac", 0.5)))
	e.state = "recover"
	e.st_t = -99.0
	if not skipped[0]:
		Game.show_toast("The timber comes down on his sword arm.", 2.0)
	await waitf.call(1.0)
	# Elias rises; sword back in hand
	if is_instance_valid(skid):
		skid.queue_free()
	p.hp = maxf(p.hp, p.max_hp * float(td.get("elias_hp_after", 0.45)))
	p.hp_changed.emit(p.hp, p.max_hp)
	p.set_cutscene(false)
	p.iframes = 0.6
	turn_seen = true
	await _mercy_beat(e)
	if mood:
		mood.set_layer("beat", "", 1.2)
	e.state = "recover"
	e.st_t = 0.0
	e.cooldown = 1.2
	busy = false
	turn_running = false


var nuccio_u := 0.0


func _spawn_nuccio(u: float) -> void:
	nuccio_u = u
	if is_instance_valid(nuccio):
		return
	# placeholder until DRAW's child model lands: a boy-proportioned scaled figure (age 10)
	nuccio = CharacterModel.new()
	add_child(nuccio)
	nuccio.setup("res://assets/characters/elias/elias_modular.glb", ["Idle", "Idle_Talking"])
	nuccio.scale = Vector3.ONE * 0.74
	nuccio.global_position = rail.pos(u, 0.5)
	nuccio.snap_to_ground.call_deferred()
	nuccio.rotation.y = rail_yaw(u) + (PI if u > player.u else 0.0)
	nuccio.play("Idle")
	nuccio.name = "Nuccio"


func rail_yaw(u: float) -> float:
	var t := rail.tangent(u)
	return atan2(t.x, t.z)


func level_root() -> Node:
	return self


var beam_root: Node3D


func _make_beam() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.34, 3.6)
	mi.mesh = bm
	mi.rotation.y = PI * 0.5
	# TOWN-V06: painted oak timber (drawn wood texture), charred, not a flat untextured box
	var m: ShaderMaterial = preload("res://scripts/world/style_world.gd").material("charred_oak_beam")
	m.set_shader_parameter("pigment", Color(0.30, 0.20, 0.14))
	mi.material_override = m
	root.add_child(mi)
	for fx_x in [-1.1, 0.0, 1.2]:
		var fl := FireFX.make("torch", false, false)
		fl.position = Vector3(fx_x, 0.16, 0.0)
		root.add_child(fl)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.18)
	# small, shadowed fire light: a wide unshadowed omni blew out the dithered foreground
	# occluders into blocky white blobs (walk6 turn_sheet)
	l.light_energy = 1.4
	l.omni_range = 3.2
	l.omni_attenuation = 1.6
	l.shadow_enabled = true
	l.position = Vector3(0, 0.5, 0)
	root.add_child(l)
	beam_root = root
	var embers := CPUParticles3D.new()
	embers.amount = 40
	embers.lifetime = 1.4
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(1.6, 0.1, 0.2)
	embers.direction = Vector3.UP
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.8
	embers.gravity = Vector3(0, 0.6, 0)
	# billboarded CPU particles ignore scale_amount unless keep_scale is set: size the quad itself
	# (a 1 m quad here rendered 40 additive squares = the blocky white blob in walk6/walk7)
	embers.scale_amount_min = 0.6
	embers.scale_amount_max = 1.0
	var em := QuadMesh.new()
	em.size = Vector2(0.06, 0.06)
	var emm := StandardMaterial3D.new()
	emm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emm.billboard_keep_scale = true
	emm.vertex_color_use_as_albedo = true
	emm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var eg := Gradient.new()
	eg.set_color(0, Color(1, 1, 1, 1))
	eg.set_color(1, Color(1, 1, 1, 0))
	var egt := GradientTexture2D.new()
	egt.gradient = eg
	egt.fill = GradientTexture2D.FILL_RADIAL
	egt.fill_from = Vector2(0.5, 0.5)
	egt.fill_to = Vector2(1.0, 0.5)
	egt.width = 16
	egt.height = 16
	emm.albedo_texture = egt
	emm.albedo_color = Color(1.0, 0.55, 0.15)
	emm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	em.material = emm
	embers.mesh = em
	root.add_child(embers)
	# a freed captured light logs "Lambda capture at index 0 was freed": hold it weakly
	var lw: WeakRef = weakref(l)
	get_tree().create_timer(14.0).timeout.connect(func(): if lw.get_ref(): lw.get_ref().light_energy = 0.6)
	return root


## ~3 s: Corrado drags the boy clear, back exposed. Strike = dishonour (Nuccio sees); wait = mercy.
## No moralising UI: only the attack hint is visible, as in any fight.
func _mercy_beat(e: Enemy) -> void:
	var md: Dictionary = Enemy.boss_data().get("mercy", {})
	var window := float(md.get("window", 3.0))
	e._face(signf(nuccio_u - e.u))
	e.visual.play("Walk", 0.2, 0.6)
	var t := 0.0
	var struck := false
	while t < window:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if mercy_choice_override != "":
			struck = mercy_choice_override == "strike"
			break
		if player.state == "attack" and absf(player.u - e.u) < 2.6 and signf(e.u - player.u) == player.facing:
			struck = true
			break
	resolve_mercy_beat(e, struck)


var mercy_choice_override := ""  # tests / autotest


func resolve_mercy_beat(e: Enemy, struck: bool) -> void:
	var md: Dictionary = Enemy.boss_data().get("mercy", {})
	if struck:
		StoryState.set_flag("corrado_struck_back")
		StoryState.set_flag("nuccio_hatred")
		StoryState.add_vice(2.0)
		StoryState.log_consequence("dishonour", "corrado", "struck_back_shielding_son", LEVEL_ID, {"witnesses": ["nuccio"]})
		if StoryState.has_method("change_rel"):
			StoryState.change_rel("nuccio", -3)
		e.hp = e.max_hp * float(md.get("strike_hp_frac", 0.3))
		Fx.sfx("hit.flesh", e.center())
		Fx.burst(self, e.center(), Color(0.5, 0.05, 0.03), 8, 3.0, 0.4, 0.04, -9.0, false)
		e.visual.play("Hit_Chest", 0.05, 1.0, true)
	else:
		StoryState.set_flag("corrado_waited")
		StoryState.add_virtue("charity", 2.0)
		StoryState.karma["mercy"] = int(StoryState.karma.get("mercy", 0)) + 1
		StoryState.log_consequence("mercy_context", "corrado", "let_him_save_son", LEVEL_ID, {"witnesses": ["nuccio"]})
	if is_instance_valid(nuccio):
		nuccio.visible = false   # the boy is clear, behind the gate post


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
		if how == "bound":
			StoryState.set_flag("corrado_bound")
		Game.show_toast("Corrado rises, his arm hanging, and takes his boy's hand. \"I owe you a son.\"", 3.2)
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
	Fx.flash_sprite(self, at + Vector3.UP * 0.6, Color(1, 1, 1), 2.6, 0.45, Fx.HOLY_TEX)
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
	await hud.title_card(StoryDates.prologue("town_card_place", "Monteriggioni"), StoryDates.prologue("town_card_date", "Lent"), 3.6)
	StoryState.set_flag("slice_intro_seen")
	player.set_cutscene(false)
	busy = false
	Game.show_toast(Devices.hint("{move} to walk   {jump} jump   {attack} strike   {guard} buckler: block, or deflect just before a hit   {roll} roll"), 5.0)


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
	hud.card("THE SWORD", Devices.hint("A three-strike chain. {heavy} thrusts. {guard} raises your buckler: it blocks blows from the front. Raise it just before a hit to deflect and stagger the foe. Blows that flash red cannot be blocked: roll."))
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
	if is_instance_valid(gate_captain):
		if is_instance_valid(gate_captain.corrado):
			gate_captain.corrado.queue_free()
		gate_captain.queue_free()
	gate_captain = null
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
	# 1295 Option A end (demo-progression): Elias won the fight at the gate, but not in time. The
	# captain hands Mira to the grey-horse rider; the torches vanish into the fields; Elias falls
	# in the burning hay. Corrado lowered his sword and rode off (he is met again at the 1300 mill).
	Music.beat("endcard")   # music pass v0.6: end-card cue (Music.BEATS)
	await hud.end_card("The torches go out into the fields with Mira.", "Elias falls in the burning hay at the gate.", 4.5)
	await hud.end_card(StoryDates.time_skip("card", "Five years later."), "End of the demo", 4.0)
	SaveSystem.save_slot(SaveSystem.active_slot, "manual")
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _exit_tree() -> void:
	if is_instance_valid(ambience_handle):
		SfxManager.get_instance().stop(ambience_handle, 0.0)
	Game.in_run = false
	Game.level = null
	Game.player = null
	Engine.time_scale = 1.0
