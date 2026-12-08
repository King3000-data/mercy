class_name ChurchLevel
extends SliceLevel
## v0.5 PROLOGUE: the parish church of Santa Maria Assunta, Monteriggioni, Thursday in the second
## week of Lent (10 March 1295; Easter fell on 3 April, so this is before Passiontide: images are
## NOT veiled). Played before the street slice. Beats (docs/design/15-demo-spec.md, game/v3/church.js):
##   Lenten ferial Mass ends ("Benedicamus Domino" - no "Ite missa est" in Lent) -> Mira at her
##   mother's votive candle -> Tomas and the mason's mark on the aumbry -> optional confession to
##   Father Anselm (1295: no confessional box - priest seated, penitent kneeling beside him) ->
##   prayer before the altar (Adoramus te) -> the bell tolls, deceived shepherds break in; Anselm consumes the Hosts; Tomas falls; Mira is taken ->
##   fight (buckler tutorial) -> Anselm sends Elias to the Porta Franca -> the street slice.
## Liturgical furniture per docs/church-accuracy.md: stone altar with a VIOLET Lenten frontal, the
## hanging Tuscan crucifix (Christus patiens, 3 nails, feet right over left, head to His right,
## perizoma, side wound, INRI titulus, no crown of thorns), the Blessed Sacrament reserved in a wall
## aumbry with an oil lamp burning before it, beeswax candles, holy-water stoup at the door, open
## nave without pews, timber trussed roof. Single straight rail along +X; the camera looks from +Z.

const LEN := 36.0
const DOOR_U := 2.0
const STOUP_U := 3.6
const ROPE_U := 1.2
const MIRA_U := 10.5
const TOMAS_AT := 15.0
const ANSELM_U := 21.0
const AUMBRY_U := 27.2
const STEP_U := 26.0
const ALTAR_U := 31.0
const PRAY_U := 29.0

var anselm: CharacterModel
var mira: CharacterModel
var tomas_npc: CharacterModel
var talked := {}
var stage := "explore"   # explore -> bell -> fight -> after -> leaving
var confessed := false
var candle_lights: Array = []
var sanctuary_lamp: OmniLight3D
var sanctuary_flame: MeshInstance3D
var _flick_t := 0.0
var _church_ended := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() == 2 else "1"
	Game.level = self
	Game.in_run = true
	if SaveSystem.state.is_empty():
		SaveSystem.new_game(1, "normal")
	_build_church()
	_build_player()
	player.u = float(args.get("warp", DOOR_U + 1.0))
	player.y = ground_at(player.u, 0.0, 0.0)
	player.facing = 1.0
	cam_u = player.u
	_build_camera()
	cam.set_meta("ortho_size", 7.5)   # tight interior (bc-style-research 3.5)
	_build_ui()
	_build_people()
	_prewarm()   # v0.5: spearmen, FX, weapons compiled behind the load veil
	u_min = 0.6
	u_max = LEN - 2.2
	set_audio_space("church")
	Music.request("zone", "church")
	SaveSystem.state["location"] = "Santa Maria Assunta, Monteriggioni"
	SaveSystem.state["chapter"] = "Prologue: The lamp before the Lord"
	SaveSystem.state["date_label"] = StoryDates.prologue("save_date_label", "Lent")
	_intro.call_deferred()
	if args.has("autotest") or args.has("churchtest"):
		auto = preload("res://scripts/debug/church_autotest.gd").new()
		add_child(auto)


# ------------------------------------------------------------------ build

