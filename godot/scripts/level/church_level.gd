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
const ChurchEnds := preload("res://scripts/level/church_ends.gd")
const DOOR_U := 0.4   # v0.6: the real west doors (ChurchEnds portal, inner face at x≈-1.0, z≈-2.1)
const STOUP_U := 3.6
const ROPE_U := 1.2
const CRYPT_U := 24.3   # crypt passage gate, north aisle (opened in 1300 with the chisel)
const MIRA_U := 10.5
const TOMAS_AT := 15.0
const ANSELM_U := 21.0
const AUMBRY_U := 27.2
const STEP_U := 26.0
const ALTAR_U := 37.4   # v0.6b: world x of the altar in the mouth of the chancel arch (ChurchEnds.altar_xform)
const PRAY_U := 32.6   # v0.6b: kneeling spot before the altar, inside the player bound (u_max 33.8)

var anselm: CharacterModel
var mira: CharacterModel
var tomas_npc: CharacterModel
var talked := {}
var stage := "explore"   # explore -> bell -> fight -> after -> leaving
var confessed := false
var candle_lights: Array = []
var sanctuary_lamp: OmniLight3D
var flames: Array = []   # ChurchFlame: candles, the sanctuary lamp, torches
var sanctuary_fire: ChurchFlame
var drama: ChurchDrama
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
	Music.hold("zone", "church")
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


