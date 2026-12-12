class_name ChurchDrama
extends Node
const ChurchEnds := preload("res://scripts/level/church_ends.gd")
## The 1295 prologue in Santa Maria Assunta, staged in-engine (15-demo-spec PROLOGUE P2-P13).
## church_level.gd builds the space and owns the player/camera; this node owns the cast and runs
## every beat with walking, kneeling, props, camera moves, pauses and music / silence cues.
##
##   P2 Vespers ends ......... Benedicamus; Anselm shows Elias the aumbry and the lamp; sits at his chair
##   P3 the vigil ............ free roam. Mira: sparrow, Mamma's song, the Ave, the knock game (any order,
##                             all optional); Our Lady's panel; holy water; confession
##   P4 Tomas and the stones . required: the mason's mark, the mason's knock, the grip, "keep her by you"
##   P5 the bell ............. Anselm goes for oil; Elias prays; the bell tolls once, no one at the rope
##   P6 the doors ............ shouting outside for the mason and for lost boys; Tomas gives Mira's hand;
##                             Anselm kneels and consumes the Hosts; the door breaks; torches; two rush in
##                             (buckler fight); the silent riders stand in the doorway
##   P7 Tomas ................ Vieri accuses; Tomas lifts his hammer; the blow is off-frame; hold / let go
##   P8 Mira ................. carried to the door, knocks three times; Anselm bars the door, is cut down
##   P9 Ugolino .............. the grey friar takes the empty pyx; curse; candles die (not the lamp);
##                             windows burst; the shepherds flee
##   P10 Legion .............. boss (legion_boss.gd), Anselm's Exsurgat in phase 3
##   P11 the cost ............ Vieri's grief, absolution, the sword, "Bring her home", the lamp put out
##   P12 Cecco ............... the boy under the fallen truss: lift it, or walk past
##   P13 dawn ................ the burial told, Mamma's candle relit: "Help me find her." -> the door
##
## Autotest hook: `waiting` names the player action the drama is waiting for (see church_autotest.gd).

signal beat(name: String)

## Mira's bone-bead paternoster (demo-progression.md): the cord snaps in P8; the first beads lie in the
## nave and the doorway. Each found bead plays a memory line (pro.bead_<n>); story only, no stat.
const BEADS := [
	{"id": "church_1", "u": 3.1, "lat": -1.9, "scene": "pro.bead_1"},
	{"id": "church_2", "u": 4.6, "lat": -0.9, "scene": "pro.bead_2"},
	{"id": "church_3", "u": 7.4, "lat": -0.4, "scene": "pro.bead_3"},
	{"id": "church_4", "u": 11.8, "lat": -0.7, "scene": "pro.bead_4"},
]
var beads: Array = []   # [{def, node}]

var L: Node                      # ChurchLevel
var anselm: StageActor
var mira: StageActor
var tomas: StageActor
var vieri: StageActor
var shepherds: Array = []
var riders: Array = []
var ugolino: StageActor
var cecco: StageActor
var legion: LegionBoss
var truss: Node3D
var _pin_z := 0.08   # the truss pose on Cecco's legs (P12), from _pin_truss_on
var _pin_y := 0.16
var rope_pivot: Node3D
var door_leaf: Node3D
var outside_glow: OmniLight3D
var moon: OmniLight3D
var stage := "p2"
var waiting := ""
var waiting_u := 0.0
var done: Dictionary = {}
var mira_asleep := false
var cine := false
var cine_u := 0.0
var cine_y := 0.0
var cine_dolly := 0.0
var _cu := 0.0
var _cy := 0.0
var _cd := 0.0
var _hold := 0.0

const MIRA_OPTS := [
	{"key": "sparrow", "text": "Show her the sparrow", "scene": "pro.sparrow"},
	{"key": "ave", "text": "Pray the Ave with her", "scene": "pro.ave"},
	{"key": "knock", "text": "Play the knock", "scene": "pro.knock"},
	{"key": "song", "text": "Hum Mamma's song", "scene": "pro.song"},   # last: she falls asleep
]


func _init(level: Node) -> void:
	L = level
	name = "ChurchDrama"


# ================================================================== cast & set

func build() -> void:
	var cast := "res://assets/characters/"
	anselm = StageActor.spawn(L, cast + "anselm/anselm.glb", "anselm", L.STEP_U + 4.1, -0.9, StageActor.yaw_for(-1.0, 0.6))
	mira = StageActor.spawn(L, cast + "mira/mira.glb", "mira", 20.2, -0.5, StageActor.yaw_for(1.0, 0.4))
	tomas = StageActor.spawn(L, cast + "tomas/tomas.glb", "tomas", 19.4, -0.7, StageActor.yaw_for(1.0, 0.4))
	_rig_rope()
	_rig_door()


func _rig_rope() -> void:
	rope_pivot = Node3D.new()
	rope_pivot.name = "RopePivot"
	L.env.add_child(rope_pivot)
	rope_pivot.position = Vector3(L.ROPE_U, 10.55, -3.55)   # the bell hole in the boarded ceiling
	for c in L.env.get_children():
		if c is MeshInstance3D and absf(c.position.x - L.ROPE_U) < 0.3 and absf(c.position.z + 3.55) < 0.02 and c.position.y < 10.4:
			c.reparent(rope_pivot, true)


## v0.6c: the two west-door leaves (hinge pivots built by ChurchEnds.west_front).
func _door_leaves() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for nm in ["LeafN", "LeafS"]:
		var n := L.env.find_child(nm, true, false) as Node3D
		if n:
			out.append(n)
	return out


func _rig_door() -> void:
	var d: Node3D = L.env.get_node_or_null("WestDoor")
	if d == null:
		# never let a set change null the P6 door beat (it crashed and hung the prologue once)
		push_warning("ChurchDrama: no WestDoor in the set; using an empty pivot at DOOR_U")
		d = Node3D.new()
		d.name = "WestDoor"
		d.position = Vector3(L.DOOR_U - 0.2, 0, -3.93)
		L.env.add_child(d)
	# v0.6c: the oak leaves are hinged pivots of their own (LeafN/LeafS, see _door_leaves); nothing is
	# reparented any more (the old loop dragged the bar keepers into a phantom leaf)
	door_leaf = d.get_node_or_null("LeafS") as Node3D
	outside_glow = OmniLight3D.new()
	outside_glow.light_color = Color(0.55, 0.65, 1.0)   # v0.6c: moonlight + torchlight from the piazza, not an orange slab
	outside_glow.light_energy = 0.0
	outside_glow.omni_range = 6.0
	outside_glow.position = Vector3(0, 1.4, 0.4)
	d.add_child(outside_glow)


func _spawn(path: String, who: String, u: float, lat: float, tint := Color(0, 0, 0, 0), scl := 1.0) -> StageActor:
	var a := StageActor.spawn(L, path, who, u, lat, 0.0, scl)
	if tint.a > 0.0:
		a.model.set_tint(tint, tint.a)
	return a


## v0.6b: a period figure on the game's human base (elias_modular.glb + StyleCast kit: gambeson,
## coif, surcoat; "captain" = the Count's riders in blackened mail and the closed great helm).
func _spawn_human(kind: String, who: String, u: float, lat: float, tint := Color(0, 0, 0, 0)) -> StageActor:
	var a := _spawn("res://assets/characters/elias/elias_modular.glb", who, u, lat, tint)
	preload("res://scripts/actors/style_cast.gd").dress(a.model, kind, hash(who))   # per-figure dye (villagers)
	return a


# ================================================================== camera

func cam_to(u: float, y := 0.0, dolly := 0.0, snap := false) -> void:
	if not cine:
		_cu = L.cam_u
		_cy = L.cam_y
		_cd = 0.0
	cine = true
	cine_u = u
	cine_y = y
	cine_dolly = dolly
	if snap:
		_cu = u
		_cy = y
		_cd = dolly


func cam_release() -> void:
	cine_u = L.player.u
	cine_y = L.player.y
	cine_dolly = 0.0
	await _wait(0.9)
	L.cam_u = _cu
	L.cam_y = _cy
	cine = false


## called by ChurchLevel._update_camera while `cine` is on: eased, never a cut unless snap was asked
func update_camera(delta: float) -> Dictionary:
	var k := 1.0 - exp(-delta * 1.8)
	_cu = lerpf(_cu, cine_u, k)
	_cy = lerpf(_cy, cine_y, k)
	_cd = lerpf(_cd, cine_dolly, k)
	return {"u": _cu, "y": _cy, "dolly": _cd}


# ================================================================== helpers

func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _say(scene: String) -> void:
	print("DRAMA say ", scene)
	await L.dialogue.play_scene(scene)
	print("DRAMA said ", scene)


func _mark(n: String) -> void:
	print("BEAT ", n)
	Music.beat(n)   # music pass v0.6: beat -> score cue (Music.BEATS)
	beat.emit(n)


func _cut(on: bool) -> void:
	L.busy = on
	L.player.set_cutscene(on)