func _m(c: Color, rough := 1.0, emit := Color(0, 0, 0), e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = e
	return m


func _box(parent: Node, size: Vector3, pos: Vector3, mat: Material, col := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _cyl(parent: Node, r: float, h: float, pos: Vector3, mat: Material, r2 := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r if r2 < 0.0 else r2
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _candle(parent: Node, pos: Vector3, h := 0.34, light := true) -> void:
	_cyl(parent, 0.028, h, pos + Vector3(0, h * 0.5, 0), _m(Color(0.93, 0.86, 0.66)))   # beeswax
	var fl := _cyl(parent, 0.012, 0.06, pos + Vector3(0, h + 0.035, 0), _m(Color(1, 0.8, 0.4), 1.0, Color(1.0, 0.72, 0.3), 6.0), 0.02)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = 0.9
		l.omni_range = 4.5
		l.position = pos + Vector3(0, h + 0.12, 0)
		parent.add_child(l)
		candle_lights.append(l)


func _build_church() -> void:
	var pts := PackedVector3Array([Vector3(0, 0, 0), Vector3(LEN, 0, 0)])
	rail = Rail.new(pts)
	var root := Node3D.new()
	root.name = "Church"
	add_child(root)
	env = root
	var stone: Material = _m(Color(0.80, 0.70, 0.55))        # travertine
	var stone_dk: Material = _m(Color(0.62, 0.53, 0.42))
	var floor_m: Material = _m(Color(0.66, 0.52, 0.40))      # cotto tiles
	var wood: Material = _m(Color(0.40, 0.27, 0.17))
	var iron := _m(Color(0.20, 0.19, 0.20), 0.6)
	var plaster: Material = _m(Color(0.86, 0.79, 0.66))
	# v0.5 lead review: the interior read as an untextured blockout. Use the town's own drawn
	# pigment materials (hand-painted tileable stone / lime plaster / timber / paving) so the
	# church sits in the same painted world, then frescoes, gold and coloured light on top.
	const SW := preload("res://scripts/world/style_world.gd")
	stone = SW.material("church_pietra")
	(stone as ShaderMaterial).set_shader_parameter("pigment", Color("b39a78"))
	stone_dk = SW.material("church_pietra_dk")
	(stone_dk as ShaderMaterial).set_shader_parameter("pigment", Color("8c7458"))
	floor_m = SW.material("church_piazza_floor")
	(floor_m as ShaderMaterial).set_shader_parameter("pigment", Color("a07e60"))
	wood = SW.material("church_chestnut_wood")
	plaster = SW.material("church_intonaco")
	(plaster as ShaderMaterial).set_shader_parameter("pigment", Color("a07c58"))
	# floor, nave walls, west front, apse
	_box(root, Vector3(LEN + 4.0, 0.4, 10.0), Vector3(LEN * 0.5, -0.2, 0.0), floor_m, true)
	_box(root, Vector3(LEN + 4.0, 10.0, 0.6), Vector3(LEN * 0.5, 5.0, -4.3), plaster)
	_box(root, Vector3(LEN + 4.0, 1.1, 0.7), Vector3(LEN * 0.5, 0.55, -4.25), stone)          # stone dado
	# v0.5 (Jared): the end walls were pale slabs covering a quarter of the screen. They are now
	# dark framing piers: a simple near-black silhouette with a warm rim, BC-style foreground.
	var sil := _m(Color(0.075, 0.055, 0.05))
	var rim := _m(Color(0.42, 0.25, 0.14), 1.0, Color(0.55, 0.30, 0.12), 0.35)
	_box(root, Vector3(0.8, 10.0, 10.0), Vector3(-0.4, 5.0, 0.0), sil, true)                   # west front
	_box(root, Vector3(0.8, 10.0, 10.0), Vector3(LEN + 0.6, 5.0, 0.0), sil, true)              # east end
	for ex in [0.02, LEN + 0.18]:
		_box(root, Vector3(0.05, 10.0, 0.05), Vector3(ex, 5.0, -3.9), rim)                         # rim where pier meets wall
	# chancel step and sanctuary floor
	_box(root, Vector3(LEN - STEP_U + 1.0, 0.18, 9.0), Vector3((STEP_U + LEN + 1.0) * 0.5, 0.09, -0.5), stone_dk)
	# pilasters and transverse arches (Romanesque-Gothic single nave, travertine)
	for x in [6.0, 13.0, 20.0, 26.0]:
		_box(root, Vector3(0.9, 8.4, 0.7), Vector3(x, 4.2, -3.75), stone)
		_box(root, Vector3(1.1, 0.35, 0.9), Vector3(x, 8.4, -3.7), stone_dk)
	# lancet windows: deep splay, warm Lenten daylight
	var glass := [Color(1.0, 0.72, 0.36), Color(0.45, 0.62, 1.0), Color(1.0, 0.42, 0.36), Color(0.55, 0.9, 0.6), Color(1.0, 0.78, 0.4)]
	var wi := 0
	for x in [3.0, 9.5, 16.5, 23.0, 33.2]:
		var gc: Color = glass[wi % glass.size()]
		wi += 1
		_lancet(root, x, gc, stone_dk)
	# timber trussed roof (tie beams + rafters)
	for x in range(2, int(LEN) + 1, 4):
		_box(root, Vector3(0.28, 0.32, 9.0), Vector3(x, 9.1, -0.3), wood)
		_box(root, Vector3(0.2, 1.8, 0.24), Vector3(x, 9.9, -0.3), wood)
	_box(root, Vector3(LEN + 2.0, 0.3, 0.3), Vector3(LEN * 0.5, 10.7, -0.3), wood)
	# west door (open, daylight beyond) and holy-water stoup
	_west_door(root, wood, iron)
	# holy-water stoup: red Verona marble basin on a carved white column, gilt ring
	var rosso := _m(Color(0.62, 0.24, 0.18), 0.5)
	var marble := _m(Color(0.88, 0.82, 0.72), 0.5)
	_cyl(root, 0.2, 0.08, Vector3(STOUP_U, 0.04, -1.6), rosso)
	_cyl(root, 0.075, 0.86, Vector3(STOUP_U, 0.47, -1.6), marble)
	_cyl(root, 0.1, 0.05, Vector3(STOUP_U, 0.88, -1.6), _gold())
	_cyl(root, 0.29, 0.22, Vector3(STOUP_U, 1.01, -1.6), rosso, 0.15)
	_cyl(root, 0.3, 0.03, Vector3(STOUP_U, 1.12, -1.6), marble)
	_cyl(root, 0.24, 0.02, Vector3(STOUP_U, 1.125, -1.6), _m(Color(0.42, 0.62, 0.74), 0.2, Color(0.5, 0.7, 0.8), 0.25))
	# bell-tower base: rope hanging through the vault
	var hemp := _m(Color(0.66, 0.52, 0.32))
	_cyl(root, 0.022, 7.6, Vector3(ROPE_U, 5.6, -3.55), hemp).name = "BellRope"
	for k in 6:   # sally: red / white / blue woollen grip
		var sc: Color = [Color(0.7, 0.12, 0.1), Color(0.92, 0.88, 0.8), Color(0.18, 0.26, 0.6)][k % 3]
		_cyl(root, 0.05, 0.12, Vector3(ROPE_U, 1.55 + k * 0.12, -3.55), _m(sc))
	_cyl(root, 0.022, 0.5, Vector3(ROPE_U, 1.25, -3.55), hemp)
	var tail := _cyl(root, 0.02, 0.5, Vector3(ROPE_U + 0.18, 1.0, -3.55), hemp)
	tail.rotation.z = 1.2
	# Mira's mother's votive candles before Our Lady's side altar (fresco of the Virgin, not veiled)
	_box(root, Vector3(1.6, 0.9, 0.7), Vector3(MIRA_U + 0.4, 0.45, -3.55), stone)
	_madonna_panel(root, Vector3(MIRA_U + 0.4, 2.45, -3.93))
	var stand := Node3D.new()
	stand.position = Vector3(MIRA_U - 0.6, 0.0, -2.9)
	root.add_child(stand)
	_cyl(stand, 0.04, 1.0, Vector3(0, 0.5, 0), iron)
	_box(stand, Vector3(0.7, 0.04, 0.3), Vector3(0, 1.0, 0), iron)
	for i in 4:
		_candle(stand, Vector3(-0.25 + i * 0.17, 1.02, 0.0), 0.16 + 0.04 * (i % 2), i == 1)
	# Father Anselm's chair (confession is heard in the open church in 1300; no confessional box)
	var chair := Node3D.new()
	chair.position = Vector3(ANSELM_U + 0.9, 0, -2.3)
	root.add_child(chair)
	_box(chair, Vector3(0.6, 0.06, 0.55), Vector3(0, 0.5, 0), wood)
	for sx in [-0.26, 0.26]:
		for sz in [-0.22, 0.22]:
			_box(chair, Vector3(0.05, 0.5, 0.05), Vector3(sx, 0.25, sz), wood)
	_box(chair, Vector3(0.06, 0.6, 0.55), Vector3(0.28, 0.85, 0), wood)
	# aumbry: wall tabernacle with an iron grille door and the mason's mark; oil lamp before it
	_box(root, Vector3(0.9, 1.1, 0.25), Vector3(AUMBRY_U, 1.75, -3.92), stone_dk)
	_box(root, Vector3(0.62, 0.78, 0.06), Vector3(AUMBRY_U, 1.75, -3.78), iron)
	var mark := Label3D.new()
	mark.text = "⌐ ∟"
	mark.font_size = 40
	mark.pixel_size = 0.004
	mark.modulate = Color(0.25, 0.2, 0.16)
	mark.position = Vector3(AUMBRY_U + 0.38, 2.24, -3.78)
	mark.name = "MasonMark"
	root.add_child(mark)
	var lamp := Node3D.new()
	lamp.position = Vector3(AUMBRY_U - 0.3, 2.9, -3.2)
	root.add_child(lamp)
	_cyl(lamp, 0.005, 2.6, Vector3(0, 1.3, 0), iron)
	_cyl(lamp, 0.09, 0.16, Vector3(0, 0, 0), _m(Color(0.75, 0.16, 0.10), 0.3, Color(0.9, 0.25, 0.1), 2.5), 0.05)
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.45, 0.25)
	ll.light_energy = 1.1
	ll.omni_range = 3.5
	lamp.add_child(ll)
	candle_lights.append(ll)
	sanctuary_lamp = ll
	sanctuary_flame = lamp.get_child(lamp.get_child_count() - 2) as MeshInstance3D
	# the altar: stone mensa, VIOLET Lenten frontal (antependium), linen cloth, two beeswax candles
	var altar := Node3D.new()
	altar.name = "Altar"
	altar.position = Vector3(ALTAR_U, 0.18, -1.6)
	root.add_child(altar)
	_box(altar, Vector3(1.1, 1.0, 2.2), Vector3(0, 0.5, 0), stone)
	_box(altar, Vector3(1.24, 0.08, 2.36), Vector3(0, 1.04, 0), stone_dk)                       # mensa
	var violet := _m(Color(0.36, 0.20, 0.44))
	violet.resource_name = "LentenViolet"
	_box(altar, Vector3(0.04, 0.94, 2.1), Vector3(-0.58, 0.5, 0), violet).name = "Antependium"   # nave face
	_box(altar, Vector3(1.0, 0.94, 0.04), Vector3(0, 0.5, 1.12), violet)                         # camera face
	_box(altar, Vector3(1.28, 0.02, 2.4), Vector3(0, 1.09, 0), _m(Color(0.95, 0.93, 0.86)))       # linen
	for z in [-0.75, 0.75]:
		_cyl(altar, 0.07, 0.04, Vector3(-0.1, 1.12, z), iron)
		_cyl(altar, 0.018, 0.3, Vector3(-0.1, 1.28, z), iron)
		_candle(altar, Vector3(-0.1, 1.42, z), 0.36)
	# the hanging crucifix above the altar (Tuscan croce, c.1300)
	var cross := Node3D.new()
	cross.name = "AltarCrucifix"
	cross.position = Vector3(ALTAR_U - 0.6, 1.95, -1.6)
	cross.rotation.y = -0.45   # corpus turned toward the nave but readable from the side camera
	root.add_child(cross)
	_box(cross, Vector3(0.16, 2.9, 0.08), Vector3(0, 1.2, -0.06), wood)
	_box(cross, Vector3(1.8, 0.16, 0.08), Vector3(0, 1.9, -0.06), wood)
	var tit := Label3D.new()
	tit.text = "I·N·R·I"
	tit.font_size = 36
	tit.pixel_size = 0.004
	tit.modulate = Color(0.85, 0.12, 0.10)
	tit.outline_size = 0
	tit.position = Vector3(0, 2.52, 0)
	tit.name = "Titulus"
	_box(cross, Vector3(0.5, 0.18, 0.03), Vector3(0, 2.52, -0.02), _m(Color(0.93, 0.88, 0.74)))
	cross.add_child(tit)
	var corpus: Node3D = preload("res://scripts/world/crucifix.gd").corpus(cross, 1.15)
	corpus.position = Vector3(0, 1.83, 0.0)  # hands on the crossbar
	cross.add_child(corpus)
	for s in [-1.0, 1.0]:
		_cyl(root, 0.006, 4.6, Vector3(ALTAR_U - 0.6, 6.6, -1.6 + s * 0.8), iron)
	_dress_church(root, wood)
	# lighting: cool Lenten daylight through the lancets, warm candle pools, soft fill (no black voids)
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.12, 0.09, 0.10)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.52, 0.40, 0.46)
	e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.18
	e.adjustment_contrast = 1.14
	e.fog_enabled = true
	e.fog_light_color = Color(0.42, 0.26, 0.24)
	e.fog_density = 0.0035
	world_env.environment = e
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.80, 0.56)
	sun.light_energy = 0.5
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-38, -28, 0)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.55, 0.55, 0.92)
	fill.light_energy = 0.28
	fill.rotation_degrees = Vector3(-20, 160, 0)
	add_child(fill)
	# v0.5 scene moods: dawn Mass gold/rose/jewel; prayer blooms white-gold; the attack turns ember-red
	mood = MoodDirector.new()
	add_child(mood)
	mood.bind(e, sun, fill)
	mood.set_layer("base", "church_dawn_mass", 0.01)


