extends Node
## helper #6/#7: 1295 Porta Fiorentina boss (docs/design/demo-progression.md "Boss placement").
## The masked captain of the Count's silent riders - mounted, closed great helm - fights Elias at
## the gate. Elias can win the fight, but not in time: at the last beat a grey-horse rider gallops
## through with Mira over his saddle, and the captain remounts and rides out after her. Corrado is
## one of the riders: he raises his sword at the boy, hesitates, and does not strike (that makes
## the 1300 mill meeting personal).
##
## Relocatable: everything level-specific comes in through start(level, boss, arena, gate_u).
## The level needs: player, rail, busy, enemies, hud, dialogue, cam_shake, show_toast via Game.
##
## Beats (staged, each with a held pause; the camera is locked to the arena by the level):
##   intro   - captain and Corrado in the saddle at the gate; Corrado's raised-and-lowered sword;
##             he turns his horse and rides out through the gate
##   fight 1 - MOUNTED: horseback cuts and the ride-down, a real gallop pass through Elias's line
##             (unblockable red flash, knockdown: Elias is thrown flat on his back and gets up)
##   at 2/3 hp - the captain is thrown from the saddle (Knockdown_Back, held on his back), his
##             horse bolts to the gate; he gets up (GetUp_Back), looks at the boy, fights on foot
##   at 1/3 hp - thrown down again, gets up
##   final   - at the hp floor he goes down a third time; the grey horse gallops through with Mira
##             carried over the saddle, wheels at the gate, goes; the captain rises, his horse comes
##             to him, he mounts and rides out after her. Encounter clear.

signal finished

const BEATS := [0.66, 0.33]          # hp fractions that throw him down (staged knockdowns)
const FALL_T := 0.83                 # Knockdown_Back length
const DOWN_T := 1.2
const RISE_T := 1.5                  # GetUp_Back length
const DOWN_FRAC := 0.97              # Death01 floor frame (fallback only)
const MIRA_GLB := "res://assets/characters/cast_r4/mira/mira.glb"
const RIDER_GLB := "res://assets/characters/elias/elias_modular.glb"

var level: Node
var boss: Enemy
var corrado: Enemy
var horse: Mount
var corrado_horse: Mount
var grey: Mount
var arena := Vector2.ZERO
var gate_u := 0.0
var beat_i := 0
var staging := false
var done := false
var knockdowns := 0


func start(lv: Node, b: Enemy, arena_lock: Vector2, gate: float) -> void:
	level = lv
	boss = b
	arena = arena_lock
	gate_u = gate
	boss.state = "scripted"
	boss.vu = 0.0
	horse = _mount_up(boss)
	_intro()


func _mount_up(e: Enemy) -> Mount:
	var m := Mount.spawn(level, e.u, e.lat, e.facing)
	m.follow = e
	m.mount(e.visual)
	e.set_meta("mounted", true)
	return m


func _exit_tree() -> void:
	if level != null and is_instance_valid(level):
		level.cam_focus_u = NAN
	for m in [horse, corrado_horse, grey]:
		if m != null and is_instance_valid(m) and not m.is_queued_for_deletion() and m.follow != null:
			m.queue_free()


func _process(_delta: float) -> void:
	if done or staging or not is_instance_valid(boss) or level.busy:
		return
	if boss.state in ["windup", "attack", "scripted", "gone"]:
		return
	var frac: float = boss.hp / boss.max_hp
	if beat_i < BEATS.size() and frac <= BEATS[beat_i]:
		beat_i += 1
		_knockdown_beat(false)
	elif boss.hp <= 1.001:
		_knockdown_beat(true)


func _face_player(e: Enemy) -> void:
	e._face(level.player.u - e.u)