func _candle(parent: Node, pos: Vector3, h := 0.34, light := true) -> ChurchFlame:
	var wax := _m(Color(0.93, 0.86, 0.66))
	_cyl(parent, 0.028, h, pos + Vector3(0, h * 0.5, 0), wax)                                      # beeswax
	_cyl(parent, 0.031, 0.025, pos + Vector3(0, h - 0.01, 0), _m(Color(0.97, 0.9, 0.72)), 0.026)     # melted lip
	_cyl(parent, 0.008, h * 0.35, pos + Vector3(0.026, h * 0.78, 0.004), wax)                        # a run of wax
	_cyl(parent, 0.0025, 0.022, pos + Vector3(0, h + 0.008, 0), _m(Color(0.08, 0.06, 0.05)))        # wick
	# v0.5 drama pass: real flame card + halo + flickering light (ChurchFlame, env-kit fire when present)
	var f := ChurchFlame.make(parent, pos + Vector3(0, h + 0.012, 0), "candle", 0.9 if light else 0.0, 4.5 if light else 0.1)
	if not light:
		f.light.visible = false
	flames.append(f)
	return f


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
	# v0.6d-2: the floor stops at x 0 on the west (the piazza now lies 2 m lower outside the raked west
	# front); the wedge between x 0 and the raked wall is floored in ChurchEnds.west_front. Top sits 6 mm
	# under that wedge's top (no z-fight where they overlap).
	_box(root, Vector3(LEN + 14.0, 0.4, 20.0), Vector3((LEN + 14.0) * 0.5, -0.206, 2.0), floor_m, true)   # runs under the raked chancel wall and the apse
	# (v0.6c-2: both start at the west front's corner; the old stubs poked 1-2 m out past it into the piazza view)
	_box(root, Vector3(35.8, 10.0, 0.6), Vector3(17.6, 5.0, -4.3), plaster)                  # north wall, west corner -> chancel arch
	_box(root, Vector3(35.6, 1.1, 0.7), Vector3(17.5, 0.55, -4.25), stone)          # stone dado
	# v0.6 (Jared: "where are the front and back of the church?"): the real west front (raked stone
	# wall, Romanesque portal, oak doors in a deep reveal) and the real east end (semicircular apse,
	# half-dome, Madonna painted on the curved wall, solid voussoir chancel arch). See ChurchEnds.
	ChurchEnds.west_front(self, root, stone, stone_dk, wood, iron)
	ChurchEnds.east_end(self, root, stone, stone_dk, plaster, _tex("apse_fresco.png"), _tex("ceiling_stars.png"))
	_box(root, Vector3(LEN + 28.0, 0.25, 20.0), Vector3(LEN * 0.5, 11.0, 2.0), wood)        # roof boarding over the whole set (keeps the moon off the floor past the raked ends)
	# chancel step and sanctuary floor (runs on into the apse)
	_box(root, Vector3(LEN - STEP_U + 7.0, 0.18, 15.5), Vector3((STEP_U + LEN + 7.0) * 0.5, 0.09, 0.25), stone_dk, true)   # front lip below the frame
	# pilasters and transverse arches (Romanesque-Gothic single nave, travertine)
	for x in [6.0, 13.0, 20.0, 26.0]:
		_box(root, Vector3(0.9, 8.4, 0.7), Vector3(x, 4.2, -3.75), stone)
		_box(root, Vector3(1.1, 0.35, 0.9), Vector3(x, 8.4, -3.7), stone_dk)
	# lancet windows: small, plain grisaille quarries (stained glass is rare in a 1295 parish church)
	var glass := [Color(1.0, 0.72, 0.36), Color(0.45, 0.62, 1.0), Color(1.0, 0.42, 0.36), Color(0.55, 0.9, 0.6), Color(1.0, 0.78, 0.4)]
	var wi := 0
	for x in [4.3, 9.5, 16.5, 23.0]:   # one lancet per bay, clear of the apse and piers
		var gc: Color = glass[wi % glass.size()]
		wi += 1
		_lancet(root, x, gc, stone_dk)
	# timber trussed roof (tie beams + rafters)
	for x in range(2, int(LEN) + 1, 4):
		_box(root, Vector3(0.28, 0.32, 9.0), Vector3(x, 9.1, -0.3), wood)
		_box(root, Vector3(0.2, 1.8, 0.24), Vector3(x, 9.9, -0.3), wood)
	_box(root, Vector3(LEN + 2.0, 0.3, 0.3), Vector3(LEN * 0.5, 10.7, -0.3), wood)
	# (west door: ChurchEnds.west_front; holy-water stoup: EnvProps church_stoup at STOUP_U)
	# bell-tower base: a plain hemp rope down through a bell hole in the boarded ceiling, with a
	# natural undyed woollen sally (the grip) and a short free tail below it
	var hemp := _m(Color(0.66, 0.52, 0.32))
	_cyl(root, 0.02, 8.95, Vector3(ROPE_U, 6.125, -3.55), hemp).name = "BellRope"
	_cyl(root, 0.2, 0.08, Vector3(ROPE_U, 10.6, -3.55), wood)                          # boss round the bell hole
	_cyl(root, 0.06, 0.1, Vector3(ROPE_U, 10.6, -3.55), _m(Color(0.02, 0.02, 0.02)))    # the hole
	var wool := _m(Color(0.84, 0.78, 0.66))
	var wool_dk := _m(Color(0.66, 0.6, 0.5))
	var sally := _cyl(root, 0.052, 0.62, Vector3(ROPE_U, 1.95, -3.55), wool, 0.046)
	sally.name = "Sally"
	for k in 7:   # spun-wool tufts, slightly irregular
		_cyl(root, 0.056 - 0.003 * (k % 2), 0.035, Vector3(ROPE_U, 1.7 + k * 0.085, -3.55), wool_dk if k % 3 == 0 else wool)
	_cyl(root, 0.02, 0.42, Vector3(ROPE_U, 1.43, -3.55), hemp)                         # tail
	_cyl(root, 0.03, 0.06, Vector3(ROPE_U, 1.22, -3.55), hemp)                         # whipped end
	# Mira's mother's votive candles before Our Lady's side altar (fresco of the Virgin, not veiled)
	_box(root, Vector3(1.6, 0.9, 0.7), Vector3(MIRA_U + 0.4, 0.45, -3.55), stone)
	_madonna_panel(root, Vector3(MIRA_U + 0.4, 2.3, -3.93))
	var stand := Node3D.new()
	stand.position = Vector3(MIRA_U - 0.6, 0.0, -2.9)
	root.add_child(stand)
	if EnvProps.spawn("church_votive_stand", stand, Vector3.ZERO, 0.0):
		# iron votive rack (scrolled tripod feet, six prickets): three lit, light count kept down
		for i in 3:
			var vf := ChurchFlame.make(stand, Vector3(-0.32 + i * 0.32, 1.07, 0.0), "candle", 0.7 if i == 1 else 0.0, 3.5 if i == 1 else 0.1)
			if i != 1:
				vf.light.visible = false
			flames.append(vf)
	else:
		_cyl(stand, 0.04, 1.0, Vector3(0, 0.5, 0), iron)
		_box(stand, Vector3(0.7, 0.04, 0.3), Vector3(0, 1.0, 0), iron)
		for i in 4:
			_candle(stand, Vector3(-0.25 + i * 0.17, 1.02, 0.0), 0.16 + 0.04 * (i % 2), i == 1)
	# Father Anselm's confession seat: a faldstool set against the north wall by the pier, a rush mat
	# and a low kneeling-step before it for the penitent (confession heard in the open church, c.1300)
	var seat := Node3D.new()
	seat.name = "ConfessionSeat"
	seat.position = Vector3(ANSELM_U + 0.9, 0, -3.25)
	root.add_child(seat)
	_box(seat, Vector3(1.5, 0.012, 1.2), Vector3(-0.2, 0.006, 0.35), _m(Color(0.42, 0.34, 0.2)))     # rush mat
	_box(seat, Vector3(0.56, 0.06, 0.5), Vector3(0, 0.5, 0), wood)                                   # seat
	for sx in [-0.24, 0.24]:
		for sz in [-0.2, 0.2]:
			_box(seat, Vector3(0.05, 0.5, 0.05), Vector3(sx, 0.25, sz), wood)
		_box(seat, Vector3(0.05, 0.62, 0.05), Vector3(sx, 0.83, -0.22), wood)                        # back posts
	_box(seat, Vector3(0.56, 0.3, 0.035), Vector3(0, 0.95, -0.23), wood)                             # back rail
	_box(seat, Vector3(0.6, 0.1, 0.3), Vector3(-0.85, 0.05, 0.55), wood)                             # kneeling-step
	# aumbry: the carved wall cupboard (env set), back flush to the north wall, base 0.55 m above the
	# sanctuary floor; the mason's mark stays incised on its right jamb
	var aum := Node3D.new()
	aum.name = "Aumbry"
	aum.position = Vector3(AUMBRY_U, STEP_H + 0.55, -3.81)
	root.add_child(aum)
	if EnvProps.spawn("church_aumbry", aum, Vector3.ZERO, 0.0) == null:
		_box(aum, Vector3(0.69, 1.25, 0.18), Vector3(0, 0.62, 0), stone_dk)
	# Tomas's mason's mark, incised in the right jamb: a square (set-square) and a hook
	var mark := Node3D.new()
	mark.name = "MasonMark"
	mark.position = Vector3(0.3, 0.42, 0.095)
	aum.add_child(mark)
	var cut := _m(Color(0.2, 0.16, 0.12))
	_box(mark, Vector3(0.012, 0.1, 0.004), Vector3(-0.02, 0.0, 0), cut)     # square: upright
	_box(mark, Vector3(0.06, 0.012, 0.004), Vector3(0.004, -0.044, 0), cut) # square: foot
	_box(mark, Vector3(0.012, 0.08, 0.004), Vector3(0.03, -0.01, 0), cut)   # hook: shank
	var hook := _box(mark, Vector3(0.03, 0.012, 0.004), Vector3(0.04, 0.034, 0), cut)
	hook.rotation.z = -0.6                                                   # hook: barb
	# the sanctuary lamp before the aumbry, on a wrought-iron wall bracket (arm, strut, short chains)
	_box(root, Vector3(0.05, 0.05, 0.75), Vector3(AUMBRY_U - 0.3, 3.35, -3.55), iron)                # arm
	var strut := _box(root, Vector3(0.035, 0.6, 0.035), Vector3(AUMBRY_U - 0.3, 3.1, -3.72), iron)
	strut.rotation.x = 0.6
	_box(root, Vector3(0.16, 0.2, 0.04), Vector3(AUMBRY_U - 0.3, 3.3, -3.9), iron)                   # wall plate
	# the textured hanging lamp on its chain from the bracket arm (EnvProps.hang: never floating)
	var lamp := Node3D.new()
	lamp.position = Vector3(AUMBRY_U - 0.3, 2.2, -3.2)
	root.add_child(lamp)
	if EnvProps.hang("church_lamp", lamp, Vector3.ZERO, 3.33 - 2.2) == null:
		_cyl(lamp, 0.085, 0.15, Vector3(0, 0.08, 0), _m(Color(0.62, 0.10, 0.07)), 0.05)
	# red oil glow inside the glass (hidden when the lamp goes out in P11)
	var cup_m := _m(Color(0.62, 0.10, 0.07), 0.25, Color(0.95, 0.22, 0.08), 1.4)
	var cup := _cyl(lamp, 0.05, 0.06, Vector3(0, 0.1, 0), cup_m, 0.04)
	cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lf := ChurchFlame.make(lamp, Vector3(0, 0.14, 0), "lamp", 1.15, 3.6)
	lf.light.light_color = Color(1.0, 0.45, 0.25)
	sanctuary_lamp = lf.light
	sanctuary_fire = lf
	flames.append(lf)
	sanctuary_flame = cup
	# the altar (env set): stone mensa, Lenten-violet antependium, linen; yawed to the nave. The node
	# is "AltarFurnishing" so EnvProps.dress_church (which hides "Altar") keeps the cross and candles.
	# Two gilt candlesticks, low and symmetric at the mensa ends, clear of the dossal's faces
	# (Innocent III, De sacro altaris mysterio II.21; church-accuracy.md item 2).
	var altar := Node3D.new()
	altar.name = "AltarFurnishing"
	# v0.6b: the altar stands in the mouth of the chancel arch on its footpace, framed by the arch,
	# the dossal behind it and Our Lady in the conch above (was 6 m west of the arch, in the nave)
	altar.transform = ChurchEnds.altar_xform()
	root.add_child(altar)
	var mensa_y := 1.12
	for sx in [-0.84, 0.84]:   # v0.6b: full-size sticks near the mensa ends, clear against the dossal
		var cs := EnvProps.spawn("church_candlestick", altar, Vector3(sx, mensa_y, -0.22), 0.0, 1.0)
		if cs:
			cs.name = "church_candlestick_%s" % ("n" if sx < 0.0 else "s")   # unique (Godot renames duplicates to @-names)
		if cs == null:
			_cyl(altar, 0.07, 0.04, Vector3(sx, mensa_y + 0.02, -0.22), _gold())
			_candle(altar, Vector3(sx, mensa_y + 0.04, -0.22), 0.3)
		else:
			flames.append(ChurchFlame.make(altar, Vector3(sx, mensa_y + 0.62 + 0.01, -0.22), "candle", 0.8, 4.0))
	var acr := Node3D.new()
	acr.name = "AltarCross"
	acr.position = Vector3(0, 1.12, -0.22)
	altar.add_child(acr)
	_cyl(acr, 0.08, 0.05, Vector3(0, 0.025, 0), _gold(), 0.1)
	_cyl(acr, 0.015, 0.16, Vector3(0, 0.13, 0), _gold())
	_box(acr, Vector3(0.035, 0.5, 0.02), Vector3(0, 0.45, 0), _gold())
	_box(acr, Vector3(0.26, 0.035, 0.02), Vector3(0, 0.58, 0), _gold())
	var acorp: Node3D = preload("res://scripts/world/crucifix.gd").corpus(acr, 0.22)
	if acorp:
		acorp.position = Vector3(0, 0.57, 0.02)
		acr.add_child(acorp)
	# the hanging crucifix above the altar (Tuscan croce, c.1300)
	var cross := Node3D.new()
	cross.name = "AltarCrucifix"
	# v0.5 layout: the croce stands on the rood beam (trave) across the triumphal arch at the chancel
	# step, in front of the pier, clear of the apse Madonna and the dossal (church-accuracy.md item 1)
	cross.position = Vector3(STEP_U, 2.42, -1.6)
	cross.rotation.y = -0.45   # corpus turned toward the nave but readable from the side camera
	# v0.6: no free-ended rood beam poking into the nave (the triumphal arch is now the raked east
	# wall); the croce hangs from the tie-beam of the truss over the chancel step on two iron chains
	root.add_child(cross)
	# v0.6c (Jared: it read as a swing - a pole with a bar slung on two chains): a painted Tuscan
	# croce dipinta, Christus patiens (c. 1290s), hung cleanly from the tie-beam of the chancel truss
	# by ONE chain to an iron eye on the top terminal. Profile: chestnut upright and arm with gilt
	# edges, the broad apron (tabellone) behind the body painted azurite with a red border, square
	# terminals at the arm ends, top (cimasa) and foot; the 3D corpus on it; a plain weathered titulus.
	# v0.6d (coordinator: the flat block-built croce read as a dim silhouette): the croce IS a real
	# Tuscan croce dipinta - Coppo di Marcovaldo, painted Crucifix, c.1260s-70s (Google Art Project photo):
	# Christus patiens, head fallen on His right shoulder, no crown of thorns, the IHS NAZARENUS REX
	# IUDEORUM titulus and the Passion stories on the apron, all painted on the shaped panel
	# (public-domain photograph, Wikimedia Commons; CREDITS.md). Cut-out panel, a dark chestnut back
	# 3 cm behind it for the board's thickness, lit softly by the altar candles (no emissive glow).
	var croce_tex := _tex("croce_coppo.png")
	var ch := 2.9
	var cw := ch * 1093.0 / 1309.0
	var cy := 1.24
	if croce_tex:
		for k in 2:
			var q := QuadMesh.new()
			q.size = Vector2(cw, ch)
			var pmi := MeshInstance3D.new()
			pmi.mesh = q
			var pm := StandardMaterial3D.new()
			pm.albedo_texture = croce_tex
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			pm.alpha_scissor_threshold = 0.5
			pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			pm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			pm.roughness = 0.9
			if k == 0:
				pm.emission_enabled = true          # tempera and gold keep a faint read in the dark ...
				pm.emission_texture = croce_tex      # ... far under the glow threshold (no halo)
				pm.emission = Color(0.0, 0.0, 0.0)
				pm.emission_energy_multiplier = 0.16
				pmi.name = "CrocePainted"
			else:
				pm.albedo_color = Color(0.16, 0.1, 0.06)   # the chestnut board behind the paint
				pm.cull_mode = BaseMaterial3D.CULL_DISABLED
				pmi.name = "CroceBoard"
			pmi.material_override = pm
			pmi.position = Vector3(0, cy, -0.03 * k)
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cross.add_child(pmi)
	else:
		_box(cross, Vector3(0.2, ch, 0.06), Vector3(0, cy, -0.03), _m(Color(0.32, 0.2, 0.11)))
	# one chain from the iron eye on the top roundel straight up to the tie-beam hook
	var top_y := cy + ch * 0.5
	var eye := MeshInstance3D.new()
	var etm := TorusMesh.new()
	etm.inner_radius = 0.03
	etm.outer_radius = 0.05
	eye.mesh = etm
	eye.material_override = iron
	eye.rotation.x = PI * 0.5
	eye.position = Vector3(0, top_y + 0.04, -0.015)
	cross.add_child(eye)
	var ch_len := 9.0 - 2.42 - (top_y + 0.08)
	_cyl(cross, 0.012, ch_len, Vector3(0, top_y + 0.08 + ch_len * 0.5, -0.015), iron).name = "CrossChain"
	# the altar candles light the painted Christ softly from below and in front: a broad warm wash,
	# no shadow, short range so the vigil stays dark around it
	var cl := SpotLight3D.new()
	cl.name = "CroceCandleLight"
	cl.light_color = Color(1.0, 0.76, 0.52)
	cl.light_energy = 2.2
	cl.spot_range = 5.5
	cl.spot_angle = 34.0
	cl.spot_angle_attenuation = 1.3
	cl.shadow_enabled = false
	cl.light_specular = 0.0
	cl.position = Vector3(0, 0.1, 2.6)
	cross.add_child(cl)
	cl.rotation.x = atan2(cy + 0.2 - 0.1, 2.6)   # aimed up at the Christ's chest from the altar
	_dress_church(root, wood)
	# lighting (v0.5 night vigil, Jared): dark church, warm candle and lamp pools, cool moonlight
	# through the lancets, deep corners. Soft filtered shadows; no clipped whites.
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.012, 0.02)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.24, 0.26, 0.36)
	e.ambient_light_energy = 0.2
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.95
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.4
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.9
	e.adjustment_contrast = 1.04
	e.fog_enabled = true
	e.fog_light_color = Color(0.06, 0.07, 0.1)
	e.fog_density = 0.0025
	e.volumetric_fog_enabled = false
	e.sdfgi_enabled = false
	e.ssao_enabled = true
	e.ssao_radius = 1.2
	e.ssao_intensity = 1.6
	world_env.environment = e
	add_child(world_env)
	sun = DirectionalLight3D.new()   # the moon
	sun.name = "Moon"
	sun.light_color = Color(0.62, 0.72, 1.0)
	sun.light_energy = 0.32
	sun.shadow_enabled = true
	sun.shadow_blur = 2.2
	sun.shadow_normal_bias = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 30.0
	sun.rotation_degrees = Vector3(-38, -28, 0)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.42, 0.46, 0.7)
	fill.light_energy = 0.08
	fill.rotation_degrees = Vector3(-20, 160, 0)
	add_child(fill)
	# scene moods: the night vigil (cool, dark, warm pools); prayer warms; the attack turns ember-red
	mood = MoodDirector.new()
	add_child(mood)
	mood.bind(e, sun, fill)
	mood.set_layer("base", "church_vigil", 0.01)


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
func _painting(parent: Node, tex: Texture2D, size: Vector2, pos: Vector3, uv_scale := Vector2.ONE, uv_off := Vector2.ZERO, glow := 0.04) -> MeshInstance3D:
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
	# Panel is mechanically seated on two wall corbels, no disconnected cords or diamond.
	for sx in [-0.45, 0.45]:
		_box(holder, Vector3(0.14, 0.18, 0.18), Vector3(sx,-0.84,0.02), _m(Color(0.48,0.39,0.28)))