const CH_ART := "res://assets/environment/church/"


func _tex(n: String) -> Texture2D:
	var path := CH_ART + n
	return load(path) if ResourceLoader.exists(path) else null


func _gold() -> StandardMaterial3D:
	var g := _m(Color(0.93, 0.70, 0.28), 0.35, Color(1.0, 0.72, 0.30), 0.35)
	g.metallic = 0.6
	g.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return g


## A textured, softly self-lit painted surface (fresco / panel). QuadMesh faces the nave camera.
func _painting(parent: Node, tex: Texture2D, size: Vector2, pos: Vector3, uv_scale := Vector2.ONE, uv_off := Vector2.ZERO, glow := 0.22) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1)
	m.uv1_offset = Vector3(uv_off.x, uv_off.y, 0)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _frame(parent: Node, size: Vector2, pos: Vector3, mat: Material, w := 0.1) -> void:
	_box(parent, Vector3(size.x + w * 2.0, w, 0.06), pos + Vector3(0, size.y * 0.5 + w * 0.5, 0.02), mat)
	_box(parent, Vector3(size.x + w * 2.0, w, 0.06), pos + Vector3(0, -size.y * 0.5 - w * 0.5, 0.02), mat)
	_box(parent, Vector3(w, size.y, 0.06), pos + Vector3(-size.x * 0.5 - w * 0.5, 0, 0.02), mat)
	_box(parent, Vector3(w, size.y, 0.06), pos + Vector3(size.x * 0.5 + w * 0.5, 0, 0.02), mat)


