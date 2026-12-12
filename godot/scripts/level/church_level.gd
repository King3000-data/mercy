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
const CRYPT_U := 24.3   # crypt passage gate, north aisle (opened in 1300 with the chisel)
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
	_box(root, Vector3(LEN + 4.0, 0.4, 10.0), Vector3(LEN * 0.5, -0.2, 0.0), floor_m, true)
	_box(root, Vector3(35.0, 10.0, 0.6), Vector3(15.5, 5.0, -4.3), plaster)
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
	_box(root, Vector3(LEN - STEP_U + 1.0, 0.18, 9.0), Vector3((STEP_U + LEN + 1.0) * 0.5, 0.09, -0.5), stone_dk, true)   # v0.5: collider (feet sank 18 cm)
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
	# west door (open, daylight beyond) and holy-water stoup
	# West portal: the drama's WestDoor/Leaf contract (P6 battering, riders, Mira taken) lives on the
	# north wall at DOOR_U. The ChurchShell end-portal was never wired, and removing this call left
	# `outside_glow`/`door_leaf` null, which crashed P6 and hung the unattended prologue.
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
	_madonna_panel(root, Vector3(MIRA_U + 0.4, 2.3, -3.93))
	var stand := Node3D.new()
	stand.position = Vector3(MIRA_U - 0.6, 0.0, -2.9)
	root.add_child(stand)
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
	# aumbry: carved stone frame with a trefoil head, iron door on strap hinges, the mason's mark
	var aum := Node3D.new()
	aum.name = "Aumbry"
	aum.position = Vector3(AUMBRY_U, 1.75, -3.94)
	root.add_child(aum)
	var carve := _m(Color(0.74, 0.66, 0.53))
	_box(aum, Vector3(0.86, 1.08, 0.05), Vector3(0, 0, 0.0), _m(Color(0.04, 0.035, 0.03)))          # recess
	for sx in [-1.0, 1.0]:
		_box(aum, Vector3(0.12, 1.2, 0.14), Vector3(sx * 0.49, 0.0, 0.07), carve)                    # jambs
		_box(aum, Vector3(0.04, 1.12, 0.03), Vector3(sx * 0.415, 0.0, 0.15), stone_dk)               # chamfer
		var hd := _box(aum, Vector3(0.6, 0.12, 0.14), Vector3(sx * 0.24, 0.72, 0.07), carve)         # gable head
		hd.rotation.z = -sx * 0.42
	_box(aum, Vector3(1.1, 0.12, 0.16), Vector3(0, -0.66, 0.08), carve)                              # sill
	_cyl(aum, 0.07, 0.05, Vector3(0, 0.74, 0.12), stone_dk).rotation.x = PI * 0.5                   # trefoil oculus
	var door := Node3D.new()
	door.name = "AumbryDoor"
	door.position = Vector3(0, 0, 0.09)
	aum.add_child(door)
	var ironp := _m(Color(0.17, 0.155, 0.15), 0.55)
	_box(door, Vector3(0.66, 0.92, 0.03), Vector3.ZERO, ironp)
	for hy in [-0.3, 0.3]:
		_box(door, Vector3(0.6, 0.06, 0.02), Vector3(-0.03, hy, 0.02), _m(Color(0.1, 0.09, 0.09)))    # strap hinges
		for rx in [-0.25, -0.05, 0.15]:
			_cyl(door, 0.012, 0.015, Vector3(rx, hy, 0.035), _m(Color(0.3, 0.27, 0.24))).rotation.x = PI * 0.5
	_box(door, Vector3(0.12, 0.16, 0.02), Vector3(0.22, 0.0, 0.025), _m(Color(0.26, 0.22, 0.17)))   # lock plate
	_box(door, Vector3(0.02, 0.05, 0.03), Vector3(0.22, -0.01, 0.04), _m(Color(0.03, 0.03, 0.03)))  # keyhole
	# Tomas's mason's mark, incised in the right jamb: a square (set-square) and a hook
	var mark := Node3D.new()
	mark.name = "MasonMark"
	mark.position = Vector3(0.49, 0.36, 0.145)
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
	var lamp := Node3D.new()
	lamp.position = Vector3(AUMBRY_U - 0.3, 2.85, -3.2)
	root.add_child(lamp)
	_cyl(lamp, 0.005, 0.12, Vector3(0, 0.5, 0), iron)
	# red glass cup lit from within by its floating wick, in a gilt cradle on three chains
	var cup_m := _m(Color(0.62, 0.10, 0.07), 0.25, Color(0.95, 0.22, 0.08), 1.2)
	cup_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cup_m.albedo_color.a = 0.8
	var cup := _cyl(lamp, 0.085, 0.15, Vector3(0, 0, 0), cup_m, 0.05)
	cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cyl(lamp, 0.1, 0.025, Vector3(0, 0.075, 0), _gold(), 0.1)
	for k in 3:
		var a := k * TAU / 3.0
		var ch := _cyl(lamp, 0.004, 0.44, Vector3(cos(a) * 0.045, 0.29, sin(a) * 0.045), iron)
		ch.rotation = Vector3(sin(a) * 0.18, 0, -cos(a) * 0.18)
	var lf := ChurchFlame.make(lamp, Vector3(0, 0.06, 0), "lamp", 1.15, 3.6)
	lf.light.light_color = Color(1.0, 0.45, 0.25)
	sanctuary_lamp = lf.light
	sanctuary_fire = lf
	flames.append(lf)
	sanctuary_flame = cup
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
	# two candlesticks symmetric on the mensa (as the camera sees it), the altar cross between them
	# (Innocent III, De sacro altaris mysterio II.21; church-accuracy.md item 2)
	for sx in [-0.4, 0.4]:
		_cyl(altar, 0.07, 0.04, Vector3(sx, 1.12, -0.9), _gold())
		_cyl(altar, 0.018, 0.3, Vector3(sx, 1.28, -0.9), _gold())
		_cyl(altar, 0.05, 0.02, Vector3(sx, 1.43, -0.9), _gold())
		_candle(altar, Vector3(sx, 1.44, -0.9), 0.36)
	var acr := Node3D.new()
	acr.name = "AltarCross"
	acr.position = Vector3(0, 1.1, -0.9)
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
	_box(root, Vector3(0.26, 0.3, 5.4), Vector3(STEP_U, 2.27, -1.3), wood).name = "RoodBeam"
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
	_box(root, Vector3(LEN + 4.0, 0.14, 0.05), Vector3(LEN * 0.5, 1.18, -3.97), red)
	_box(root, Vector3(LEN + 4.0, 0.05, 0.05), Vector3(LEN * 0.5, 1.28, -3.96), gold)
	_box(root, Vector3(LEN + 4.0, 0.1, 0.05), Vector3(LEN * 0.5, 3.6, -3.97), red)
	_box(root, Vector3(LEN + 4.0, 0.04, 0.05), Vector3(LEN * 0.5, 3.68, -3.96), ochre)
	# saints frescoes in the bays (hand-painted; plausible c.1300 Tuscan programme)
	var saints := _tex("saints_fresco.png")
	if saints:
		# fresco register 1.42-3.70 m between the dado band and the window band; one panel per bay,
		# centred under that bay's lancet and clear of the piers (6, 13, 20, 26), door and side altar
		# v0.5 layout: register 1.45-3.45 m; every panel >= 0.4 m clear of piers (6, 13, 20, 26 +-0.45),
		# the west door (0.95-2.65), the side altar (10.3-11.5) and the crypt gate (23.5-25.1)
		var fh := 2.0
		for f in [[4.3, Vector2(0.0, 0), "FrescoSaints1"], [8.0, Vector2(0.6, 0), "FrescoSaints2"], [21.75, Vector2(0.2, 0), "FrescoSaints4"]]:
			_painting(root, saints, Vector2(fh * 0.8, fh), Vector3(f[0], 2.45, -3.95), Vector2(0.4, 1), f[1]).name = f[2]
			_frame(root, Vector2(fh * 0.8, fh), Vector3(f[0], 2.45, -3.96), gold, 0.06)
		_painting(root, saints, Vector2(fh * 2.0, fh), Vector3(16.5, 2.45, -3.95)).name = "FrescoSaints3"
		_frame(root, Vector2(fh * 2.0, fh), Vector3(16.5, 2.45, -3.96), gold, 0.06)
	# apse: a deep painted niche behind the altar with the Virgin and Child on gold
	var apse := _tex("apse_fresco.png")
	var ax := ALTAR_U   # centred on the altar
	_box(root, Vector3(5.4, 6.4, 0.2), Vector3(ax, 3.2, -3.92), _m(Color(0.22, 0.08, 0.07)))   # apse ground, deep red
	if apse:
		_painting(root, apse, Vector2(4.2, 2.37), Vector3(ax, 4.2, -3.8), Vector2.ONE, Vector2.ZERO, 0.06).name = "ApseFresco"
	_frame(root, Vector2(4.2, 2.37), Vector3(ax, 4.2, -3.81), gold, 0.1)
	# rounded arch over the apse (voussoirs in alternating stone and red)
	for i in 13:
		var a := PI * float(i) / 12.0
		var v := _box(root, Vector3(0.42, 0.22, 0.24), Vector3(ax + cos(a) * 2.5, 5.55 + sin(a) * 0.7, -3.7), stone_for(i, red))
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
	# sanctuary floor: plain stone slabs (the old cosmatesque sheet glared white). Slab joints only.
	for k in range(int(STEP_U) + 1, int(LEN) + 1):
		_box(root, Vector3(0.02, 0.004, 8.0), Vector3(float(k), 0.182, -0.5), _m(Color(0.2, 0.16, 0.13)))
	# gilded dossal (Sienese panel) centred behind the altar, standing on the mensa's back edge
	var dossal := _tex("dossal.png")
	if dossal:
		_painting(root, dossal, Vector2(2.0, 0.9), Vector3(ALTAR_U, 1.78, -2.78), Vector2.ONE, Vector2.ZERO, 0.05).name = "Dossal"
		_frame(root, Vector2(2.0, 0.9), Vector3(ALTAR_U, 1.78, -2.79), gold, 0.06)
	# hanging oil lamps down the nave, and a halo on the sanctuary lamp
	for lx in [6.0, 13.0, 20.0]:   # one per pier, on its bracket
		_cesendello(root, Vector3(lx, 2.75, -2.95), iron)
	_halo(root, Vector3(AUMBRY_U - 0.3, 2.85, -3.15), Color(1.0, 0.4, 0.2), 0.55)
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
	# benches along the wall (no pews in 1300)
	for bx in [4.3, TOMAS_AT]:   # under the fresco of bay 1; Tomas's bench in bay 3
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
	var dark := _m(Color(0.05, 0.04, 0.045))
	var arch := _m(Color(0.66, 0.57, 0.45))
	_box(g, Vector3(1.3, 2.2, 0.12), Vector3(0, 1.1, -0.04), dark)                       # the stair's mouth
	_box(g, Vector3(0.18, 2.3, 0.22), Vector3(-0.74, 1.15, 0.02), arch)                  # jambs
	_box(g, Vector3(0.18, 2.3, 0.22), Vector3(0.74, 1.15, 0.02), arch)
	_box(g, Vector3(1.66, 0.22, 0.24), Vector3(0, 2.36, 0.02), arch)                     # lintel
	for k in 4:   # rubble of the lane heaped behind the bars
		_box(g, Vector3(0.36 - k * 0.04, 0.24, 0.1), Vector3(-0.35 + k * 0.24, 0.12 + (k % 2) * 0.16, -0.06), _m(Color(0.42, 0.37, 0.31)))
	var iron := _m(Color(0.16, 0.15, 0.15))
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
	_clamp_church_camera()


func _clamp_church_camera() -> void:
	# Clamp the actual projected far-wall edges, not only the player's rail coordinate.
	var vp := get_viewport().get_visible_rect().size
	var yl := vp.y * 0.5
	var a := cam.project_position(Vector2(0, yl), 13.6)
	var b := cam.project_position(Vector2(vp.x, yl), 13.6)
	var shift := 0.0
	if a.x < -0.2:
		shift = -0.2 - a.x
	if b.x + shift > 36.8:
		shift += 36.8 - (b.x + shift)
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