## v0.5 (Jared: "stained glasses"): tall lancet in c.1300 medallion glass (Assisi/Chartres manner),
## deep splay, coloured shaft of light falling across the floor, dust motes drifting in the beam.
func _lancet(root: Node, x: float, tint: Color, splay: Material) -> void:
	# v0.5 register layout (Jared: lancet cut by the frame top / hidden behind the HUD): glass in the
	# window register 3.85-5.0 m, above the painted band (3.58-3.70) and below the HUD safe band
	# (top ~1.4 m of the frame = 5.26 m on the wall at the gameplay camera), so nothing is cropped.
	_box(root, Vector3(0.78, 1.5, 0.12), Vector3(x, 4.45, -4.02), _m(Color(0.05, 0.045, 0.05)))   # deep splay
	_box(root, Vector3(0.86, 0.1, 0.2), Vector3(x, 3.76, -3.95), splay)                           # sill
	var w := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 1.15)
	w.mesh = q
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/fx/grisaille.gdshader")
	w.material_override = gm
	w.position = Vector3(x, 4.42, -3.94)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.name = "Lancet"
	root.add_child(w)
	# pointed arch head in stone
	for sx in [-1.0, 1.0]:
		var a := _box(root, Vector3(0.1, 0.36, 0.16), Vector3(x + sx * 0.13, 5.08, -3.9), splay)
		a.rotation.z = sx * 0.62
		_box(root, Vector3(0.1, 1.2, 0.16), Vector3(x + sx * 0.26, 4.42, -3.9), splay)            # jambs
	# moonlight: a soft cool spot down across the floor and a smooth shaft card (no froxels)
	var sl := SpotLight3D.new()
	sl.light_color = Color(0.6, 0.7, 1.0)
	sl.light_energy = 1.1
	sl.spot_range = 11.0
	sl.spot_angle = 14.0
	sl.spot_angle_attenuation = 1.6
	sl.shadow_enabled = false
	sl.position = Vector3(x, 4.6, -3.7)
	sl.rotation = Vector3(-0.62, 0.0, 0.0)
	sl.name = "MoonLight"
	root.add_child(sl)
	_sunbeam(root, x, tint)
	_motes(root, Vector3(x + 0.0, 2.4, -1.9))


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
	# v0.5 (Jared: lamps hung on strings into nothing): each lamp hangs on short chains from a
	# wrought-iron bracket fixed to the pier face, all of it in frame.
	var n := Node3D.new()
	n.position = at
	n.name = "Cesendello"
	root.add_child(n)
	var reach: float = at.z - (-3.4)
	_box(root, Vector3(0.05, 0.05, reach + 0.05), Vector3(at.x, at.y + 0.62, -3.4 + reach * 0.5), iron)   # arm
	var st := _box(root, Vector3(0.035, 0.5, 0.035), Vector3(at.x, at.y + 0.42, -3.4 + reach * 0.35), iron)
	st.rotation.x = 0.75
	_cyl(root, 0.03, 0.02, Vector3(at.x, at.y + 0.6, at.z), iron)                                         # ring
	for k in 3:
		var a := TAU * k / 3.0
		var c := _cyl(n, 0.005, 0.6, Vector3(cos(a) * 0.05, 0.3, sin(a) * 0.05), iron)
		c.rotation = Vector3(sin(a) * 0.15, 0, -cos(a) * 0.15)
	_cyl(n, 0.13, 0.03, Vector3(0, 0.0, 0), _gold())
	var glassm := _m(Color(0.7, 0.55, 0.32), 0.2, Color(1.0, 0.6, 0.25), 0.9)
	_cyl(n, 0.1, 0.26, Vector3(0, -0.14, 0), glassm, 0.035)
	var f := ChurchFlame.make(n, Vector3(0, -0.02, 0), "lamp", 0.9, 3.4)
	f.light.light_color = Color(1.0, 0.62, 0.32)
	flames.append(f)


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
	# night: a thread of cold moonlight under the door
	var spill := OmniLight3D.new()
	spill.light_color = Color(0.6, 0.7, 1.0)
	spill.light_energy = 0.3
	spill.omni_range = 3.0
	spill.position = Vector3(0, 0.4, 0.6)
	d.add_child(spill)