## Mira's side altar: a gilded Madonna panel (tavola) hung from an iron hook on two cords.
func _madonna_panel(root: Node, at: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "MadonnaFresco"
	holder.position = at
	root.add_child(holder)
	var gold := _gold()
	var size := Vector2(1.15, 1.5)
	var t := _tex("madonna_panel.png")
	if t == null:
		t = _tex("apse_fresco.png")
	if t:
		_painting(holder, t, size, Vector3(0, 0, 0.05), Vector2(0.42, 0.9), Vector2(0.29, 0.03), 0.3).name = "MadonnaPanel"
	else:
		_box(holder, Vector3(size.x, size.y, 0.04), Vector3(0, 0, 0.03), _m(Color(0.20, 0.27, 0.55)))
	_box(holder, Vector3(size.x + 0.04, size.y + 0.04, 0.04), Vector3(0, 0, 0.0), _m(Color(0.35, 0.2, 0.12)))  # panel board
	_frame(holder, size, Vector3(0, 0, 0.04), gold, 0.09)
	# gabled top (cuspide) in gold, as on Tuscan altar panels
	var cusp := _box(holder, Vector3(0.62, 0.62, 0.05), Vector3(0, size.y * 0.5 + 0.12, 0.03), gold)
	cusp.rotation.z = PI * 0.25
	cusp.scale = Vector3(1.0, 1.0, 1.0)
	# iron hook in the wall and two cords to the frame
	_box(holder, Vector3(0.06, 0.06, 0.12), Vector3(0, size.y * 0.5 + 0.75, 0.0), _m(Color(0.16, 0.15, 0.16)))
	for sx in [-1.0, 1.0]:
		var cord := _box(holder, Vector3(0.018, 0.62, 0.018), Vector3(sx * 0.26, size.y * 0.5 + 0.44, 0.03), _m(Color(0.42, 0.30, 0.18)))
		cord.rotation.z = -sx * 0.62


## v0.5 (Jared: "stained glasses"): tall lancet in c.1300 medallion glass (Assisi/Chartres manner),
## deep splay, coloured shaft of light falling across the floor, dust motes drifting in the beam.
func _lancet(root: Node, x: float, tint: Color, splay: Material) -> void:
	var glass_t := _tex("stained_glass.png")
	_box(root, Vector3(1.25, 3.2, 0.12), Vector3(x, 5.35, -4.02), _m(Color(0.16, 0.11, 0.10)))   # dark splay
	_box(root, Vector3(1.4, 0.18, 0.2), Vector3(x, 3.72, -3.95), splay)                              # sill
	if glass_t:
		var w := _painting(root, glass_t, Vector2(0.95, 2.85), Vector3(x, 5.3, -3.94), Vector2.ONE, Vector2.ZERO, 1.9)
		w.name = "StainedGlass"
		(w.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		_box(root, Vector3(0.62, 2.5, 0.08), Vector3(x, 5.8, -3.98), _m(tint, 1.0, tint, 2.6))
	# pointed arch head in stone
	for sx in [-1.0, 1.0]:
		var a := _box(root, Vector3(0.16, 0.85, 0.16), Vector3(x + sx * 0.3, 6.95, -3.9), splay)
		a.rotation.z = sx * 0.55
	# coloured light: a soft spot from the window down across the nave floor and the figures
	var sl := SpotLight3D.new()
	sl.light_color = tint.lerp(Color(1.0, 0.85, 0.6), 0.25)
	sl.light_energy = 3.0
	sl.spot_range = 13.0
	sl.spot_angle = 16.0
	sl.spot_attenuation = 0.7
	sl.shadow_enabled = false
	sl.position = Vector3(x, 6.0, -3.7)
	sl.rotation = Vector3(-0.72, 0.0, 0.0)
	sl.name = "GlassLight"
	root.add_child(sl)
	_sunbeam(root, x, tint)
	_motes(root, Vector3(x + 0.0, 3.0, -1.9))


func _motes(root: Node, at: Vector3) -> void:
	var pp := GPUParticles3D.new()
	pp.amount = 28
	pp.lifetime = 7.0
	pp.preprocess = 7.0
	pp.visibility_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 6, 4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.7, 2.6, 0.9)
	pm.gravity = Vector3(0, -0.01, 0)
	pm.direction = Vector3(0.3, 0.2, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.07
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.3
	pm.turbulence_noise_speed_random = 0.2
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 1))
	fade.add_point(0.7, Color(1, 1, 1, 1))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	pp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.025)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.vertex_color_use_as_albedo = true
	mm.albedo_color = Color(1.0, 0.86, 0.55, 0.7)
	q.material = mm
	pp.draw_pass_1 = q
	pp.position = at
	pp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pp.name = "DustMotes"
	root.add_child(pp)