## The fall is Knockdown_Back (thrown flat on the back); from the saddle the body also drops from
## the seat to the ground over the fall. Holds are real skeletal poses (no tweened capsules).
func _fall(e: Enemy, t: float) -> void:
	var n := maxi(1, int(t * 60.0))
	var p0: Vector3 = e.visual.position
	var kd: bool = e.visual.has_clip("Knockdown_Back")
	for i in n + 1:
		var f := float(i) / n
		if kd:
			e.visual.hold("Knockdown_Back", f, 0.06)
		else:
			e.visual.hold("Death01", DOWN_FRAC * f, 0.08)
		e.visual.position = p0.lerp(Vector3.ZERO, ease(f, 0.6))
		e.vu = move_toward(e.vu, 0.0, 9.0 / 60.0)   # "scripted" has no AI friction: slide to a stop
		await get_tree().process_frame
	e.visual.position = Vector3.ZERO
	e.vu = 0.0


## The get-up is GetUp_Back (from flat on the back, through a sit, to his feet).
func _rise(e: Enemy, t: float) -> void:
	var n := maxi(1, int(t * 60.0))
	var gu: bool = e.visual.has_clip("GetUp_Back")
	for i in n + 1:
		var f := float(i) / n
		if gu:
			e.visual.hold("GetUp_Back", f, 0.06)
		else:
			e.visual.hold("Death01", DOWN_FRAC * (1.0 - f), 0.05)
		await get_tree().process_frame
	e.visual.play("Sword_Idle", 0.25)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _intro() -> void:
	staging = true
	level.busy = true
	var p = level.player
	p.set_cutscene(true)
	Fx.sfx("env.horse", level.rail.pos(gate_u + 4.0, 0.0))
	_face_player(boss)
	boss.visual.play("Sword_Idle", 0.2)
	# Corrado: one of the riders, a length behind the captain toward the gate and a little upstage
	# (lat) so the arena frame holds all three
	corrado = Enemy.new()
	level.add_child(corrado)
	corrado.setup_enemy(level, "corrado", boss.u + 2.4 * signf(boss.u - p.u), -1.1)
	corrado.state = "scripted"
	_face_player(corrado)
	corrado_horse = _mount_up(corrado)
	corrado.visual.play("Sword_Idle", 0.2)
	await _wait(0.8)
	await level.dialogue.play_scene("act1.captain_gate")
	# the hesitation: Corrado lifts the blade at the boy... holds... and lowers it
	var lift := 0.0
	while lift < 0.5:
		lift += get_process_delta_time()
		corrado.visual.hold("Sword_Attack", 0.3 * lift / 0.5, 0.1)
		await get_tree().process_frame
	await _wait(1.1)
	corrado.visual.play("Idle", 0.5)
	Game.show_toast("One rider lowers his sword. He will not strike a boy.", 2.6)
	await _wait(1.2)
	# he turns his horse and rides out through the gate (the horse carries his body from here)
	corrado_horse.follow = null
	corrado_horse.ride_to(gate_u + 30.0, 2.2)
	corrado.set_physics_process(false)
	corrado.visual.reparent(corrado_horse)
	corrado.state = "gone"
	corrado.leaving = true
	var ch := corrado_horse
	var cr := corrado
	corrado_horse = null
	get_tree().create_timer(9.0, false).timeout.connect(func():
		if is_instance_valid(ch):
			ch.queue_free()
		if is_instance_valid(cr):
			cr.queue_free())
	await _wait(0.6)
	Fx.sfx("voice.alert", boss.center())
	await _wait(0.5)
	p.set_cutscene(false)
	level.busy = false
	boss.state = "approach"
	boss.cooldown = 0.9
	staging = false
	print("CAPTAIN intro done (mounted)")


