extends Node
## helper #6: 1295 Porta Fiorentina boss (docs/design/demo-progression.md "Boss placement").
## The masked captain of the Count's silent riders - the rider carrying Mira - fights Elias at
## the gate. Elias can win the fight, but not in time: at the last beat a grey-horse rider takes
## Mira and the torches vanish into the fields. Corrado is one of the riders: he raises his
## sword at the boy, hesitates, and does not strike (that makes the 1300 mill meeting personal).
##
## Relocatable: everything level-specific comes in through start(level, boss, arena, gate_u).
## The level needs: player, rail, busy, enemies, hud, dialogue, cam_shake, show_toast via Game.
##
## Beats (staged, each with a held pause; the camera is locked to the arena by the level):
##   intro   - captain and Corrado at the gate; Corrado's raised-and-lowered sword; he rides off
##   fight 1 - cut / thrust / ride-down (unblockable red flash, knockdown)
##   at 2/3 and 1/3 hp: the captain is thrown down (Death01 fall, held), gets up (the fall
##            reversed), a beat of stillness, then he comes again
##   final   - at the hp floor he goes down a third time; a grey horse wheels at the gate, Mira
##            cries out, the captain rises and goes out through the gate after her. Encounter clear.

signal finished

const BEATS := [0.66, 0.33]          # hp fractions that throw him down (staged knockdowns)
const FALL_T := 0.7
const DOWN_T := 1.2
const RISE_T := 0.9
const DOWN_FRAC := 0.97   # Death01 floor frame (0.82 was still a crouch at gameplay size)

var level: Node
var boss: Enemy
var corrado: Enemy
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
	_intro()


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


## The fall is Death01 played to its floor frame; the get-up is the same clip reversed. Holds are
## real skeletal poses (no tweened capsules), so the knee/hip joints stay within the clip's range.
func _fall(e: Enemy, t: float) -> void:
	var n := maxi(1, int(t * 60.0))
	for i in n + 1:
		e.visual.hold("Death01", DOWN_FRAC * float(i) / n, 0.08)
		e.vu = move_toward(e.vu, 0.0, 9.0 / 60.0)   # "scripted" has no AI friction: slide to a stop
		await get_tree().process_frame
	e.vu = 0.0


func _rise(e: Enemy, t: float) -> void:
	var n := maxi(1, int(t * 60.0))
	for i in n + 1:
		e.visual.hold("Death01", DOWN_FRAC * (1.0 - float(i) / n), 0.05)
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
	# Corrado: one of the riders, a step behind the captain toward the gate and a little upstage
	# (lat) so the arena frame holds all three
	corrado = Enemy.new()
	level.add_child(corrado)
	corrado.setup_enemy(level, "corrado", boss.u + 1.5 * signf(boss.u - p.u), -0.9)
	corrado.state = "scripted"
	_face_player(corrado)
	corrado.visual.play("Sword_Idle", 0.2)
	await _wait(0.8)
	await level.dialogue.play_scene("act1.captain_gate")
	# the hesitation: Corrado lifts the blade at the boy... holds... and lowers it
	var lift := 0.0
	while lift < 0.5:
		lift += get_process_delta_time()
		corrado.visual.hold("Sword_Attack", 0.28 * lift / 0.5, 0.1)
		await get_tree().process_frame
	await _wait(1.1)
	corrado.visual.play("Idle", 0.5)
	Game.show_toast("One rider lowers his sword. He will not strike a boy.", 2.6)
	await _wait(1.2)
	# he turns his back and goes out through the gate
	corrado._face(gate_u + 30.0 - corrado.u)
	corrado.visual.play("Walk", 0.3)
	corrado.leaving = true
	corrado.state = "gone"
	get_tree().create_timer(6.0, false).timeout.connect(corrado.queue_free)
	await _wait(0.6)
	Fx.sfx("voice.alert", boss.center())
	await _wait(0.5)
	p.set_cutscene(false)
	level.busy = false
	boss.state = "approach"
	boss.cooldown = 0.9
	staging = false
	print("CAPTAIN intro done")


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
	print("CAPTAIN knockdown ", knockdowns, " final=", final, " hp=", snappedf(boss.hp, 0.1))
	await _fall(boss, FALL_T)
	if not final:
		await _wait(DOWN_T)
		await _rise(boss, RISE_T)
		_face_player(boss)
		await _wait(0.6)   # a beat of stillness: he looks at the boy, says nothing
		if knockdowns == 1:
			Game.show_toast("He rises. He does not speak.", 2.0)
		boss.state = "approach"
		boss.cooldown = 0.7
		staging = false
		return
	# final: Elias has won the fight, but not in time
	done = true
	level.busy = true
	level.player.set_cutscene(true)
	await _wait(1.0)
	Fx.sfx("env.horse", level.rail.pos(gate_u + 3.0, 0.0))
	Game.show_toast("Hooves at the gate. A grey horse wheels in the firelight.", 2.6)
	await _wait(1.6)
	Fx.sfx("voice.alert", level.rail.pos(gate_u + 3.0, 0.0))
	Game.show_toast("\"Elias!\" Mira's cry, then only hooves.", 2.6)
	await _wait(1.8)
	await _rise(boss, RISE_T * 1.2)
	await _wait(0.5)
	# he does not finish the boy: he turns and goes out through the gate after her
	boss._face(gate_u + 30.0 - boss.u)
	boss.visual.play("Jog_Fwd", 0.3)
	# restore control BEFORE "gone": the level clears the encounter (and frees this node) on it
	level.player.set_cutscene(false)
	level.busy = false
	staging = false
	print("CAPTAIN done knockdowns=", knockdowns)
	get_tree().create_timer(4.0, false).timeout.connect(boss.hide)
	boss.leaving = true
	boss.state = "gone"
	finished.emit()