func _sunbeam(root: Node, x: float, _tint: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 5.6)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fx/light_shaft.gdshader")
	m.set_shader_parameter("strength", 0.07)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x + 0.9, 2.4, -2.6)
	mi.rotation = Vector3(-0.5, 0.0, 0.32)
	mi.name = "MoonShaft"
	root.add_child(mi)


## Frescoes, gilded border bands, the apse Madonna, wall benches, more candle glow.
func _dress_church(root: Node, wood: Material) -> void:
	var gold := _gold()
	var red := _m(Color(0.58, 0.16, 0.12))
	var ochre := _m(Color(0.80, 0.58, 0.26))
	# painted border bands (red-ochre-gold) above the dado and under the windows
	_box(root, Vector3(37.3, 0.14, 0.05), Vector3(16.65, 1.18, -3.97), red)
	_box(root, Vector3(37.3, 0.05, 0.05), Vector3(16.65, 1.28, -3.96), gold)
	_box(root, Vector3(37.3, 0.1, 0.05), Vector3(16.65, 3.6, -3.97), red)
	_box(root, Vector3(37.3, 0.04, 0.05), Vector3(16.65, 3.68, -3.96), ochre)
	# saints frescoes in the bays (hand-painted; plausible c.1300 Tuscan programme)
	# v0.6d (coordinator: one twin-saint image repeated down the nave): four DIFFERENT real Tuscan
	# panels of c.1235-1285, each with a purpose in the bay it hangs in (public-domain photographs,
	# Wikimedia Commons; CREDITS.md): St Francis by the door the friars use, the penitent Magdalen
	# over the bench where the town comes to confess, St Peter enthroned (the Church's keys) mid-nave,
	# and St Michael, captain of the heavenly host, nearest the chancel where Legion rises.
	# Register 1.45-3.45 m; every panel >= 0.4 m clear of the piers (6, 13, 20, 26 +-0.45), the west
	# door (0.95-2.65), the side altar (10.3-11.5) and the crypt gate (23.5-25.1).
	var fh := 2.0
	for f in [[4.3, "panel_francis.png", 0.8, "PanelStFrancis"], [8.0, "panel_magdalen.png", 0.8, "PanelMagdalen"], [16.5, "panel_peter.png", 1.5, "PanelStPeter"], [21.75, "panel_michael.png", 0.8, "PanelStMichael"]]:
		var ptex := _tex(f[1])
		if ptex == null:
			continue
		var psz := Vector2(fh * float(f[2]), fh)
		_painting(root, ptex, psz, Vector3(f[0], 2.45, -3.95), Vector2.ONE, Vector2.ZERO, 0.09).name = f[3]
		_frame(root, psz, Vector3(f[0], 2.45, -3.96), gold, 0.06)
	# (apse, half-dome, Madonna fresco on the curved wall and the chancel arch: ChurchEnds.east_end)
	# (the altar group is placed by ChurchEnds.altar_xform)
	var iron := _m(Color(0.20, 0.19, 0.20), 0.6)
	# painted timber ceiling: lapis with gilt stars, carried down the top of the walls as a frieze
	var stars := _tex("ceiling_stars.png")
	if stars:
		_painting(root, stars, Vector2(LEN + 2.0, 1.6), Vector3(LEN * 0.5, 8.0, -3.96), Vector2((LEN + 2.0) / 3.2, 0.5), Vector2.ZERO, 0.15).name = "StarFrieze"
		var ceil := _painting(root, stars, Vector2(LEN + 2.0, 9.0), Vector3(LEN * 0.5, 10.6, -0.3), Vector2((LEN + 2.0) / 3.2, 9.0 / 3.2), Vector2.ZERO, 0.12)
		ceil.rotation.x = PI * 0.5
		ceil.name = "StarCeiling"
	_box(root, Vector3(LEN + 2.0, 0.12, 0.08), Vector3(LEN * 0.5, 7.16, -3.93), gold)
	# sanctuary floor: the floor material's own pavers (the old 8 m joint strips ended mid-floor and
	# read as a stray stick standing on the floor when one ran straight at the camera)
	# the Sienese dossal: Vigoroso da Siena, Dossale di Santa Giuliana (1291), poplar, five gables,
	# standing on the mensa's back edge, as wide as the mensa (scripts/world/dossal.gd)
	var ax_t := ChurchEnds.altar_xform()
	Dossal.make(root, ax_t * Vector3(0, 1.12, -0.44), rad_to_deg(ax_t.basis.get_euler().y), 1.95)
	# hanging oil lamps down the nave: the textured lamp on a chain from a wrought-iron pier bracket
	for lx in [6.0, 13.0, 20.0]:
		_nave_lamp(root, Vector3(lx, 2.45, -2.95), iron)
	_halo(root, Vector3(AUMBRY_U - 0.3, 2.35, -3.15), Color(1.0, 0.4, 0.2), 0.55)
	# confraternity banners on the piers (crimson silk, gold cross)
	var ban := _tex("banner_cross.png")
	if ban:
		for bx in [13.0, 20.0]:
			var bn := _painting(root, ban, Vector2(0.6, 1.3), Vector3(bx, 4.45, -3.35), Vector2.ONE, Vector2.ZERO, 0.05)
			var bm := bn.material_override as StandardMaterial3D
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			_box(root, Vector3(0.74, 0.035, 0.04), Vector3(bx, 5.12, -3.35), gold)
			bn.name = "Banner"
	# wall benches, stoup, celebrant's chair (env set, EnvProps.CHURCH plan); no pews in 1300
	EnvProps.dress_church(root)
	var statue := root.find_child("church_madonna", false, false)
	if statue:
		statue.visible = false   # Our Lady is the apse fresco now (Jared: painted ON the apse wall)
	# the env altar GLB joins its furnishings in the mouth of the arch
	var env_altar := root.find_child("church_altar", true, false) as Node3D
	if env_altar:
		env_altar.position = ax_t.origin
		env_altar.rotation = Vector3(0, ax_t.basis.get_euler().y, 0)
	# iron prickets with tripod feet either side of the footpace, low and symmetric about the altar
	for sx in [-1.0, 1.0]:
		var at: Vector3 = ax_t * Vector3(sx * 1.75, 0.0, 0.75)
		at.y = STEP_H
		var pk := EnvProps.spawn("church_pricket", root, at, 0.0)
		if pk != null:
			pk.name = "church_pricket_%s" % ("w" if sx < 0.0 else "e")   # unique names for both stands
			flames.append(ChurchFlame.make(root, at + Vector3(0, 1.36, 0), "candle", 0.9, 4.5))
		else:
			_pricket(root, at, iron)