func _knockdown_beat(final: bool) -> void:
	staging = true
	knockdowns += 1
	boss.state = "scripted"
	boss._release()
	boss.visual.set_tint(Color.WHITE, 0.0)   # an interrupted red-flash wind-up must not stay red
	boss.vu = -boss.facing * 3.0
	Game.hitstop(0.12)
	level.cam_shake = maxf(level.cam_shake, 0.6)
	Fx.sfx("voice.hurt", boss.center())
	Fx.sfx("parry", boss.center())
	print("CAPTAIN knockdown ", knockdowns, " final=", final, " hp=", snappedf(boss.hp, 0.1), " mounted=", boss.has_meta("mounted"))
	if boss.has_meta("mounted") and is_instance_valid(horse):
		# thrown from the saddle: the horse shies and bolts riderless to the gate, and stands there
		boss.remove_meta("mounted")
		horse.dismount()
		horse.follow = null
		Fx.sfx("env.horse", horse.global_position)
		horse.ride_to(gate_u - 7.5, 7.5)
		boss.visual.rotation.x = 0.0
	await _fall(boss, FALL_T)
	if not final:
		await _wait(DOWN_T)
		await _rise(boss, RISE_T)
		_face_player(boss)
		await _wait(0.6)   # a beat of stillness: he looks at the boy, says nothing
		if knockdowns == 1:
			Game.show_toast("Unhorsed, he rises. He does not speak.", 2.2)
		boss.state = "approach"
		boss.cooldown = 0.7
		staging = false
		return
	# final: Elias has won the fight, but not in time
	done = true
	level.busy = true
	level.player.set_cutscene(true)
	await _wait(0.6)
	await _grey_rider()
	await _rise(boss, RISE_T)
	await _wait(0.4)
	# he does not finish the boy: his horse comes to him, he mounts and rides out after her
	if is_instance_valid(horse):
		horse.ride_to(boss.u + 0.4 * signf(gate_u - boss.u), 2.0)
		var guard := 0.0
		while not horse.arrived() and guard < 6.0:
			guard += get_process_delta_time()
			await get_tree().process_frame
		boss._face(gate_u + 30.0 - boss.u)
		for i in 24:   # a vault into the saddle: crouch and spring
			boss.visual.hold("Jump", float(i) / 24.0 * 0.6, 0.06)
			await get_tree().process_frame
		horse.u = boss.u
		horse.mount(boss.visual)
		boss.set_meta("mounted", true)
		Fx.sfx("env.horse", horse.global_position)
		await _wait(0.6)
		boss.set_physics_process(false)
		boss.visual.reparent(horse)
		horse.ride_to(gate_u + 30.0, 9.0)
	else:
		boss._face(gate_u + 30.0 - boss.u)
		boss.visual.play("Jog_Fwd", 0.3)
	# restore control BEFORE "gone": the level clears the encounter (and frees this node) on it
	level.player.set_cutscene(false)
	level.busy = false
	staging = false
	print("CAPTAIN done knockdowns=", knockdowns)
	var h := horse
	horse = null   # the riding horse outlives this node; it frees itself once through the gate
	if is_instance_valid(h):
		get_tree().create_timer(5.0, false).timeout.connect(h.queue_free)
	get_tree().create_timer(4.0, false).timeout.connect(boss.hide)
	boss.leaving = true
	boss.state = "gone"
	finished.emit()