func _halo(parent: Node, pos: Vector3, col: Color, size := 0.9) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.25, Color(1, 1, 1, 0.45))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = gt
	m.albedo_color = Color(col.r, col.g, col.b, 0.55)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.name = "Halo"
	parent.add_child(mi)


## Hanging oil lamp (cesendello): glass beaker on three chains from the tie beam, warm halo.
func _cesendello(root: Node, at: Vector3, iron: Material) -> void:
	var n := Node3D.new()
	n.position = at
	n.name = "Cesendello"
	root.add_child(n)
	_cyl(n, 0.008, 9.0 - at.y, Vector3(0, (9.0 - at.y) * 0.5 + 0.35, 0), iron)
	for k in 3:
		var a := TAU * k / 3.0
		var c := _cyl(n, 0.005, 0.42, Vector3(cos(a) * 0.06, 0.2, sin(a) * 0.06), iron)
		c.rotation = Vector3(sin(a) * 0.28, 0, -cos(a) * 0.28)
	_cyl(n, 0.13, 0.03, Vector3(0, 0.0, 0), _gold())
	var glassm := _m(Color(0.95, 0.75, 0.42), 0.2, Color(1.0, 0.62, 0.25), 2.2)
	_cyl(n, 0.1, 0.26, Vector3(0, -0.14, 0), glassm, 0.035)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.36)
	l.light_energy = 1.3
	l.omni_range = 4.2
	l.position = Vector3(0, -0.12, 0)
	n.add_child(l)
	candle_lights.append(l)
	_halo(n, Vector3(0, -0.12, 0.05), Color(1.0, 0.7, 0.35), 1.1)


func _west_door(root: Node, wood: Material, iron: Material) -> void:
	var d := Node3D.new()
	d.position = Vector3(DOOR_U - 0.2, 0, -3.93)
	d.name = "WestDoor"
	root.add_child(d)
	_box(d, Vector3(1.7, 3.0, 0.1), Vector3(0, 1.5, -0.08), _m(Color(0.14, 0.09, 0.07)))   # reveal
	_box(d, Vector3(1.4, 2.6, 0.08), Vector3(0, 1.3, 0.0), _m(Color(0.42, 0.24, 0.13)))     # planks
	for k in 5:
		_box(d, Vector3(0.02, 2.6, 0.09), Vector3(-0.56 + k * 0.28, 1.3, 0.01), _m(Color(0.28, 0.16, 0.09)))
	for hy in [0.6, 2.0]:
		_box(d, Vector3(1.3, 0.06, 0.1), Vector3(0, hy, 0.03), iron)
	# daylight spilling under and through the gap: warm, not a glowing slab
	var spill := OmniLight3D.new()
	spill.light_color = Color(1.0, 0.86, 0.62)
	spill.light_energy = 0.8
	spill.omni_range = 3.0
	spill.position = Vector3(0, 0.4, 0.6)
	d.add_child(spill)


func _sunbeam(root: Node, x: float, tint: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 7.2)
	mi.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.25, Color(1, 1, 1, 1.0))
	g.add_point(0.8, Color(1, 1, 1, 0.55))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 1)
	gt.fill_to = Vector2(0, 0)
	gt.width = 4
	gt.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = gt
	m.albedo_color = Color(1.0, 0.86, 0.6).lerp(tint, 0.7) * Color(1, 1, 1, 0.12)
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x + 1.6, 3.0, -2.5)
	mi.rotation = Vector3(-0.42, 0.0, 0.5)
	mi.name = "Sunbeam"
	root.add_child(mi)