## Floor pricket (wrought iron, c.1300): three scrolled tripod feet, twisted shaft, drip pan, spike,
## one beeswax candle. Stand-in until the env set's church_pricket GLB lands.
func _pricket(root: Node, at: Vector3, iron: Material) -> void:
	var p := Node3D.new()
	p.name = "Pricket"
	p.position = at
	root.add_child(p)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var leg := _box(p, Vector3(0.03, 0.03, 0.36), Vector3(cos(a) * 0.15, 0.1, sin(a) * 0.15), iron)
		leg.rotation = Vector3(0, -a + PI * 0.5, 0)
		leg.rotate_object_local(Vector3.RIGHT, 0.55)
		_cyl(p, 0.025, 0.02, Vector3(cos(a) * 0.29, 0.01, sin(a) * 0.29), iron)       # scrolled toe
	_cyl(p, 0.04, 0.08, Vector3(0, 0.22, 0), iron)                                    # knop
	for k in 6:   # twisted shaft: short rotated square sections
		var sh := _box(p, Vector3(0.032, 0.17, 0.032), Vector3(0, 0.33 + k * 0.165, 0), iron)
		sh.rotation.y = k * 0.4
	_cyl(p, 0.035, 0.05, Vector3(0, 1.0, 0), iron)                                    # collar
	_cyl(p, 0.13, 0.02, Vector3(0, 1.3, 0), iron, 0.1)                                # drip pan
	_cyl(p, 0.008, 0.06, Vector3(0, 1.33, 0), iron, 0.001)                            # spike
	_candle(p, Vector3(0, 1.31, 0), 0.34, true)