## The grey horse: a masked rider gallops in from behind Elias with Mira carried over the saddle
## (she struggles: Carried_Over loop, draped toward the camera so she reads) and pulls up past him,
## in frame, between the boy and the gate. Mira cries out; Elias runs at the horse and is ridden
## down; the grey wheels and is gone through the gate. The camera owns this beat (level.cam_focus_u):
## it frames Elias and the grey together, then follows the grey to the gate.
func _grey_rider() -> void:
	var pl: Node = level.player
	var to_gate := signf(gate_u - pl.u) if gate_u != pl.u else 1.0
	var from_u: float = clampf(pl.u - to_gate * 11.0, arena.x - 4.0, arena.y + 4.0)
	grey = Mount.spawn(level, from_u, -0.55, to_gate, true)
	var rider := CharacterModel.new()
	grey.add_child(rider)
	rider.setup(RIDER_GLB)
	preload("res://scripts/actors/style_cast.gd").dress(rider, "captain")
	preload("res://scripts/actors/style_figure.gd").outline(rider, 0.012, Color("#2a2630"))
	rider.scale = Vector3.ONE * 1.05
	grey.mount(rider)
	var mira := CharacterModel.new()
	grey.add_child(mira)
	mira.setup(MIRA_GLB)
	var look := EliasLook.new()
	for mi in mira.meshes:
		look._convert_materials(mi)
	look.free()
	preload("res://scripts/actors/style_figure.gd").outline(mira, 0.012, Color("#130f18"))
	grey.carry(mira)
	print("CAPTAIN grey rider: Mira carried clip=", mira.has_clip("Carried_Over"), " from_u=", snappedf(from_u, 0.1), " elias_u=", snappedf(pl.u, 0.1))
	_frame_grey(true)
	Fx.sfx("env.horse", level.rail.pos(clampf(from_u + 4.0, 0.0, level.rail.length), 0.0))
	Game.show_toast("Hooves behind him. A grey horse, and Mira across its saddle.", 2.6)
	# pulls up 4.5 m past Elias toward the gate: both in the same frame
	var stop_u: float = pl.u + to_gate * 4.5
	grey.ride_to(stop_u, 8.5)
	var guard := 0.0
	while not grey.arrived() and guard < 8.0:
		guard += get_process_delta_time()
		_frame_grey(true)
		await get_tree().process_frame
	# the horse wheels in the firelight: half a turn back toward the boy
	grey.facing = -to_gate
	Fx.sfx("voice.alert", grey.global_position + Vector3.UP * 1.6)
	Game.show_toast("\"Elias!\" Mira's cry.", 2.4)
	await _hold_frame(0.9)
	# Elias runs at the horse...
	pl.facing = to_gate
	pl.visual.play("Jog_Fwd", 0.15)
	var t := 0.0
	while t < 0.55 and absf(grey.u - pl.u) > 1.6:
		pl.vu = to_gate * 5.5
		t += get_process_delta_time()
		_frame_grey(true)
		await get_tree().process_frame
	# ...and is ridden down: the rider's charge, the grey's shoulder, Elias thrown flat
	rider.play("Ride_Charge", 0.08)
	Fx.sfx("parry", pl.center() if pl.has_method("center") else pl.global_position)
	pl.state = "idle"
	pl.knock_down(grey.u)
	pl.control = false
	level.cam_shake = maxf(level.cam_shake, 0.5)
	print("CAPTAIN grey rides Elias down u=", snappedf(pl.u, 0.1))
	await _hold_frame(0.6)
	rider.play("Ride_Idle", 0.3)
	grey.facing = to_gate
	await _hold_frame(0.5)
	grey.ride_to(gate_u + 34.0 * to_gate, 9.0)
	Fx.sfx("env.horse", grey.global_position)
	# follow her to the gate, then let the frame come back to the boy on the ground
	t = 0.0
	while t < 2.2:
		t += get_process_delta_time()
		_frame_grey(false)
		await get_tree().process_frame
	Game.show_toast("Then only hooves.", 2.0)
	level.cam_focus_u = NAN
	# wait out the get-up, then hold him for the captain's exit
	t = 0.0
	while pl.state == "down" and t < 4.0:
		t += get_process_delta_time()
		await get_tree().process_frame
	pl.set_cutscene(true)
	var g := grey
	grey = null
	get_tree().create_timer(5.0, false).timeout.connect(func():
		if is_instance_valid(g):
			g.queue_free())


## Frame the grey and Elias together (both=true) or follow the grey alone toward the gate.
func _frame_grey(both: bool) -> void:
	if grey == null or not is_instance_valid(grey):
		return
	var pu: float = level.player.u
	if both:
		var sep := absf(grey.u - pu)
		level.cam_focus_u = (grey.u + pu) * 0.5
		level.cam_focus_k = clampf(0.72 + sep * 0.035, 0.8, 1.15)
	else:
		level.cam_focus_u = lerpf(pu, grey.u, 0.7)
		level.cam_focus_k = 1.1


func _hold_frame(s: float) -> void:
	var t := 0.0
	while t < s:
		t += get_process_delta_time()
		_frame_grey(true)
		await get_tree().process_frame