## Elias walks in a cutscene: eased speed, Walk clip rate matched to ground speed, turns first.
func elias_walk(to_u: float, speed := 1.1) -> void:
	var p: Player = L.player
	var dist := absf(to_u - p.u)
	if dist < 0.05:
		return
	p.set_cutscene(true)
	p.facing = signf(to_u - p.u)
	await _wait(0.15)
	p.visual.play("Walk", 0.35, 0.3)
	var v := 0.0
	# The player's own physics_step re-derives `u` from the body every frame (and holds the body
	# still in cutscene state), so writing `u` alone never moved Elias and this loop hung the
	# prologue after "DRAMA rising". Re-place the body each frame, and bound the walk by time.
	var guard := dist / maxf(speed, 0.1) * 3.0 + 4.0
	while absf(to_u - p.u) > 0.01:
		var d := get_process_delta_time()
		guard -= d
		if guard <= 0.0:
			push_warning("elias_walk timed out at u=%.2f (to %.2f)" % [p.u, to_u])
			warp_elias(to_u)
			break
		var left := absf(to_u - p.u)
		v = move_toward(v, speed * clampf(left / 0.55, 0.25, 1.0), 2.4 * d)
		p.u += signf(to_u - p.u) * minf(v * d, left)
		# seat on the highest floor under the capsule's leading edge: seated at ground_at(u) the
		# capsule's front clipped the 18 cm chancel step and was pushed back each frame (stalled 25.79)
		p.y = maxf(L.ground_at(p.u, 0, 0), L.ground_at(p.u + signf(to_u - p.u) * 0.4, 0, 0))
		p.placed = false   # physics_step -> _place() puts the body at the new u
		p.visual.anim.speed_scale = clampf(v / StageActor.WALK_CLIP_SPEED, 0.25, 1.6)
		await get_tree().process_frame
	p.visual.play("Idle", 0.4)
	p.visual.anim.speed_scale = 1.0


## Moves Elias's body to `u` (setting `u` alone is undone by the player's physics step).
func warp_elias(to_u: float) -> void:
	var p: Player = L.player
	p.u = to_u
	p.y = L.ground_at(to_u, 0, 0)
	p.placed = false


## Waits until a staged actor stops walking, never longer than `limit` seconds.
func _until_still(a: StageActor, limit := 20.0) -> void:
	while is_instance_valid(a) and a.moving and limit > 0.0:
		limit -= get_process_delta_time()
		await get_tree().process_frame


func elias_face(dir: float) -> void:
	L.player.facing = signf(dir) if dir != 0.0 else 1.0


func elias_kneel(on: bool) -> void:
	L.player.kneeling = on
	L.player.set_cutscene(true)


func _await_action(what: String, u := 0.0) -> void:
	waiting = what
	waiting_u = u
	while waiting != "":
		await get_tree().process_frame


func _prompt(text: String) -> void:
	L.hud.prompt(Devices.hint(text))


func _near(u: float, r := 1.2) -> bool:
	return absf(L.player.u - u) < r


func _flag(f: String) -> void:
	StoryState.set_flag(f)


# ================================================================== P2 Vespers

func intro() -> void:
	if L.args.has("paintcheck") or L.args.has("diag") or L.args.has("skipintro"):
		_settle_vigil()
		return
	_cut(true)
	stage = "p2"
	warp_elias(23.6)
	L.player.y = L.ground_at(23.6, 0, 0)
	L.player.facing = 1.0
	cam_to(26.0, 0.6, 1.2, true)
	await L.hud.title_card(StoryDates.prologue("church_card_place", "Santa Maria Assunta, Monteriggioni"), StoryDates.prologue("church_card_date", "Lent"), 3.6)
	_mark("p2_vespers")
	elias_kneel(true)
	tomas.kneel()
	mira.kneel()
	anselm.face(-1.0, 0.7)
	await _wait(1.6)
	anselm.act("Idle_Talking", 0.4)
	await _say("pro.vespers")
	anselm.act("Idle", 0.4)
	await _wait(0.8)
	print("DRAMA rising")
	elias_kneel(false)
	await tomas.rise()
	print("DRAMA risen")
	mira.rise()
	await _wait(0.6)
	print("DRAMA to aumbry")
	# Anselm takes Elias to the aumbry
	cam_to(L.AUMBRY_U - 0.6, 0.6, 1.6)
	anselm.walk_to(L.AUMBRY_U - 0.6, 0.9)
	await elias_walk(L.AUMBRY_U - 1.6, 1.0)
	await _until_still(anselm)
	print("DRAMA at aumbry")
	anselm.face_wall()
	await _wait(0.6)
	anselm.act("Interact", 0.4)
	_mark("p2_aumbry")
	await _wait(0.7)
	anselm.face(-1.0, 0.6)
	await _say("pro.vespers_aumbry")
	await _wait(0.5)
	# Anselm to his chair; Tomas sits at the back; Mira kneels at her mother's candle
	anselm.walk_to(L.ANSELM_U + 0.9, 0.8, false, -3.1)   # to his confession seat by the wall
	tomas.walk_to(L.TOMAS_AT, 0.95, false, -3.3)   # the wall bench
	mira.walk_to(L.MIRA_U - 0.6, 1.2)
	await _wait(2.5)
	cam_release()
	await _until_still(anselm)
	anselm.face_camera()
	anselm.sit()
	await _until_still(mira)
	await _until_still(tomas)
	mira.face(1.0, -0.45)   # three-quarter profile toward Our Lady
	await mira.turn_done(1.0)
	mira.kneel()
	tomas.face_camera()
	tomas.sit()
	stage = "vigil"
	L.player.set_cutscene(false)
	L.busy = false
	Game.show_toast(Devices.hint("{move} walk   {interact} speak / use   Hold {pray} pray"), 5.0)


## Cast in their vigil places at once (layout reviews, skipintro).
func _settle_vigil() -> void:
	anselm.u = L.ANSELM_U + 0.9
	anselm.lat = -3.1
	anselm.face_camera()
	anselm.sit()
	tomas.u = L.TOMAS_AT
	tomas.lat = -3.3
	tomas.face_camera()
	tomas.sit()
	mira.u = L.MIRA_U - 0.6
	mira.face(1.0, -0.45)   # three-quarter profile toward Our Lady (never a back-to-camera blob)
	mira.kneel()
	warp_elias(23.6)
	L.player.y = L.ground_at(23.6, 0, 0)
	stage = "vigil"
	L.busy = false
	L.player.set_cutscene(false)


# ================================================================== P3 / P4 free roam

func explore(delta: float) -> void:
	if stage != "vigil" or waiting != "":
		return
	var p: Player = L.player
	if _near(L.STOUP_U, 0.8) and not done.has("stoup"):
		_prompt("{interact} bless yourself with holy water")
		if Input.is_action_just_pressed("interact"):
			_stoup()
		return
	if _near(mira.u, 1.0):
		_prompt("{interact} speak with Mira")
		if Input.is_action_just_pressed("interact"):
			_mira_talk()
		return
	if _near(L.MIRA_U + 0.4, 0.5) and not done.has("madonna"):
		_prompt("{interact} look at Our Lady")
		if Input.is_action_just_pressed("interact"):
			_simple("madonna", "pro.madonna", L.MIRA_U + 0.4, 1.3)
		return
	if _near(tomas.u, 1.0) and not done.has("tomas"):
		_prompt("{interact} speak with your father")
		if Input.is_action_just_pressed("interact"):
			_tomas_stones()
		return
	if _near(anselm.u, 1.0) and not L.confessed and not done.has("anselm_left"):
		_prompt("{interact} ask Father Anselm to hear your confession")
		if Input.is_action_just_pressed("interact"):
			L._confession()
		return
	if done.has("tomas") and done.has("mira") and not done.has("anselm_left") and p.u < L.ANSELM_U - 4.0:
		_anselm_leaves()
		return
	if _near(L.PRAY_U, 1.1):
		if not done.has("anselm_left"):
			_prompt("Hold {pray} to pray before the altar")
		else:
			_prompt("Hold {pray} to pray before the altar. Keep the vigil.")
		if p.state == "pray":
			p.pray_hold += delta
			if p.pray_hold >= 1.2:
				p.pray_hold = -999.0
				if done.has("anselm_left"):
					_bell()
				else:
					_short_prayer()
		return
	if done.has("anselm_left"):
		_prompt("Pray before the altar ({pray})")
		return
	L.hud.prompt("")


func _stoup() -> void:
	done["stoup"] = true
	_cut(true)
	L.player.facing = 1.0
	L.player.visual.play("Interact", 0.3)
	Fx.sfx("sacred.prayer", L.player.center())
	await _wait(0.9)
	Game.show_toast("In nomine Patris, et Filii, et Spiritus Sancti.", 2.6)
	await _wait(1.2)
	_cut(false)


func _simple(key: String, scene: String, look_u: float, hold := 0.8) -> void:
	done[key] = true
	_cut(true)
	elias_face(look_u - L.player.u)
	cam_to(look_u, 0.9, 1.0)
	await _wait(hold)
	await _say(scene)
	await cam_release()
	_cut(false)


func _short_prayer() -> void:
	_cut(true)
	elias_kneel(true)
	Fx.sfx("sacred.prayer", L.player.center())
	await _say("pro.pray")
	Fx.sfx("sacred.prayer.end", L.player.center())
	await _wait(0.6)
	elias_kneel(false)
	await _wait(0.5)
	_cut(false)