## Nave lamp: wrought-iron bracket from the pier face (wall plate, arm, strut, ring) and the env
## set's textured lamp hanging on a chain from the ring (EnvProps.hang), flame at the wick.
func _nave_lamp(root: Node, at: Vector3, iron: Material) -> void:
	var ring_y := at.y + 1.05
	var reach: float = at.z - (-3.4)
	_box(root, Vector3(0.16, 0.24, 0.04), Vector3(at.x, ring_y - 0.05, -3.4), iron)                       # wall plate
	_box(root, Vector3(0.045, 0.045, reach + 0.05), Vector3(at.x, ring_y, -3.4 + reach * 0.5), iron)        # arm
	var st := _box(root, Vector3(0.03, 0.55, 0.03), Vector3(at.x, ring_y - 0.2, -3.4 + reach * 0.4), iron)
	st.rotation.x = 0.85                                                                                       # strut
	_cyl(root, 0.035, 0.02, Vector3(at.x, ring_y - 0.02, at.z), iron)                                       # ring
	var n := Node3D.new()
	n.name = "Cesendello"
	n.position = at
	root.add_child(n)
	if EnvProps.hang("church_lamp", n, Vector3.ZERO, ring_y - 0.03 - at.y) == null:
		_cyl(n, 0.1, 0.26, Vector3(0, 0.13, 0), _m(Color(0.7, 0.55, 0.32), 0.2, Color(1.0, 0.6, 0.25), 0.9), 0.035)
	var f := ChurchFlame.make(n, Vector3(0, 0.12, 0), "lamp", 0.9, 3.4)
	f.light.light_color = Color(1.0, 0.62, 0.32)
	flames.append(f)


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
	# v0.5 drama pass: the cast is staged by ChurchDrama (walks, kneels, props, cameras)
	drama = ChurchDrama.new(self)
	add_child(drama)
	drama.build()
	anselm = drama.anselm.model
	mira = drama.mira.model
	tomas_npc = drama.tomas.model
	_crypt_gate(env)