## Frescoes, gilded border bands, the apse Madonna, wall benches, more candle glow.
func _dress_church(root: Node, wood: Material) -> void:
	var gold := _gold()
	var red := _m(Color(0.58, 0.16, 0.12))
	var ochre := _m(Color(0.80, 0.58, 0.26))
	# painted border bands (red-ochre-gold) above the dado and under the windows
	_box(root, Vector3(LEN + 4.0, 0.14, 0.05), Vector3(LEN * 0.5, 1.18, -3.97), red)
	_box(root, Vector3(LEN + 4.0, 0.05, 0.05), Vector3(LEN * 0.5, 1.28, -3.96), gold)
	_box(root, Vector3(LEN + 4.0, 0.16, 0.05), Vector3(LEN * 0.5, 4.38, -3.97), red)
	_box(root, Vector3(LEN + 4.0, 0.06, 0.05), Vector3(LEN * 0.5, 4.5, -3.96), ochre)
	# saints frescoes in the bays (hand-painted; plausible c.1300 Tuscan programme)
	var saints := _tex("saints_fresco.png")
	if saints:
		_painting(root, saints, Vector2(2.2, 2.75), Vector3(3.0, 2.78, -3.95), Vector2(0.4, 1), Vector2(0.0, 0)).name = "FrescoSaints1"
		_painting(root, saints, Vector2(2.2, 2.75), Vector3(7.7, 2.78, -3.95), Vector2(0.4, 1), Vector2(0.6, 0)).name = "FrescoSaints2"
		_painting(root, saints, Vector2(5.4, 2.7), Vector3(17.0, 2.78, -3.95)).name = "FrescoSaints3"
		_painting(root, saints, Vector2(2.2, 2.75), Vector3(23.6, 2.78, -3.95), Vector2(0.4, 1), Vector2(0.2, 0)).name = "FrescoSaints4"
	# apse: a deep painted niche behind the altar with the Virgin and Child on gold
	var apse := _tex("apse_fresco.png")
	var ax := ALTAR_U + 0.4
	_box(root, Vector3(5.6, 6.4, 0.2), Vector3(ax, 4.4, -3.92), _m(Color(0.36, 0.12, 0.10)))   # apse ground, Pompeian red
	if apse:
		_painting(root, apse, Vector2(5.4, 3.04), Vector3(ax, 5.25, -3.8), Vector2.ONE, Vector2.ZERO, 0.34).name = "ApseFresco"
	_frame(root, Vector2(5.4, 3.04), Vector3(ax, 5.25, -3.81), gold, 0.12)
	# rounded arch over the apse (voussoirs in alternating stone and red)
	for i in 13:
		var a := PI * float(i) / 12.0
		var v := _box(root, Vector3(0.5, 0.26, 0.24), Vector3(ax + cos(a) * 2.95, 7.1 + sin(a) * 1.3, -3.7), stone_for(i, red))
		v.rotation.z = a + PI * 0.5
	var iron := _m(Color(0.20, 0.19, 0.20), 0.6)
	# painted timber ceiling: lapis with gilt stars, carried down the top of the walls as a frieze
	var stars := _tex("ceiling_stars.png")
	if stars:
		_painting(root, stars, Vector2(LEN + 2.0, 1.6), Vector3(LEN * 0.5, 8.0, -3.96), Vector2((LEN + 2.0) / 3.2, 0.5), Vector2.ZERO, 0.15).name = "StarFrieze"
		var ceil := _painting(root, stars, Vector2(LEN + 2.0, 9.0), Vector3(LEN * 0.5, 10.6, -0.3), Vector2((LEN + 2.0) / 3.2, 9.0 / 3.2), Vector2.ZERO, 0.12)
		ceil.rotation.x = PI * 0.5
		ceil.name = "StarCeiling"
	_box(root, Vector3(LEN + 2.0, 0.12, 0.08), Vector3(LEN * 0.5, 7.16, -3.93), gold)
	# cosmatesque pavement in the sanctuary
	var cos_t := _tex("cosmati_floor.png")
	if cos_t:
		var fl := _painting(root, cos_t, Vector2(LEN - STEP_U + 0.6, 6.0), Vector3((STEP_U + LEN + 0.6) * 0.5, 0.185, -1.0), Vector2((LEN - STEP_U + 0.6) / 2.5, 6.0 / 2.5), Vector2.ZERO, 0.08)
		fl.rotation.x = -PI * 0.5
		fl.name = "CosmatiFloor"
	# gilded dossal (Sienese altarpiece) standing on the altar's back edge
	var dossal := _tex("dossal.png")
	if dossal:
		_painting(root, dossal, Vector2(2.7, 1.2), Vector3(ALTAR_U + 0.35, 1.95, -2.75), Vector2.ONE, Vector2.ZERO, 0.32).name = "Dossal"
		_frame(root, Vector2(2.7, 1.2), Vector3(ALTAR_U + 0.35, 1.95, -2.76), gold, 0.07)
	# hanging oil lamps down the nave, and a halo on the sanctuary lamp
	for lx in [5.0, 11.8, 18.8, 24.0]:
		_cesendello(root, Vector3(lx, 3.3, -2.9), iron)
	_halo(root, Vector3(AUMBRY_U - 0.3, 2.9, -3.15), Color(1.0, 0.4, 0.2), 0.8)
	# confraternity banners on the piers (crimson silk, gold cross)
	var ban := _tex("banner_cross.png")
	if ban:
		for bx in [13.0, 20.0]:
			var bn := _painting(root, ban, Vector2(0.8, 2.0), Vector3(bx, 5.2, -3.35), Vector2.ONE, Vector2.ZERO, 0.2)
			var bm := bn.material_override as StandardMaterial3D
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			_box(root, Vector3(1.0, 0.04, 0.04), Vector3(bx, 6.22, -3.35), gold)
			bn.name = "Banner"
	# benches along the wall (no pews in 1300)
	for bx in [5.0, 18.6]:
		var b := Node3D.new()
		b.position = Vector3(bx, 0, -3.55)
		root.add_child(b)
		var walnut := _m(Color(0.40, 0.22, 0.12))
		var worn := _m(Color(0.62, 0.40, 0.22))
		_box(b, Vector3(1.8, 0.08, 0.36), Vector3(0, 0.46, 0), walnut)
		_box(b, Vector3(1.8, 0.02, 0.36), Vector3(0, 0.505, 0), worn)
		_box(b, Vector3(1.7, 0.06, 0.04), Vector3(0, 0.3, 0.15), walnut)
		for lx in [-0.78, 0.78]:
			_box(b, Vector3(0.08, 0.46, 0.34), Vector3(lx, 0.23, 0), walnut)
			_box(b, Vector3(0.1, 0.06, 0.38), Vector3(lx, 0.03, 0), worn)
	# votive candles on prickets either side of the apse for a warm pool of light
	for cx in [ax - 2.9, ax + 2.9]:
		var st := Node3D.new()
		st.position = Vector3(cx, 0, -3.3)
		root.add_child(st)
		_cyl(st, 0.035, 1.3, Vector3(0, 0.65, 0), _m(Color(0.25, 0.2, 0.16)))
		_cyl(st, 0.14, 0.04, Vector3(0, 1.32, 0), gold)
		_candle(st, Vector3(0, 1.34, 0), 0.4, true)