func _mira_talk() -> void:
	_cut(true)
	elias_face(mira.u - L.player.u)
	if mira_asleep:
		await _wait(0.4)
		Game.show_toast("She is asleep against the pew. Let her sleep.", 2.6)
		await _wait(1.6)
		_cut(false)
		return
	mira.face_u(L.player.u, 0.5)
	await mira.turn_done()
	mira.act("Idle", 0.4)
	if not done.has("mira"):
		done["mira"] = true
		cam_to((mira.u + L.player.u) * 0.5, 0.8, 1.4)
		_mark("p3_mira")
		mira.act("Idle_Talking", 0.4)
		await _say("pro.mira")
		mira.act("Idle", 0.4)
	else:
		cam_to((mira.u + L.player.u) * 0.5, 0.8, 1.4)
	var opts: Array = []
	var keys: Array = []
	for o in MIRA_OPTS:
		if not done.has(o.key):
			opts.append({"text": o.text, "action": "ui_accept", "tone": "mercy"})
			keys.append(o)
	if opts.is_empty():
		await _wait(0.4)
		await cam_release()
		_mira_face_panel()
		_cut(false)
		return
	opts.append({"text": "Later.", "action": "ui_cancel", "tone": ""})
	var pick: int = await L.dialogue.choose(opts, DialogueBox.lines_for("pro.mira_menu")[0])
	if pick < 0 or pick >= keys.size():
		await L.dialogue.close()
		await cam_release()
		_mira_face_panel()
		_cut(false)
		return
	var o: Dictionary = keys[pick]
	done[o.key] = true
	await L.dialogue.close()
	match o.key:
		"sparrow":
			await _sparrow()
		"song":
			await _song()
		"ave":
			await _ave()
		"knock":
			await _knock_game()
	await cam_release()
	if not mira_asleep and o.key != "knock":
		_mira_face_panel()
	_cut(false)


func _sparrow() -> void:
	_mark("p3_sparrow")
	elias_kneel(true)
	mira.kneel()
	await _wait(1.2)
	await _say("pro.sparrow")
	_flag("prologue_sparrow_promised")
	await _wait(0.8)
	elias_kneel(false)
	await mira.rise()


func _song() -> void:
	_mark("p3_song")
	mira.sit()
	await _wait(1.0)
	await _say("pro.song")
	# hold {pray} to hum: the candles lean as if listening; Mira's head drops
	L.hud.prompt(Devices.hint("Hold {pray} to hum"))
	waiting = "hold_pray"
	var hummed := 0.0
	var tune_t := 0.0
	while hummed < 6.0:
		var d := get_process_delta_time()
		if Input.is_action_pressed("pray"):
			hummed += d
			tune_t -= d
			if tune_t <= 0.0:
				tune_t = 2.4
				Fx.sfx("sacred.prayer", L.player.center(), {"volume_db": -14.0})
			for f in L.flames:
				f.set_lean(0.15 * sin(Time.get_ticks_msec() * 0.001))
		await get_tree().process_frame
	waiting = ""
	L.hud.prompt("")
	for f in L.flames:
		f.set_lean(0.0)
	await _say("pro.song_end")
	mira.act("Crouch_Idle", 0.9, 0.2)
	mira_asleep = true
	_flag("prologue_song")
	await _wait(1.5)


func _ave() -> void:
	# v0.6 staging: the two kneel either side of Our Lady's panel (MIRA_U + 0.4), 1.5 m apart, each
	# in a three-quarter profile toward her, so neither hides the other and Mira's kneel reads
	await elias_walk(L.MIRA_U - 0.35, 0.9)
	await mira.walk_to(L.MIRA_U + 1.15, 0.9)
	elias_face(1.0)
	await _wait(1.0)
	elias_kneel(true)
	mira.face(-1.0, -0.45)
	await mira.turn_done()
	mira.kneel()
	# v0.6b: framed low so both kneeling figures (knees included) sit above the dialogue box
	cam_to(L.MIRA_U + 0.4, 0.35, 1.0)
	await _wait(2.2)
	_mark("p3_ave")
	await _say("pro.ave")
	_flag("prologue_prayed_for_the_lord")   # the grey-horse lord (Corrado) remembered later
	await _wait(1.0)
	elias_kneel(false)
	await mira.rise()


func _knock_game() -> void:
	_mark("p3_knock")
	mira.act("Idle_Talking", 0.4)
	await _say("pro.knock")
	mira.act("Idle", 0.3)
	# she runs giggling behind the pier at 13 m and hides
	await mira.walk_to(13.25, 2.4, true, -1.2)
	mira.face_wall()
	await cam_release()
	_cut(false)
	waiting = "knock"
	waiting_u = 12.6
	var knocks := 0
	var pier := Vector3(13.0, 1.2, -3.4)
	while knocks < 3:
		if _near(12.6, 0.7) and not L.busy:
			_prompt("{interact} knock on the pier (%d/3)" % knocks)
			if Input.is_action_just_pressed("interact"):
				knocks += 1
				L.player.visual.play("Punch_Jab", 0.12, 0.6, true)
				Fx.sfx("env.latch", pier, {"volume_db": -4.0})
		else:
			_prompt("Find Mira's pier and knock: {interact}")
		await get_tree().process_frame
	waiting = ""
	L.hud.prompt("")
	_cut(true)
	await _wait(0.9)
	for k in 3:
		Fx.sfx("env.latch", pier + Vector3(0.3, 0, 0), {"volume_db": -8.0})
		await _wait(0.42)
	await _wait(0.7)
	await mira.walk_to(12.4, 1.4, false, -0.5)
	mira.face_u(L.player.u, 0.5)
	cam_to(12.6, 0.8, 1.4)
	await _say("pro.knock_end")
	_flag("prologue_knock")
	await _wait(0.5)
	await mira.walk_to(L.MIRA_U - 0.6, 1.0)   # awaited: the next talk must find her back at her candle
	_mira_face_panel()


## Mira turns to Our Lady's panel in a three-quarter profile (never a back-to-camera blob).
func _mira_face_panel() -> void:
	mira.face(1.0 if mira.u < L.MIRA_U + 0.4 else -1.0, -0.45)


func _tomas_stones() -> void:
	done["tomas"] = true
	_cut(true)
	elias_face(tomas.u - L.player.u)
	tomas.act("Idle", 0.5)
	await _wait(0.6)
	tomas.face_u(L.player.u, 0.5)
	cam_to((tomas.u + L.player.u) * 0.5, 0.8, 1.3)
	_mark("p3_tomas_back")
	await _say("pro.tomas_back")
	await _wait(0.6)
	# P4: to the aumbry, the mark, the knock, the grip
	cam_to(L.AUMBRY_U - 0.4, 1.0, 1.6)
	tomas.walk_to(L.AUMBRY_U + 0.5, 0.95)
	await elias_walk(L.AUMBRY_U - 0.5, 1.0)
	await _until_still(tomas)
	tomas.face(-1.0, 0.6)
	elias_face(1.0)
	_mark("p4_stones")
	await _say("pro.tomas")
	# stays a cutscene through the knock and Tomas's reply (was _cut(false) here: the reply then
	# played with L.busy off, so nothing advanced it and the unattended prologue hung after P4)
	waiting = "knock"
	waiting_u = L.player.u
	var n := 0
	while n < 3:
		_prompt("{interact} knock the stone (%d/3)" % n)
		if Input.is_action_just_pressed("interact"):
			n += 1
			L.player.visual.play("Punch_Jab", 0.12, 0.6, true)
			Fx.sfx("env.latch", Vector3(L.AUMBRY_U, 1.6, -3.8), {"volume_db": -4.0})
			await _wait(0.35)
			L.player.visual.play("Idle", 0.3)
		await get_tree().process_frame
	waiting = ""
	L.hud.prompt("")
	await _wait(0.8)
	tomas.act("Idle_Talking", 0.4)
	await _say("pro.tomas_knock")
	tomas.act("Idle", 0.4)
	_flag("prologue_mason_knock")
	StoryState.meet("tomas")
	await _wait(0.6)
	tomas.walk_to(L.TOMAS_AT, 0.9, false, -3.3)
	await cam_release()
	_cut(false)
	_late_tomas_sit()


func _late_tomas_sit() -> void:
	await _until_still(tomas)
	tomas.face_camera()
	tomas.sit()


func _anselm_leaves() -> void:
	done["anselm_left"] = true
	_cut(true)
	cam_to(anselm.u - 1.0, 0.8, 0.6)
	await _wait(0.6)
	anselm.rise()
	await _wait(0.8)
	await _say("pro.anselm_leaves")
	_anselm_to_sacristy()
	await _wait(2.2)
	await cam_release()
	_cut(false)
	var lim := 25.0
	while anselm.visible and lim > 0.0:   # he goes through the sacristy door in the chancel wall
		lim -= get_process_delta_time()
		await get_tree().process_frame
	anselm.visible = false
	Game.show_toast("The church is quiet. Only the lamp and your mother's candle.", 3.2)


## v0.6b: Anselm goes up past the altar to the sacristy door in the chancel wall, opens it and goes
## through (he used to vanish in mid-floor at the end of the rail).
func _anselm_to_sacristy() -> void:
	var outs := ChurchEnds.sacristy_ul(0.7)
	var ins := ChurchEnds.sacristy_ul(-0.25)
	await anselm.walk_to(outs.x, 0.8, false, outs.y)
	_sacristy_leaf(true, 0.8)
	await _wait(0.6)
	await anselm.walk_to(ins.x, 0.6, false, ins.y)
	anselm.visible = false
	_sacristy_leaf(false, 1.0)