## The crypt passage gate (demo-progression.md): an iron grille in the north aisle wall over a stair
## choked with the rubble of the collapsed lane. Seen now, opened in 1300 with Tomas's chisel.
func _crypt_gate(root: Node) -> void:
	var g := Node3D.new()
	g.name = "CryptGate"
	g.position = Vector3(CRYPT_U, 0, -3.9)
	root.add_child(g)
	var dark := _m(Color(0.13, 0.11, 0.1))
	var arch := _m(Color(0.66, 0.57, 0.45))
	_box(g, Vector3(1.3, 2.2, 0.12), Vector3(0, 1.1, -0.04), dark)                       # the stair's mouth
	var tread := _m(Color(0.36, 0.31, 0.26))
	for k in 4:   # the first treads of the stair going down, catching the candlelight (not a void)
		_box(g, Vector3(1.26, 0.05, 0.03), Vector3(0, 0.62 - k * 0.15, 0.03), tread)
		_box(g, Vector3(1.26, 0.16, 0.02), Vector3(0, 0.54 - k * 0.15, 0.025), _m(Color(0.2, 0.17, 0.15)))
	_box(g, Vector3(0.18, 2.3, 0.22), Vector3(-0.74, 1.15, 0.02), arch)                  # jambs
	_box(g, Vector3(0.18, 2.3, 0.22), Vector3(0.74, 1.15, 0.02), arch)
	_box(g, Vector3(1.66, 0.22, 0.24), Vector3(0, 2.36, 0.02), arch)                     # lintel
	for k in 4:   # rubble of the lane heaped behind the bars
		_box(g, Vector3(0.36 - k * 0.04, 0.24, 0.1), Vector3(-0.35 + k * 0.24, 0.12 + (k % 2) * 0.16, -0.06), _m(Color(0.42, 0.37, 0.31)))
	var iron := _m(Color(0.3, 0.27, 0.25), 0.5)
	for k in 7:
		_box(g, Vector3(0.035, 2.1, 0.035), Vector3(-0.54 + k * 0.18, 1.08, 0.08), iron)
	for y in [0.25, 1.15, 2.05]:
		_box(g, Vector3(1.24, 0.05, 0.04), Vector3(0, y, 0.09), iron)
	_box(g, Vector3(0.12, 0.16, 0.06), Vector3(0.48, 1.1, 0.12), iron)                   # rusted lock
	g.set_meta("env_key", "church_crypt_gate")