func stone_for(i: int, red: Material) -> Material:
	return red if i % 2 == 0 else _m(Color(0.82, 0.74, 0.6))


func _npc(path: String, u: float, face: float, clips := ["Idle", "Idle_Talking"]) -> CharacterModel:
	var c := CharacterModel.new()
	add_child(c)
	c.setup(path, clips)
	var look := EliasLook.new()
	for mi in c.meshes:
		look._convert_materials(mi)
	look.free()
	c.global_position = rail.pos(u, -0.6)
	c.rotation.y = atan2(face, 0.0) if face != 0.0 else 0.0
	c.play("Idle")
	preload("res://scripts/actors/style_figure.gd").outline(c, 0.012, Color("#130f18"))
	return c


func _build_people() -> void:
	anselm = _npc("res://assets/characters/anselm/anselm.glb", ALTAR_U - 2.4, -1.0)
	mira = _npc("res://assets/characters/mira/mira.glb", MIRA_U, -0.0)
	mira.rotation.y = PI   # facing the votive candles (away from camera, toward the wall)
	tomas_npc = _npc("res://assets/characters/tomas/tomas.glb", TOMAS_AT, -1.0)


# ------------------------------------------------------------------ queries

func surface_at(_u: float) -> String:
	return "stone"


func _check_after_yield() -> void:
	pass


func _on_player_died() -> void:
	busy = true
	await get_tree().create_timer(1.2, false).timeout
	await hud.death_screen()
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for t in Game._tokens.duplicate():
		Game.release_token(t)
	player.u = ANSELM_U
	player.y = ground_at(player.u, 0, 0)
	player.revive()
	cam_u = player.u
	busy = false
	if stage == "fight":
		_spawn_thieves()


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if player == null:
		return
	_update_camera(delta)
	enemies = enemies.filter(func(x): return is_instance_valid(x) and x.state != "gone")
	if busy:
		hud.prompt("")
		return
	match stage:
		"explore":
			_explore_prompts(delta)
		"fight":
			if enemies.is_empty() and not busy:
				_after_fight()
		"after":
			if player.u <= DOOR_U + 0.4:
				_leave()
			else:
				hud.prompt(Devices.hint("Go to the door: {move}"))


func _process(delta: float) -> void:
	_flick_t += delta
	for i in candle_lights.size():
		var l: OmniLight3D = candle_lights[i]
		if is_instance_valid(l):
			l.light_energy = 0.85 + 0.12 * sin(_flick_t * (7.0 + i)) + 0.06 * sin(_flick_t * 17.3 + i * 2.0)
	if mood and player:
		mood.drive(player, "", "church_prayer" if (player.state == "pray" or player.kneeling) else "")
		mood.set_layer("combat", "church_attack" if stage in ["bell", "fight"] else "")
	if Input.is_action_just_pressed("pause") and not busy and not _church_ended:
		hud.toggle_pause()


func _near(u: float, r := 1.3) -> bool:
	return absf(player.u - u) < r


func _explore_prompts(delta: float) -> void:
	if _near(STOUP_U, 0.9) and not talked.has("stoup"):
		hud.prompt(Devices.hint("{interact} bless yourself with holy water"))
		if Input.is_action_just_pressed("interact"):
			talked["stoup"] = true
			Fx.sfx("sacred.prayer", player.center())
			Game.show_toast("In nomine Patris, et Filii, et Spiritus Sancti.", 2.2)
		return
	if _near(MIRA_U) and not talked.has("mira"):
		hud.prompt(Devices.hint("{interact} speak with Mira"))
		if Input.is_action_just_pressed("interact"):
			_talk("mira", "pro.mira")
		return
	if _near(TOMAS_AT) and not talked.has("tomas"):
		hud.prompt(Devices.hint("{interact} speak with Tomas"))
		if Input.is_action_just_pressed("interact"):
			_talk("tomas", "pro.tomas")
		return
	if _near(anselm.global_position.x, 1.3) and not confessed and talked.has("mass"):
		hud.prompt(Devices.hint("{interact} ask Father Anselm to hear your confession"))
		if Input.is_action_just_pressed("interact"):
			_confession()
		return
	if _near(PRAY_U, 1.1):
		hud.prompt(Devices.hint("Hold {pray} to pray before the altar"))
		if player.state == "pray":
			player.pray_hold += delta
			if player.pray_hold >= 1.2:
				player.pray_hold = -999.0
				_pray_then_bell()
		return
	hud.prompt("")


func _talk(key: String, scene: String) -> void:
	talked[key] = true
	busy = true
	player.set_cutscene(true)
	var who: CharacterModel = {"mira": mira, "tomas": tomas_npc}.get(key)
	if who:
		who.rotation.y = atan2(player.global_position.x - who.global_position.x, 0.0001)
		who.play("Idle_Talking")
	await dialogue.play_scene(scene)
	if who:
		who.play("Idle")
	if key == "mira":
		mira.rotation.y = PI
	player.set_cutscene(false)
	busy = false


func _intro() -> void:
	busy = true
	player.set_cutscene(true)
	await hud.title_card(StoryDates.prologue("church_card_place", "Santa Maria Assunta, Monteriggioni"), StoryDates.prologue("church_card_date", "Lent"), 3.6)
	anselm.play("Idle_Talking")
	await dialogue.play_scene("pro.vespers")
	anselm.play("Idle")
	talked["mass"] = true
	player.set_cutscene(false)
	busy = false
	Game.show_toast(Devices.hint("{move} walk   {interact} speak / use   Hold {pray} pray"), 4.5)