## Swings the sacristy door leaf (ChurchEnds._sacristy_door) open inward or shut.
func _sacristy_leaf(open: bool, t: float) -> void:
	var leaf := L.find_child("SacristyLeaf", true, false) as Node3D
	if leaf == null:
		return
	Fx.sfx("env.latch", leaf.global_position + Vector3.UP, {"volume_db": -12.0, "pitch": 0.8})
	var tw := create_tween()
	tw.tween_property(leaf, "rotation:y", 1.45 if open else 0.0, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ================================================================== P5 the bell

func _bell() -> void:
	stage = "bell"
	_cut(true)
	elias_kneel(true)
	Fx.sfx("sacred.prayer", L.player.center())
	await _say("pro.pray")
	Fx.sfx("sacred.prayer.end", L.player.center())
	Music.hold("zone", "")
	await _wait(2.5)                      # silence. Only the candles.
	cam_to(L.ROPE_U + 1.8, 1.2, 0.8)
	await _wait(3.0)
	_mark("p5_rope")
	# the rope moves, alone. Then one toll.
	var tw := create_tween()
	tw.tween_property(rope_pivot, "rotation:z", 0.05, 1.2).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Fx.sfx("env.bell.toll", Vector3(L.ROPE_U, 6.0, -3.5))
	L.cam_shake = 0.3
	_mark("p5_bell")
	var sw := create_tween().set_loops(4)
	sw.tween_property(rope_pivot, "rotation:z", -0.035, 1.1).set_trans(Tween.TRANS_SINE)
	sw.tween_property(rope_pivot, "rotation:z", 0.03, 1.1).set_trans(Tween.TRANS_SINE)
	for f in L.flames:
		f.gust(0.5)
	await _wait(3.0)
	cam_to(L.player.u - 2.0, 0.8, 0.0)
	elias_kneel(false)
	await _wait(1.2)
	mira.rise()
	mira_asleep = false
	tomas.rise()
	# Anselm comes back running from the sacristy, oil flask forgotten
	var ins := ChurchEnds.sacristy_ul(-0.2)
	var outs := ChurchEnds.sacristy_ul(0.7)
	anselm.u = ins.x
	anselm.lat = ins.y
	anselm.visible = true
	_sacristy_leaf(true, 0.3)
	await anselm.walk_to(outs.x, 2.0, true, outs.y)
	_sacristy_leaf(false, 0.9)
	await anselm.walk_to(L.player.u + 1.3, 2.4, true, -0.4)
	anselm.face(-1.0, 0.5)
	await _say("pro.bell")
	await _wait(1.5)
	await _shouts()


# ================================================================== P6 the doors

func _shouts() -> void:
	stage = "doors"
	cam_to(L.DOOR_U + 2.5, 1.0, 0.6)
	outside_glow.light_energy = 0.0
	var gl := create_tween()
	gl.tween_property(outside_glow, "light_energy", 2.2, 3.0)
	Fx.sfx("voice.alert", Vector3(L.DOOR_U, 1.5, -5.0))
	await _wait(1.2)
	Fx.sfx("env.horse", Vector3(L.DOOR_U - 2.0, 1.0, -6.0))
	_mark("p6_shouts")
	await _say("pro.shouts")
	await _wait(0.8)
	# Tomas gathers Mira and gives her hand to Elias
	cam_to(L.player.u - 1.0, 0.9, 1.0)
	tomas.walk_to(L.player.u - 1.8, 1.8, true)
	await mira.walk_to(L.player.u - 0.8, 1.6, true)
	mira.face(1.0, 0.4)
	await _until_still(tomas)
	tomas.face(1.0, 0.4)
	elias_face(-1.0)
	tomas.act("Interact", 0.4)
	_mark("p6_hand")
	await _say("pro.doors")
	tomas.act("Idle", 0.4)
	_flag("prologue_hold_her")
	# Anselm consumes the Hosts (reverent, kneeling, no close-up)
	cam_to(L.AUMBRY_U - 1.2, 0.9, 0.2)
	await anselm.walk_to(L.AUMBRY_U - 0.5, 1.4)
	anselm.face_wall()
	await anselm.turn_done()
	anselm.act("Interact", 0.4)
	await _wait(1.2)
	anselm.hold_prop("prop_pyx", StageActor.build_pyx)
	await anselm.kneel()
	_mark("p6_consume")
	await _wait(1.0)
	await _say("pro.consume")
	await _wait(2.5)                     # he receives; a long, quiet beat
	await anselm.rise()
	_flag("prologue_hosts_consumed")
	# the door
	cam_to(L.DOOR_U + 3.0, 1.0, 0.4)
	for k in 3:
		await _wait(1.1 if k else 0.6)
		Fx.sfx("env.door.big", Vector3(L.DOOR_U, 1.3, -3.9))
		L.cam_shake = 0.35 + 0.1 * k
		var jolt := create_tween().set_parallel(true)
		for lf in _door_leaves():   # the leaves bow in against the bar on each blow
			var sd := 1.0 if lf.name == "LeafS" else -1.0
			jolt.tween_property(lf, "rotation:y", sd * (0.03 + 0.015 * k), 0.07)
			jolt.chain().tween_property(lf, "rotation:y", 0.0, 0.25)
		Fx.burst(L, Vector3(L.DOOR_U - 0.2, 2.6, -3.7), Color(0.6, 0.55, 0.5), 12, 1.0, 1.2, 0.03, -4.0, false)
		for f in L.flames:
			f.gust(0.4 + 0.2 * k)
	await _wait(0.9)
	Fx.sfx("env.collapse", Vector3(L.DOOR_U, 1.3, -3.6))
	# v0.6c: the bar splits and is flung aside to lean against the west wall; both leaves crash open
	# on their hinges (they used to fall flat into the nave like a loose plank)
	var fall := create_tween().set_parallel(true)
	for lf in _door_leaves():
		var sd := 1.0 if lf.name == "LeafS" else -1.0
		fall.tween_property(lf, "rotation:y", sd * 1.75, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.chain().tween_property(lf, "rotation:y", sd * 1.6, 0.15)
		fall.chain().tween_property(lf, "rotation:y", sd * 1.68, 0.12)
	var bar := L.env.find_child("DoorBar", true, false) as Node3D
	if bar:
		# lands upright-ish against the wall beside the south jamb (door-local: +x along the wall, +z in)
		# (clear of the jamb orders, the dado and the lantern; its foot on the floor, top against the wall)
		var to := Transform3D(Basis(Vector3.FORWARD, -1.2), Vector3(2.45, 1.2, 0.4))
		fall.tween_property(bar, "transform", to, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Fx.burst(L, Vector3(L.DOOR_U - 0.2, 0.3, -3.0), Color(0.6, 0.52, 0.45), 26, 2.4, 1.0, 0.05, -5.0, false)
	L.cam_shake = 0.9
	for f in L.flames:
		f.gust(1.2)
	outside_glow.light_energy = 1.4
	ChurchEnds.portal_broken(L.env)   # the outer GLB leaves go: the piazza shows through
	_mark("p6_door_breaks")
	await _wait(0.8)
	await _enter_crowd()
	# two rush Elias: the buckler tutorial
	L.stage = "fight"
	Music.hold("fight", "ambush")
	Game.show_toast(Devices.hint("{guard} raise your buckler. Just before a blow lands: deflect. Red flash: roll away."), 5.0)
	_cut(false)
	await cam_release()
	L._spawn_thieves()
	_mark("p6_fight")


func _enter_crowd() -> void:
	# v0.6b: the UAL peasant/ranger outfits have NO head or hands (full9/full10 showed a headless
	# crowd): everyone here is the game's human base dressed by StyleCast, like the enemies
	var tints := [Color(0.25, 0.18, 0.1, 0.18), Color(0.1, 0.1, 0.08, 0.22), Color(0.3, 0.2, 0.15, 0.12), Color(0.18, 0.14, 0.1, 0.2)]
	for i in 4:
		var s := _spawn_human("villager", "shepherd%d" % i, StageActor.PORTAL_OUT.x, StageActor.PORTAL_OUT.y, tints[i])   # v0.6: outside the west portal
		s.visible = false
		s.hold_prop("prop_torch", StageActor.build_torch)
		shepherds.append(s)
	vieri = _spawn_human("villager", "vieri", StageActor.PORTAL_OUT.x, StageActor.PORTAL_OUT.y, Color(0.12, 0.06, 0.04, 0.28))
	vieri.visible = false
	vieri.model.scale = Vector3.ONE * 1.04
	var targets := [[L.DOOR_U + 1.4, -1.6], [L.DOOR_U + 2.4, -2.4], [L.DOOR_U + 0.6, -1.0], [L.DOOR_U + 3.2, -1.4]]
	for i in shepherds.size():
		var s: StageActor = shepherds[i]
		_walk_in(s, targets[i][0], targets[i][1], i * 0.5)
	_walk_in(vieri, L.DOOR_U + 1.8, -0.5, 1.2)
	await _wait(1.0)
	Fx.sfx("voice.alert.bandit", Vector3(L.DOOR_U, 1.5, -3.0))
	_mark("p6_shepherds")
	await _wait(2.6)
	# the Count's men stand in the doorway and do not speak (v0.6b: the camera swings to the portal
	# first, so they are seen arriving in it)
	cam_to(L.DOOR_U + 1.0, 0.4, 0.8)
	for i in 2:
		# riders[1] is the Captain (masked; he carries Mira off and is the 1295 gate boss, Ruffo in A12)
		var r := _spawn_human("captain", "captain" if i == 1 else "rider", StageActor.PORTAL_OUT.x, StageActor.PORTAL_OUT.y)
		r.visible = false
		riders.append(r)
		r.enter_west(StageActor.PORTAL_IN.x + 0.2 + i * 0.75, -1.7 - i * 0.5, 1.1)   # they fill the doorway
	riders[1].model.scale = Vector3.ONE * 1.06
	riders[0].hold_prop("prop_sword", func(h): h.add_child(Fx.make_sword()))
	await _wait(0.2)
	await _until_still(riders[0])
	await _until_still(riders[1])
	for r in riders:
		r.face_camera()
	await _wait(0.6)
	_mark("p6_riders")
	await _wait(1.8)   # hold on the doorway: the riders are SEEN before the fight releases the camera


func _walk_in(a: StageActor, u: float, lat: float, delay: float) -> void:
	await _wait(delay)
	await a.enter_west(u, lat, 1.2)
	a.face_u(L.player.u, 0.4)


# ================================================================== P7 Tomas, P8 Mira, Anselm

func after_fight() -> void:
	L.stage = "drama"
	stage = "p7"
	_cut(true)
	Music.hold("fight", "")
	await _wait(1.0)
	cam_to(L.DOOR_U + 3.0, 1.0, 0.8)
	tomas.walk_to(vieri.u + 1.2, 1.2)
	mira.walk_to(L.player.u + 0.7 if L.player.u > L.DOOR_U + 4.0 else L.DOOR_U + 6.0, 1.4)
	await elias_walk(maxf(vieri.u + 4.0, L.player.u), 1.2)
	await _until_still(tomas)
	tomas.face_u(vieri.u, 0.3)
	vieri.face_u(tomas.u, 0.3)
	_mark("p7_accuse")
	vieri.act("Idle_Talking", 0.4)
	await _say("pro.tomas_stand")
	vieri.act("Idle", 0.4)
	# Tomas takes up the hammer; the blow is never seen
	tomas.hold_prop("prop_mason_hammer", StageActor.build_hammer)
	tomas.act("Sword_Idle", 0.4)
	_mark("p7_hammer")
	await _wait(1.6)
	cam_to(L.player.u + 0.5, 0.9, 1.0)     # turn away to the children
	elias_face(-1.0)
	await _wait(0.9)
	Fx.sfx("voice.attack.brute", Vector3(vieri.u, 1.5, -1.0))
	await _wait(0.25)
	Fx.sfx("item.weapon.drop", Vector3(tomas.u, 0.2, -1.0))
	L.cam_shake = 0.4
	tomas.drop_prop("prop_mason_hammer")
	tomas.u = vieri.u + 0.7
	tomas.lie_now()
	await _wait(1.4)
	cam_to(L.player.u - 1.5, 0.9, 0.6)
	_mark("p7_tomas_down")
	await _wait(1.6)
	# the Captain comes for Mira. Hold her (guard) or go for Vieri (attack).
	var rider: StageActor = riders[1]
	rider.walk_to(mira.u - 0.7, 1.1, false, -0.5)
	await _wait(0.8)
	L.player.set_cutscene(false)
	L.busy = true
	L.hud.prompt(Devices.hint("Hold {guard}: hold her hand.    {attack}: go for Vieri."))
	waiting = "hold_or_attack"
	var let_go := false
	var held := 0.0
	var t := 0.0
	while t < 6.0:
		var d := get_process_delta_time()
		t += d
		if Input.is_action_just_pressed("attack"):
			let_go = true
			break
		if Input.is_action_pressed("guard"):
			held += d
			L.player.visual.play("Push", 0.25)
			mira.act("Push", 0.25)
			if held >= 3.0:
				break
		await get_tree().process_frame
	waiting = ""
	L.hud.prompt("")
	L.player.set_cutscene(true)
	StoryState.set_flag("let_go" if let_go else "held_on")
	SaveSystem.state["let_go"] = let_go
	await _until_still(rider)
	if let_go:
		_mark("p7_let_go")
		elias_face(-1.0)
		L.player.visual.play("Punch_Cross", 0.12, 1.0, true)
		await elias_walk(L.player.u - 1.0, 2.0)
		L.player.visual.play("Hit_Chest", 0.08, 1.0, true)
		Fx.sfx("voice.hurt", L.player.center())
		await _wait(0.6)
	else:
		_mark("p7_held")
		await _wait(0.6)
		rider.act("Push", 0.3)
		mira.act("Hit_Chest", 0.15, 0.8, true)
		await _wait(0.8)
		L.player.visual.play("Hit_Chest", 0.08, 1.0, true)
		Fx.sfx("voice.hurt", L.player.center())
		L.cam_shake = 0.3
		await _wait(0.6)
	elias_kneel(true)                        # thrown down, on his knees
	await _mira_taken(rider)


func _mira_taken(rider: StageActor) -> void:
	stage = "p8"
	cam_to(L.DOOR_U + 1.4, 1.0, 0.9, true)   # v0.6c: hard cut on the seizure, so the cord snap and the beads are on screen
	mira.act("Hit_Chest", 0.2, 0.6, true)
	rider.walk_to(StageActor.PORTAL_IN.x, 1.0, false, StageActor.PORTAL_IN.y)
	await _wait(0.3)
	_cord_snaps()
	await mira.walk_to(StageActor.PORTAL_IN.x + 0.75, 1.0, false, -1.7)   # at the north jamb of the portal
	await _until_still(rider)
	# at the door she turns back, finds the post, and knocks three times
	mira.face(1.0, 0.9)
	await mira.turn_done()
	await _wait(0.8)
	_mark("p8_knock")
	for k in 3:
		mira.act("Interact", 0.15, 1.4, true)
		await _wait(0.2)
		Fx.sfx("env.latch", Vector3(L.DOOR_U + 0.5, 1.0, -3.0), {"volume_db": -6.0})
		await _wait(0.42)
	await _say("pro.taken")
	await _wait(0.6)
	rider.exit_west(1.1)
	await _wait(0.5)
	await mira.exit_west(1.1)
	mira.visible = false
	rider.visible = false
	Fx.sfx("env.horse", Vector3(L.DOOR_U, 1.0, -7.0))
	await _wait(1.4)
	# Anselm, the empty pyx in his hands, stands in the doorway
	cam_to(L.DOOR_U + 1.2, 1.1, 0.8)
	await anselm.walk_to(L.DOOR_U + 0.3, 1.6, false, -1.9)
	anselm.face(-1.0, 0.0)                  # side-on in the doorway
	await _say("pro.anselm_door")
	var r0: StageActor = riders[0]
	r0.face_u(anselm.u, 0.0)
	await r0.turn_done()
	r0.act("Sword_Attack", 0.12, 1.0, true)
	await _wait(0.35)
	Fx.sfx("voice.attack", Vector3(L.DOOR_U, 1.5, -2.0))
	_mark("p8_anselm")
	await anselm.fall(1.0)
	anselm.drop_prop("prop_pyx")
	await _wait(1.8)
	r0.exit_west(1.0)
	await _wait(1.6)
	await _curse()


# ================================================================== P9 Ugolino

## Jared (12 Dec 2026, bible canon): Fra Ugolino wears a monastic TONSURE - a shaved round crown
## with a ring of short dark-brown hair threaded with grey - and keeps a full beard. Built on the
## head socket of his stage model in the same rest space as StyleCast's hats (+Z = face).
func _tonsure(a: StageActor) -> void:
	var head := a.model._socket("head", "Head")
	if head == null:
		return
	var rest := Node3D.new()
	rest.name = "Tonsure"
	head.add_child(rest)
	rest.basis = a.model.skel.get_bone_global_rest(head.bone_idx).basis.orthonormalized().inverse()
	# v0.6d (c7_d1 close-up: the crown read as a bowler hat floating over a smaller head): sized to
	# the model's skull and seated on it, so it reads as shaved skin ringed by hair
	rest.position = Vector3(0, 0.12, 0)
	rest.scale = Vector3.ONE * 0.64
	var over := StandardMaterial3D.new()   # the same grey wash the drama lays over his figure
	over.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	over.albedo_color = Color(0.38, 0.38, 0.36, 0.35)
	var mk := func(c: Color, rough: float) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		return m
	var skin: StandardMaterial3D = mk.call(Color(0.74, 0.56, 0.44), 0.7)
	skin.emission_enabled = true   # full14: the shaved crown went dark brown with the light behind him; keep it reading as skin
	skin.emission = Color(0.36, 0.27, 0.21)
	var hair: StandardMaterial3D = mk.call(Color(0.27, 0.21, 0.16), 1.0)   # dark brown, greying
	var grey: StandardMaterial3D = mk.call(Color(0.46, 0.43, 0.4), 1.0)
	# the shaved crown: a skin cap over the top of the skull
	var cap := MeshInstance3D.new()
	cap.name = "TonsureCrown"
	var cm := SphereMesh.new()
	cm.radius = 0.15
	cm.height = 0.15
	cm.is_hemisphere = true
	cap.mesh = cm
	cap.material_override = skin
	cap.position = Vector3(0, 0.045, -0.012)
	cap.scale = Vector3(1.0, 1.05, 1.12)
	rest.add_child(cap)
	# the ring (corona) of short hair hugging the skull below the shaved crown (thin: a thick torus
	# read as the brim of an iron hat), grey threads in it
	for k in 2:
		var ring := MeshInstance3D.new()
		ring.name = "TonsureRing%d" % k
		var tm := TorusMesh.new()
		tm.inner_radius = 0.136 if k == 0 else 0.14
		tm.outer_radius = 0.16 if k == 0 else 0.156
		tm.rings = 24
		ring.mesh = tm
		ring.material_override = hair if k == 0 else grey
		ring.position = Vector3(0, 0.0 + 0.02 * k, -0.012)
		ring.scale = Vector3(1.0, 1.6 if k == 0 else 0.6, 1.12)
		rest.add_child(ring)
	# the full beard: jaw, chin and moustache in one rounded mass
	var beard := MeshInstance3D.new()
	beard.name = "UgolinoBeard"
	var bm := SphereMesh.new()
	bm.radius = 0.1
	bm.height = 0.2
	beard.mesh = bm
	beard.material_override = hair
	beard.position = Vector3(0, -0.2, 0.075)
	beard.scale = Vector3(1.12, 1.0, 0.72)
	rest.add_child(beard)
	beard.material_overlay = over
	var over_l := over.duplicate() as StandardMaterial3D   # lighter wash on the crown: it must read as skin
	over_l.albedo_color.a = 0.12
	cap.material_overlay = over_l
func _curse() -> void:
	stage = "p9"
	ugolino = _spawn("res://assets/characters/anselm/anselm.glb", "ugolino", StageActor.PORTAL_OUT.x, StageActor.PORTAL_OUT.y, Color(0.38, 0.38, 0.36, 0.5))
	_tonsure(ugolino)
	ugolino.visible = false
	await ugolino.enter_west(0.4, -1.8, 0.7)
	await ugolino.walk_to(anselm.u + 0.9, 0.7, false, -1.4)
	ugolino.face_u(anselm.u, 0.5)
	cam_to(ugolino.u + 0.5, 1.1, 1.0)
	_mark("p9_ugolino")
	await ugolino.kneel()
	await _wait(1.0)
	await _say("pro.curse")
	await ugolino.rise()
	ugolino.face(1.0, 0.2)                  # toward the nave and the altar
	ugolino.act("Spell_Simple_Idle", 0.5)
	await _wait(1.0)
	cam_to(14.0, 1.6, -1.2)
	await _wait(1.6)
	_mark("p9_curse")
	Music.hold("zone", "dread")
	# the candles die, one after another, from the door to the altar. Not the lamp.
	var order: Array = L.flames.filter(func(f): return f != L.sanctuary_fire and f.lit)
	order.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	for f in order:
		f.extinguish(randf_range(0.6, 1.1))
		await _wait(0.16)
	for l in L.candle_lights:
		if is_instance_valid(l) and l != L.sanctuary_lamp:
			create_tween().tween_property(l, "light_energy", 0.0, 1.2)
	L.candle_lights = L.candle_lights.filter(func(l): return l == L.sanctuary_lamp)
	await _wait(1.4)
	_burst_windows()
	_mark("p9_windows")
	await _wait(2.4)
	cam_to(L.AUMBRY_U - 1.0, 1.2, 0.8)
	_mark("p9_lamp_burns")
	await _wait(2.4)
	cam_to(L.DOOR_U + 3.0, 1.0, 0.6)
	await _say("pro.flee")
	for i in shepherds.size():
		var s: StageActor = shepherds[i]
		_flee(s, i * 0.25)
	_flee(ugolino, 0.6)
	await _flee(vieri, 0.3)
	await _wait(1.2)
	await _legion()


func _flee(a: StageActor, delay: float) -> void:
	await _wait(delay)
	await a.exit_west(2.6, true)
	a.visible = false


func _burst_windows() -> void:
	moon = OmniLight3D.new()
	moon.light_color = Color(0.55, 0.65, 0.95)
	moon.light_energy = 0.0
	moon.omni_range = 26.0
	moon.position = Vector3(L.LEN * 0.5, 5.5, -2.0)
	L.add_child(moon)
	create_tween().tween_property(moon, "light_energy", 0.9, 1.0)
	for g in L.env.find_children("*", "MeshInstance3D", true, false):
		var p: Vector3 = g.global_position
		if p.z > -4.0 and p.z < -3.9 and p.y > 4.6 and p.y < 6.0 and g.mesh is QuadMesh:
			Fx.burst(L, p + Vector3(0, 0, 0.3), Color(0.7, 0.8, 1.0), 24, 4.0, 0.9, 0.04, -9.0)
			Fx.sfx("holy.flask.break", p)
			g.visible = false
	L.cam_shake = 0.6
	for f in L.flames:
		f.gust(1.6)


# ================================================================== P10 Legion

func _legion() -> void:
	stage = "p10"
	L.stage = "legion"
	elias_kneel(false)
	await _wait(0.6)
	legion = LegionBoss.create(L, 4.5, 25.0)
	legion.phase_changed.connect(_on_legion_phase)
	cam_to(14.0, 2.4, -2.0)
	Music.hold("boss", "boss_legion")
	_mark("p10_appear")
	await legion.appear(6.0)
	await _wait(0.6)
	_mark("p10_eyes")
	await _wait(1.6)
	await _say("pro.legion")
	await cam_release()
	_cut(false)
	legion.start()
	await legion.broken
	# phase 3: Anselm lifts himself in the doorway and prays Exsurgat
	_cut(true)
	cam_to(L.DOOR_U + 1.6, 0.9, 0.9)
	anselm.act("Crouch_Idle", 0.6, 0.4)
	_mark("p10_exsurgat")
	await _say("pro.exsurgat")
	Fx.sfx("sacred.prayer", anselm.global_position + Vector3.UP)
	await cam_release()
	_cut(false)
	L.hud.prompt("")
	Game.show_toast("Stand over him. Keep the lamp.", 3.0)
	legion.survive(40.0)
	await legion.expelled
	_cut(true)
	Music.hold("boss", "")
	L.hud.hide_boss()
	_mark("p10_expelled")
	await L.hud.card("EXPULSUS", "", 2.6)
	await _wait(2.0)                         # silence
	await _say("pro.exsurgat_end")
	_flag("prologue_legion_expelled")
	await _cost()


func _on_legion_phase(p: int) -> void:
	_mark("p10_phase%d" % p)


## LegionBoss phase 2 hook: the truss comes down (later Cecco's beam), the stoup cracks.
func legion_phase2() -> void:
	Fx.sfx("env.creak", Vector3(18.6, 6.0, -1.5))
	# v0.6b: the fall happens off-screen when Elias fights at the far end: give it a 3 s look
	var swing := absf(L.player.u - 18.6) > 5.0 and not cine
	if swing:
		cam_to(18.6, 0.9, 0.2)
	await _wait(1.2)
	# (yawed so its east end lands forward: in P12 it lies across Cecco's shins, the boy in front of it)
	truss = EnvAssets.place(L.env, "church_truss_fallen", Transform3D(Basis(Vector3.UP, -0.5), Vector3(18.6, 6.6, -1.18)), _build_truss)
	var tw := create_tween()
	tw.tween_property(truss, "position:y", 0.16, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(truss, "rotation:z", 0.08, 0.7)
	await tw.finished
	# v0.6b: the heavy oak kicks once on impact and settles (it no longer stops dead in one frame)
	var kick := create_tween()
	kick.tween_property(truss, "position:y", 0.27, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	kick.parallel().tween_property(truss, "rotation:z", 0.02, 0.12)
	kick.tween_property(truss, "position:y", 0.16, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	kick.parallel().tween_property(truss, "rotation:z", 0.08, 0.14)
	Fx.sfx("env.collapse", Vector3(18.6, 0.3, -1.3))
	Fx.burst(L, Vector3(18.6, 0.3, -1.1), Color(0.55, 0.5, 0.42), 40, 3.4, 1.2, 0.06, -6.0, false)
	L.cam_shake = 1.0
	await _wait(0.8)
	if swing and cine:
		cam_release()
	# the stoup by the door cracks across; the water runs out over the step
	Fx.sfx("holy.flask.break", Vector3(L.STOUP_U, 1.0, -3.4))
	Fx.burst(L, Vector3(L.STOUP_U, 1.0, -3.2), Color(0.75, 0.85, 1.0), 20, 1.6, 0.9, 0.03, -9.0)
	_flag("prologue_stoup_cracked")


func _build_truss(holder: Node3D) -> void:
	# v0.6d (coordinator: the fall rendered as an unlit black shape): an adzed oak tie-beam with real
	# grain, charred black along its burning east end where the ember cracks glow orange, two layered
	# flames licking along it with embers and smoke, and its own warm flicker light so the timber
	# reads lit in the dark nave (and lights Cecco in P12).
	var grain := FastNoiseLite.new()
	grain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	grain.frequency = 0.012
	grain.fractal_octaves = 4
	var gt := NoiseTexture2D.new()
	gt.width = 512
	gt.height = 64
	gt.seamless = true
	gt.noise = grain
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.2, 0.12, 0.06))
	ramp.set_color(1, Color(0.58, 0.4, 0.24))
	gt.color_ramp = ramp
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = gt
	wood.uv1_scale = Vector3(1.0, 6.0, 1.0)     # long grain along the beam
	wood.uv1_triplanar = true
	wood.uv1_triplanar_sharpness = 4.0
	wood.roughness = 0.88
	# the charred east half: black-brown char with ember cracks that glow through it
	var cracks := FastNoiseLite.new()
	cracks.noise_type = FastNoiseLite.TYPE_CELLULAR
	cracks.frequency = 0.05
	cracks.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var ct := NoiseTexture2D.new()
	ct.width = 256
	ct.height = 256
	ct.seamless = true
	ct.noise = cracks
	var er := Gradient.new()
	er.set_color(0, Color(1.0, 0.45, 0.1))
	er.set_color(1, Color(0.0, 0.0, 0.0))
	er.set_offset(1, 0.22)
	ct.color_ramp = er
	var charm := StandardMaterial3D.new()
	charm.albedo_texture = gt
	charm.albedo_color = Color(0.28, 0.24, 0.22)
	charm.uv1_triplanar = true
	charm.roughness = 0.95
	charm.emission_enabled = true
	charm.emission_texture = ct
	charm.emission_energy_multiplier = 1.6
	var beam := MeshInstance3D.new()
	beam.name = "TrussBeam"
	var bm := BoxMesh.new()
	bm.size = Vector3(2.3, 0.26, 0.24)
	beam.mesh = bm
	beam.material_override = wood
	beam.position.x = -0.75
	holder.add_child(beam)
	var burnt := MeshInstance3D.new()
	burnt.name = "TrussCharred"
	var cb := BoxMesh.new()
	cb.size = Vector3(1.5, 0.25, 0.23)
	burnt.mesh = cb
	burnt.material_override = charm
	burnt.position.x = 1.15
	holder.add_child(burnt)
	var post := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(0.2, 1.1, 0.2)
	post.mesh = pb
	post.material_override = wood
	post.position = Vector3(-0.6, 0.38, -0.05)
	post.rotation.z = 0.9
	holder.add_child(post)
	for k in 5:   # splintered, burning end
		var sp := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.06, 0.28 + 0.05 * k, 0.05)
		sp.mesh = pm
		sp.material_override = charm if k % 2 else wood
		sp.position = Vector3(1.95 + 0.04 * k, -0.08 + 0.05 * k, -0.08 + 0.04 * k)
		sp.rotation.z = -PI * 0.5 + 0.15 * (k - 2)
		holder.add_child(sp)
	# flames along the charred end (layered torch flames: core, tongues, embers, smoke) + their light
	var f1 := ChurchFlame.make(holder, Vector3(1.55, 0.14, 0.0), "torch", 1.6, 5.0)
	f1.name = "TrussFlame"
	var f2 := ChurchFlame.make(holder, Vector3(0.75, 0.14, 0.02), "torch", 0.9, 3.5)
	f2.scale = Vector3.ONE * 0.7
	# a low warm key from the fire's side so the grain reads on the near faces
	var key := OmniLight3D.new()
	key.name = "TrussFireKey"
	key.light_color = Color(1.0, 0.6, 0.3)
	key.light_energy = 1.2
	key.omni_range = 3.2
	key.shadow_enabled = false
	key.position = Vector3(0.6, 0.7, 0.8)
	holder.add_child(key)


# ================================================================== P11 the cost

func _cost() -> void:
	stage = "p11"
	L.stage = "drama"
	await _wait(1.0)
	cam_to(tomas.u + 0.5, 0.8, 1.0)
	await elias_walk(tomas.u + 0.8, 1.6)
	elias_face(-1.0)
	elias_kneel(true)
	await _wait(1.2)
	# Vieri comes back in, alone, and stands over the man he struck
	vieri = _spawn_human("villager", "vieri2", StageActor.PORTAL_OUT.x, StageActor.PORTAL_OUT.y, Color(0.12, 0.06, 0.04, 0.28))
	vieri.visible = false
	await vieri.enter_west(0.4, -1.6, 0.8)
	await vieri.walk_to(tomas.u - 0.9, 0.8, false, -0.8)
	vieri.face_u(tomas.u, 0.4)
	_mark("p11_vieri")
	# Anselm drags himself to Tomas
	anselm.act("Crouch_Idle", 0.6, 0.3)
	anselm.walk_to(tomas.u - 0.4, 0.35, false, -0.4)
	await _wait(0.6)
	anselm.act("Crouch_Idle", 0.6, 0.3)
	await _say("pro.after")
	_mark("p11_absolution")
	Fx.sfx("sacred.prayer", tomas.global_position + Vector3.UP * 0.5)
	# the sword
	var prog: Dictionary = SaveSystem.state.get("progression", {})
	var w: Array = prog.get("weapons", ["staff"])
	if "sword" not in w:
		w.append("sword")
	prog["weapons"] = w
	SaveSystem.state["progression"] = prog
	L.player.set_weapon("sword")
	_flag("prologue_sword_given")
	_mark("p11_sword")
	await _wait(1.0)
	await _say("pro.chisel")             # Tomas presses his chisel into Elias's hand (opens the crypt lane later)
	_flag("has_chisel")
	var inv: Array = SaveSystem.state.get("key_items", [])
	if "chisel" not in inv:
		inv.append("chisel")
	SaveSystem.state["key_items"] = inv
	_mark("p11_chisel")
	await _wait(1.6)
	await _say("pro.vieri_runs")
	_flee(vieri, 0.0)
	await _wait(2.0)
	anselm.lie_now()
	elias_walk(anselm.u + 0.7, 0.8)
	await _wait(1.2)
	await _say("pro.anselm_last")
	_mark("p11_anselm_last")
	await _wait(2.0)
	elias_kneel(false)
	_cut(false)
	cam_release()
	# "Put it out": Elias's own hand puts out the lamp
	L.busy = true
	waiting = "lamp"
	waiting_u = L.AUMBRY_U - 0.4
	L.player.set_cutscene(false)
	L.busy = false
	stage = "lamp"


func lamp_step() -> void:
	if not _near(L.AUMBRY_U - 0.4, 0.6):
		_prompt("Go to the lamp before the aumbry")
		return
	_prompt("{interact} put out the lamp")
	if Input.is_action_just_pressed("interact"):
		stage = "p11_lamp"
		waiting = ""
		_put_out_lamp()


func _put_out_lamp() -> void:
	_cut(true)
	elias_face(1.0)
	cam_to(L.AUMBRY_U - 0.5, 1.6, 1.4)
	L.player.visual.play("Interact", 0.35)
	await _wait(1.0)
	L.sanctuary_fire.extinguish(1.6)
	_mark("p11_lamp_out")
	await _wait(3.0)
	_flag("prologue_lamp_out")
	StoryState.meet("tomas")
	Music.hold("zone", "")
	await _wait(2.0)
	await cam_release()
	_cut(false)
	await _cecco()


# ================================================================== P12 Cecco

## v0.6b: lays the fallen truss ACROSS the boy's shins (from his posed calf/foot bones): one end on
## the floor west of him, the beam resting on his legs, so P12 reads "pinned", not "lying near".
func _pin_truss_on(a: StageActor) -> void:
	if truss == null or a == null:
		return
	var sk := a.find_children("*", "Skeleton3D", true, false)
	var s: Skeleton3D = null if sk.is_empty() else sk[0] as Skeleton3D
	var pts: Array[Vector3] = []
	if s:
		for b in ["calf_l", "foot_l", "calf_r", "foot_r"]:
			var i := s.find_bone(b)
			if i < 0:
				i = s.find_bone({"calf_l": "LeftLowerLeg", "foot_l": "LeftFoot", "calf_r": "RightLowerLeg", "foot_r": "RightFoot"}[b])
			if i >= 0:
				pts.append(s.global_transform * s.get_bone_global_pose(i).origin)
	# fallback: Death01 falls back off the root, so the feet stay near it
	var shin: Vector3 = a.global_position + Vector3(0.25, 0.1, 0.0)
	if pts.size() == 4:
		shin = (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
	print("CHURCH pin_truss bones=%d shin=%s root=%s" % [pts.size(), shin, a.global_position])
	# v0.6d (coordinator, full13: the beam STILL drew behind his legs): at yaw -0.5 the beam ran
	# almost parallel to the legs, so behind the shin contact it passed BEHIND his knees and thighs.
	# Now it crosses the shins at 60 deg: its west end on the floor on the far side of the boy, the
	# timber resting ON his shins (bottom face at the bone line + leg radius) and its burnt east end
	# coming up toward the camera, every metre of it in front of / above the legs.
	var yaw := -PI / 3.0
	var dir := Vector3(cos(yaw), 0.0, -sin(yaw))   # local +x of Basis(UP, yaw): east and toward the camera
	var at := 0.5                                  # the shin contact sits 0.5 m east of the beam centre
	var half_h := 0.13
	var rest := 0.16                               # beam centre height lying on the floor
	var top := maxf(shin.y + 0.07 + half_h, rest + 0.05)
	var tilt := atan2(top - rest, at + 1.9)        # west end (local x -1.9) on the floor
	var c := shin - dir * at
	c.y = rest + sin(tilt) * 1.9
	truss.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt), c)
	_pin_z = truss.rotation.z
	_pin_y = truss.position.y


func _cecco() -> void:
	stage = "p12"
	# v0.6b staging: the boy lies along the nave on the camera side of the fallen truss (head west,
	# face up, his whole length readable from the side camera), and the truss is swung so its east
	# end comes forward across his shins: pinned, not hidden behind the beam
	cecco = _spawn("res://assets/characters/elias/elias.glb", "cecco", 19.3, -0.8, Color(0.2, 0.12, 0.06, 0.25), 0.82)
	cecco.yaw = PI * 0.5
	cecco.rotation.y = PI * 0.5
	cecco.lie_now()
	# a votive candle knocked from its stand still burns on the floor by his head: it lights his face
	# and the beam across his shins (the nave lamps are out by now)
	var cp: Vector3 = L.rail.pos(18.35, -0.25)
	cp.y = 0.0
	L._candle(L, cp, 0.14)
	var fill := OmniLight3D.new()
	fill.name = "CeccoFill"
	fill.light_color = Color(1.0, 0.72, 0.48)
	fill.light_energy = 0.9
	fill.omni_range = 2.6
	fill.shadow_enabled = false
	fill.position = cp + Vector3(0.4, 0.7, 0.5)
	L.add_child(fill)
	# (the truss already lies yawed across the nave from legion_phase2: now set it ON his shins)
	await get_tree().process_frame
	await get_tree().process_frame
	_pin_truss_on(cecco)
	cecco.hold_prop("prop_processional_cross", StageActor.build_cross)
	Fx.sfx("voice.hurt", cecco.global_position)
	await _wait(0.8)
	_cut(true)
	cam_to(18.9, -0.25, 4.2)   # v0.6b: low and close: the boy and the beam on his legs above the dialogue box
	_mark("p12_cecco")
	await _say("pro.cecco")
	_cut(false)
	await cam_release()
	waiting = "cecco"
	waiting_u = 19.4
	var lift := 0.0
	while true:
		var d := get_process_delta_time()
		if L.player.u < 16.2:
			break
		if _near(19.4, 0.9):
			_prompt("Hold {interact}: lift the beam")
			if Input.is_action_pressed("interact"):
				lift += d
				L.player.set_cutscene(true)
				L.player.visual.play("Push", 0.3)
				truss.rotation.z = lerpf(_pin_z, _pin_z + 0.16, clampf(lift / 2.5, 0.0, 1.0))   # the end on his legs comes up
				truss.position.y = lerpf(_pin_y, _pin_y + 0.26, clampf(lift / 2.5, 0.0, 1.0))
				if lift >= 2.5:
					break
			elif lift > 0.0:
				L.player.set_cutscene(false)
				lift = maxf(lift - d * 2.0, 0.0)
				truss.rotation.z = lerpf(_pin_z, _pin_z + 0.16, clampf(lift / 2.5, 0.0, 1.0))   # the end on his legs comes up
				truss.position.y = lerpf(_pin_y, _pin_y + 0.26, clampf(lift / 2.5, 0.0, 1.0))
		else:
			L.hud.prompt("")
		await get_tree().process_frame
	waiting = ""
	L.hud.prompt("")
	_cut(true)
	if lift >= 2.5:
		_flag("cecco_spared")
		StoryState.add_virtue("mercy", 2.0)
		_mark("p12_spared")
		cecco.act("Crouch_Idle", 0.5, 0.6)
		cecco.drop_prop("prop_processional_cross")
		await _wait(1.0)
		await _say("pro.cecco_spared")
		var tw := create_tween()
		tw.tween_property(truss, "position:y", 0.16, 0.4)
		tw.parallel().tween_property(truss, "rotation:z", 0.08, 0.4)
		Fx.sfx("env.collapse", truss.global_position)
		L.player.visual.play("Idle", 0.4)
		await cecco.exit_west(2.6, true)
		cecco.visible = false
	else:
		_flag("cecco_left")
		_mark("p12_left")
		await _say("pro.cecco_left")
		await _wait(1.0)
	await _dawn()


# ================================================================== P13 dawn

func _dawn() -> void:
	stage = "p13"
	await L.hud.cutaway(2.0)
	await _wait(1.5)
	for a in [tomas, anselm, cecco]:
		if a:
			a.visible = false
	if truss:
		truss.position.y = 0.16   # (let fall flat once he is free)
		truss.rotation.z = 0.02
	warp_elias(L.MIRA_U - 0.8)
	L.player.y = 0.0
	L.player.facing = 1.0
	L.cam_u = L.player.u
	cam_to(L.MIRA_U - 0.2, 1.0, 1.4, true)
	if moon:
		moon.light_color = Color(1.0, 0.82, 0.62)
	Music.hold("zone", "dawn")
	await L.hud.title_card("Dawn", "", 2.4, true)
	await L.hud.cutaway_end(2.5)
	_mark("p13_dawn")
	await _say("pro.dawn")
	await _wait(1.0)
	_cut(false)
	waiting = "candle"
	waiting_u = L.MIRA_U - 0.6
	while true:
		if _near(L.MIRA_U - 0.6, 0.6):
			_prompt("{interact} light your mother's candle")
			if Input.is_action_just_pressed("interact"):
				break
		else:
			_prompt("Your mother's candle")
		await get_tree().process_frame
	waiting = ""
	L.hud.prompt("")
	_cut(true)
	L.player.visual.play("Interact", 0.35)
	await _wait(0.9)
	var mine: ChurchFlame = null
	for f in L.flames:
		if absf(f.global_position.x - (L.MIRA_U - 0.6)) < 0.5 and (mine == null or f.global_position.x < mine.global_position.x):
			mine = f
	if mine:
		mine.relight()
	Fx.sfx("holy.flame.ignite", L.player.center())
	elias_kneel(true)
	await _wait(2.0)
	_mark("p13_oath")
	await _say("pro.oath")
	_flag("prologue_oath")
	StoryState.set_flag("prologue_done")
	SaveSystem.state["checkpoint"] = {"level": L.LEVEL_ID, "s": 3.0}
	await _wait(1.6)
	elias_kneel(false)
	await cam_release()
	_cut(false)
	L.stage = "after"
	stage = "leave"


# ================================================================== Mira's beads

func _cord_snaps() -> void:
	# v0.6d (coordinator: the beads were too small to see): a brief close cut on Mira's hands as the
	# paternoster cord snaps - a glint of bone and a spray of loose beads rattling over the flags,
	# the four story beads (bigger, catching the candle light) among them - then back to the wide.
	var snap_at: Vector3 = mira.global_position + Vector3(0, 0.95, 0)
	cam_to(mira.u + 0.2, -0.25, 6.2, true)
	_mark("p8_cord")
	Fx.sfx("env.latch", mira.global_position + Vector3.UP, {"volume_db": -14.0, "pitch": 1.8})
	Fx.burst(L, snap_at, Color(1.0, 0.86, 0.6), 26, 2.2, 0.45, 0.03, -6.0, true)   # the glint as it parts
	_loose_beads(snap_at)
	for d in BEADS:
		if StoryState.flag("bead_" + d.id):
			continue
		var b := EnvAssets.place(L.env, "prop_bone_bead", Transform3D(Basis(), mira.global_position + Vector3(0, 0.9, 0)), _build_bead)
		var to: Vector3 = L.rail.pos(d.u, d.lat)
		to.y = L.ground_at(d.u, d.lat, 0.0) + 0.012
		# v0.6b: one ballistic arc per bead (was two straight tween legs: a visible kink at the top),
		# flight time from the distance, then two small damped bounces where it lands
		var from: Vector3 = b.position
		var dist := Vector2(to.x - from.x, to.z - from.z).length()
		var dur := clampf(0.35 + dist * 0.07, 0.35, 0.95)
		var apex := 0.35 + dist * 0.06
		var tw := create_tween()
		var fly := func(k: float) -> void:
			if is_instance_valid(b):
				b.position = from.lerp(to, k) + Vector3(0, 4.0 * apex * k * (1.0 - k), 0)
				b.rotation.x = k * 9.0
		tw.tween_method(fly, 0.0, 1.0, dur)
		tw.tween_property(b, "position:y", to.y + 0.06, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "position:y", to.y, 0.09).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "position:y", to.y + 0.02, 0.05).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "position:y", to.y, 0.05).set_ease(Tween.EASE_IN)
		beads.append({"def": d, "node": b})
		Fx.sfx("ui.tick", to, {"volume_db": -18.0})
	await _wait(1.3)
	if stage == "p8":
		cam_to(L.DOOR_U + 1.4, 1.0, 0.9, true)