func surface_at(_u: float) -> String:
	return "stone"


## Floor height: nave 0, chancel step 0.18 m from STEP_U (eased over 12 cm so the body rises
## with the stride instead of popping; FootIK places each sole on the real collider).
const STEP_H := 0.18
func ground_at(u: float, _lat: float, _y: float) -> float:
	return STEP_H * smoothstep(STEP_U - 0.06, STEP_U + 0.06, u)


## LegionBoss phase-2 hook (truss, stoup)
func legion_phase2() -> void:
	drama.legion_phase2()


## Cutscene camera: ChurchDrama eases its own target and dolly; gameplay camera otherwise.
func _update_camera(delta: float) -> void:
	if drama == null or not drama.cine:
		super(delta)
		_clamp_church_camera()
		return
	var c: Dictionary = drama.update_camera(delta)
	cam_u = c.u
	cam_y = c.y
	var frame: Dictionary = preload("res://scripts/camera/side_on_frame.gd").solve(rail, cam_u, cam_y, player.lat)
	var shake := Vector2.ZERO
	if cam_shake > 0.0:
		var tt := Time.get_ticks_msec() * 0.001
		shake = Vector2(sin(tt * 37.0) + 0.5 * sin(tt * 61.0 + 1.3), cos(tt * 43.0) + 0.5 * sin(tt * 71.0 + 0.4)) * 0.67 * cam_shake * 0.016
		cam_shake = move_toward(cam_shake, 0.0, delta * 2.2)
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	preload("res://scripts/camera/side_on_frame.gd").apply(cam, frame, shake)
	cam.global_position += -cam.global_basis.z * float(c.dolly)
	# v0.6 staging: while a dialogue box is up, tilt the lens down ~8.6 deg (eased) so the speakers
	# stand clear ABOVE the box instead of behind it (full7 p3_ave: both figures hidden)
	var talking: bool = dialogue != null and dialogue.get("panel") != null and dialogue.panel.visible
	_talk_pitch = lerpf(_talk_pitch, 0.15 if talking else 0.0, 1.0 - exp(-delta * 2.4))
	if _talk_pitch > 0.001:
		cam.rotate_object_local(Vector3.RIGHT, -_talk_pitch)
	_clamp_church_camera()


var _talk_pitch := 0.0

func _clamp_church_camera() -> void:
	# Clamp the actual projected far-wall edges, not only the player's rail coordinate.
	# v0.6 set bounds: the two raked end walls (ChurchEnds) close the set. Each frame-edge ray must
	# meet its raked wall inside the wall's far end (0.6 m margin); otherwise slide the camera along x.
	var vp := get_viewport().get_visible_rect().size
	var yl := vp.y * 0.5
	var o := cam.global_position
	var shift := 0.0
	var dl := cam.project_ray_normal(Vector2(0, yl))
	var dr := cam.project_ray_normal(Vector2(vp.x, yl))
	var w0 := Vector3(0, 0, -4.3)
	var w1: Vector3 = ChurchEnds.west_end()
	var wl := w0 + (w1 - w0) * (1.0 - 0.6 / ChurchEnds.WEST_LEN)
	if absf(dl.z) > 0.001:
		var need := wl.x - dl.x * (wl.z - o.z) / dl.z   # camera x whose left-edge ray passes wl
		if o.x < need:
			shift = need - o.x
	var e0: Vector3 = ChurchEnds.E_HINGE
	var e1: Vector3 = ChurchEnds.east_end_pt()
	var el := e0 + (e1 - e0) * (1.0 - 0.6 / ChurchEnds.E_LEN)
	if absf(dr.z) > 0.001:
		var need_r := el.x - dr.x * (el.z - o.z) / dr.z
		if o.x + shift > need_r:
			shift = need_r - o.x
	cam.global_position.x += shift
	cam_u += shift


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
	player.placed = false   # move the body too (physics re-derives u from it)
	player.revive()
	cam_u = player.u
	busy = false
	if stage == "fight":
		_spawn_thieves()
	elif stage == "legion" and drama.legion:
		drama.legion.restart_phase()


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
			drama.explore(delta)
		"fight":
			if enemies.is_empty() and not busy:
				drama.after_fight()
		"legion":
			drama.beads_step()
		"drama":
			if drama.beads_step():
				return
			if drama.stage == "lamp":
				drama.lamp_step()
		"after":
			if drama.beads_step():
				return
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
	drama.intro()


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
	Music.hold("fight", "ambush")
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
	Music.hold("fight", "")   # no music over the deaths: wind only (handoff E)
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