func _confession() -> void:
	busy = true
	player.set_cutscene(true)
	anselm.play("Idle_Talking")
	var opts := [{"text": "Yes, Father. Hear my confession.", "action": "ui_accept", "tone": "mercy"},
		{"text": "Not now, Father.", "action": "ui_cancel", "tone": ""}]
	var pick: int = await dialogue.choose(opts, DialogueBox.lines_for("pro.confess_ask")[0])
	if pick == 0:
		confessed = true
		player.kneeling = true   # the penitent kneels beside the seated priest
		player.set_cutscene(true)
		await dialogue.play_scene("pro.confess")
		player.kneeling = false
		StoryState.set_flag("prologue_confessed")
		StoryState.add_virtue("humility", 2.0)
		player.heal_full()
	else:
		await dialogue.close()
	anselm.play("Idle")
	player.set_cutscene(false)
	busy = false


func _pray_then_bell() -> void:
	busy = true
	player.kneeling = true
	player.set_cutscene(true)
	Fx.sfx("sacred.prayer", player.center())
	await dialogue.play_scene("pro.pray")
	Fx.sfx("sacred.prayer.end", player.center())
	player.kneeling = false
	player.set_cutscene(true)   # rise
	await get_tree().create_timer(0.6, false).timeout
	Fx.sfx("env.bell.toll", rail.pos(ROPE_U, 0.0) + Vector3.UP * 6.0)
	Game.shake_requested.emit(0.25)
	stage = "bell"
	Game.show_toast("The bell tolls once. No one is at the rope.", 2.6)
	await get_tree().create_timer(1.8, false).timeout
	await dialogue.play_scene("pro.bell")
	player.set_cutscene(false)
	busy = false
	stage = "fight"
	Music.request("fight", "ambush")
	Game.show_toast(Devices.hint("{guard} raise your buckler. Just before a blow lands: deflect. Red flash: roll away."), 5.0)
	_spawn_thieves()


func _prewarm_kinds() -> Array:
	return ["spearman"]


func _prewarm_extras(_holder: Node3D) -> void:
	pass


func _stage_all() -> void:
	pass   # the church has no rail encounters to stage


func _spawn_thieves() -> void:
	for spec in [["spearman", DOOR_U + 4.0], ["spearman", DOOR_U + 7.0]]:
		var e := Enemy.new()
		add_child(e)
		e.setup_enemy(self, spec[0], spec[1], 0.0)
		enemies.append(e)
		Fx.sfx("env.door.open", e.center())


func _after_fight() -> void:
	stage = "after"
	busy = true
	Music.request("fight", "")   # no music over the deaths: wind only (handoff E)
	await get_tree().create_timer(0.8, false).timeout
	player.set_cutscene(true)
	await _taken_beat()
	anselm.play("Idle_Talking")
	await dialogue.play_scene("pro.after")
	anselm.play("Idle")
	# "Put it out": the Hosts are consumed, the lamp goes out by Elias's hand
	if is_instance_valid(sanctuary_lamp):
		var tw := create_tween()
		tw.tween_property(sanctuary_lamp, "light_energy", 0.0, 1.2)
		candle_lights.erase(sanctuary_lamp)
		if is_instance_valid(sanctuary_flame):
			sanctuary_flame.visible = false
	StoryState.set_flag("prologue_lamp_out")
	# Tomas's sword, given dying (pro.tomas_dying.002); the chase to the gate follows
	var prog: Dictionary = SaveSystem.state.get("progression", {})
	var w: Array = prog.get("weapons", ["staff"])
	if "sword" not in w:
		w.append("sword")
	prog["weapons"] = w
	SaveSystem.state["progression"] = prog
	player.set_weapon("sword")
	StoryState.set_flag("prologue_sword_given")
	StoryState.meet("tomas")
	StoryState.set_flag("prologue_done")
	SaveSystem.state["checkpoint"] = {"level": LEVEL_ID, "s": 3.0}
	player.set_cutscene(false)
	busy = false


## P7 (handoff B): riders at the door. Hold guard to keep Mira's hand (~3 s); pressing attack lets go
## and Elias goes for Vieri. Either way she is taken; the flag only changes later memory lines.
## No gore, Mira is never struck; Tomas falls off-frame (turned away, during the cut).
func _taken_beat() -> void:
	await dialogue.play_scene("pro.doors")
	if is_instance_valid(mira):
		mira.global_position = rail.pos(player.u - 0.7 * player.facing, -0.3)
		mira.rotation.y = atan2(player.global_position.x - mira.global_position.x, 0.0001)
	player.set_cutscene(false)
	player.set_cutscene(true)
	Game.show_toast(Devices.hint("Hold {guard}: hold her."), 3.0)
	var let_go := false
	var t := 0.0
	while t < 3.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if Input.is_action_just_pressed("attack"):
			let_go = true
			break
	StoryState.set_flag("let_go" if let_go else "held_on")
	SaveSystem.state["let_go"] = let_go
	await dialogue.play_scene("pro.taken")
	await hud.cutaway(0.4)
	if is_instance_valid(mira):
		mira.visible = false
	if is_instance_valid(tomas_npc):
		tomas_npc.visible = false
	await get_tree().create_timer(0.6, false).timeout
	await hud.cutaway_end(0.5)
	Game.show_toast("They are gone into the dark with her.", 2.4)
	await get_tree().create_timer(1.0, false).timeout


func _leave() -> void:
	if _church_ended:
		return
	_church_ended = true
	busy = true
	player.set_cutscene(true)
	Fx.sfx("env.door.open", player.center())
	var tw := create_tween()
	tw.tween_property(hud.black, "color:a", 1.0, 0.8)
	await tw.finished
	ended = true
	var next := "res://scenes/slice/slice_level.tscn"
	if args.has("churchtest"):
		print("CHURCH done -> ", next)
		return
	get_tree().change_scene_to_file(next)