## the rest of the cord: ~30 loose bone beads that spray from the snap, bounce and roll to rest
## around Mira's feet (decor only; they glint in the candle light and are swept up after the scene)
func _loose_beads(from: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1300
	var holder := Node3D.new()
	holder.name = "LooseBeads"
	L.add_child(holder)
	for k in 30:
		var b := Node3D.new()
		holder.add_child(b)
		_build_bead(b)
		b.position = from + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(0.35, 1.9)
		var to := from + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist * 0.7)
		to.y = 0.03
		var p0: Vector3 = b.position
		var dur := 0.3 + dist * 0.18
		var apex := rng.randf_range(0.15, 0.5)
		var tw := create_tween()
		var fly := func(t: float) -> void:
			if is_instance_valid(b):
				b.position = p0.lerp(to, t) + Vector3(0, 4.0 * apex * t * (1.0 - t), 0)
		tw.tween_method(fly, 0.0, 1.0, dur)
		var roll := to + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.05, 0.3)
		tw.tween_property(b, "position", roll + Vector3(0, 0.03, 0), 0.25).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(14.0).timeout.connect(holder.queue_free)


static func _build_bead(holder: Node3D) -> void:
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.86, 0.8, 0.66)
	bone.roughness = 0.55
	bone.emission_enabled = true          # a faint catch of candle light so a player can find it
	bone.emission = Color(0.62, 0.52, 0.36)
	bone.emission_energy_multiplier = 0.55
	var m := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.03
	sp.height = 0.056
	m.mesh = sp
	m.material_override = bone
	holder.add_child(m)
	var cord := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0025
	c.bottom_radius = 0.0025
	c.height = 0.09
	cord.mesh = c
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.3, 0.2, 0.12)
	cord.material_override = cm
	cord.rotation.z = 1.3
	cord.position = Vector3(0.04, -0.01, 0)
	holder.add_child(cord)


## called every frame by ChurchLevel while the player is free; returns true if it used the prompt
func beads_step() -> bool:
	if L.busy or beads.is_empty():
		return false
	for b in beads:
		if absf(L.player.u - float(b.def.u)) < 0.55:
			_prompt("{interact} pick up a bead from Mira's cord")
			if Input.is_action_just_pressed("interact"):
				_take_bead(b)
			return true
	return false


func _take_bead(b: Dictionary) -> void:
	beads.erase(b)
	_cut(true)
	L.hud.prompt("")
	L.player.visual.play("PickUp_Table" if L.player.visual.has_clip("PickUp_Table") else "Interact", 0.3)
	await _wait(0.7)
	if is_instance_valid(b.node):
		b.node.queue_free()
	StoryState.set_flag("bead_" + b.def.id)
	SaveSystem.state["beads"] = int(SaveSystem.state.get("beads", 0)) + 1
	_mark("bead_" + b.def.id)
	await _say(b.def.scene)
	L.player.visual.play("Idle", 0.4)
	_cut(false)
