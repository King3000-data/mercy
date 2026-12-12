class_name Player
extends Actor
## Elias: run, jump (variable height), roll / backdash with i-frames, light combo (staff 2-hit, sword
## 3-hit), heavy thrust (executes a yielding man), guard + parry window, holy-water arc, pray (hold:
## shrines, sparing). Light stamina on roll / guard / heavy (design 03, confirmed by the user).
## Timings follow the prototype MOVES table (game/v3/game.js): dur / w (active start) / e (active end).

signal hp_changed(hp: float, max_hp: float)
signal died
signal weapon_changed(w: String)

const RUN := 6.2
const ACCEL := 60.0
const AIR_ACCEL := 32.0
const JUMP_V := 4.8
const ROLL_SPEED := 9.5
const ROLL_TIME := 0.46
const ROLL_IFRAMES := 0.34
const BACKDASH_SPEED := 8.0
const BACKDASH_TIME := 0.3
const PARRY_WINDOW := 0.15 # v0.5 buckler deflect: guard raised <=150 ms before the hit
const STAMINA_MAX := 100.0

## name: [clip, clip_from(0..1), dur, w, e, dmg, reach, lunge, knockback, hitstop]
const MOVES := {
	"staff1": ["Punch_Jab", 0.05, 0.36, 0.28, 0.55, 0.7, 2.0, 1.6, 3.0, 0.045],
	"staff2": ["Punch_Cross", 0.05, 0.42, 0.3, 0.58, 0.9, 2.1, 2.0, 4.5, 0.055],
	"cut": ["Sword_Attack", 0.18, 0.38, 0.28, 0.56, 1.0, 2.0, 2.2, 3.4, 0.055],
	"back": ["Punch_Cross", 0.1, 0.34, 0.24, 0.54, 1.0, 1.9, 1.4, 2.6, 0.055],
	"finisher": ["Sword_Attack", 0.1, 0.52, 0.38, 0.64, 2.0, 2.2, 3.2, 6.5, 0.08],
	"heavy": ["Sword_Attack", 0.0, 0.56, 0.42, 0.62, 2.2, 2.5, 6.0, 5.5, 0.085],
	"staff_heavy": ["Push", 0.1, 0.5, 0.36, 0.6, 1.2, 2.2, 3.0, 6.0, 0.07],
	"air": ["Sword_Attack", 0.25, 0.36, 0.2, 0.6, 1.0, 2.0, 0.0, 2.5, 0.05],
}

var state := "idle" ## idle run jump roll backdash attack guard hurt pray throw dead cutscene
var st_t := 0.0
var move := ""
var move_data: Array = []
var combo := 0
var queued := false
var hit_set := {}
var iframes := 0.0
var stamina := STAMINA_MAX
var stamina_delay := 0.0
var guard_t := 0.0
var cords := 3
var flasks := 3
var max_flasks := 3
var has_sword := false
var pray_hold := 0.0
var kneeling := false   # v0.5: scripted kneel (prayer / confession cutscenes) keeps the pose
var control := true
var weapon_node: Node3D
var appearance: Appearance
var _jump_held := false
var _step_t := 0.0
var lane_cooldown := 0.0


func setup_player(lvl: Node, glb: String) -> void:
	level = lvl
	visual = CharacterModel.new()
	add_child(visual)
	visual.setup(glb)
	appearance = Appearance.new()
	add_child(appearance)
	appearance.setup(visual)
	var prog: Dictionary = SaveSystem.state.get("progression", {})
	max_hp = float(prog.get("stats", {}).get("max_hp", 6))
	hp = max_hp
	max_flasks = int(prog.get("stats", {}).get("max_flasks", 3))
	flasks = max_flasks
	cords = int(prog.get("cords", 3))
	set_weapon("sword" if "sword" in prog.get("weapons", []) else "staff")
	_attach_buckler()


## v0.5 (Jared: "Elias needs a shield to deflect attacks with"): a c.1300 buckler held by its
## central grip in the left fist (MS I.33). Face points out of the knuckles.
var buckler: Node3D
var buckler_xf := Transform3D(Basis.from_euler(Vector3(deg_to_rad(0), 0, deg_to_rad(-90))), Vector3(0.0, 0.07, 0.03))
var last_defense := ""   # "parry" | "block" | "guard_break" | "hit" | "unblockable" (tests/HUD)


func _attach_buckler() -> void:
	if appearance == null or not appearance.sockets.has("hand_L"):
		return
	buckler = Fx.make_buckler()
	appearance.sockets["hand_L"].add_child(buckler)
	buckler.transform = buckler_xf


func _buckler_flash(c: Color, amt: float) -> void:
	if buckler == null:
		return
	var mi := buckler.get_node_or_null("BucklerMesh") as MeshInstance3D
	if mi == null:
		return
	var m := mi.material_override as ShaderMaterial
	m.set_shader_parameter("flash_col", c)
	var tw := create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("flash", v), amt, 0.0, 0.25)


func set_weapon(w: String) -> void:
	has_sword = w == "sword"
	weapon_node = appearance.equip("weapon", w)
	weapon_changed.emit(w)


func _physics_process(delta: float) -> void:
	if level == null:
		return
	st_t += delta
	if visual and visual.layer:
		visual.layer.guard_target = 1.0 if state == "guard" else 0.0
		visual.layer.guard_fwd = world_dir()
		visual.layer.pray_target = 1.0 if (state == "pray" or kneeling) else 0.0
		visual.layer.guard_face_local = buckler_xf.basis * Vector3.UP
	iframes = maxf(0.0, iframes - delta)
	lane_cooldown = maxf(0.0, lane_cooldown - delta)
	stamina_delay -= delta
	if stamina_delay <= 0.0 and state != "guard":
		stamina = minf(STAMINA_MAX, stamina + 38.0 * delta)
	var ix := 0.0
	if control and not Game.paused:
		ix = Input.get_axis("move_left", "move_right")
		if absf(ix) < 0.2:
			ix = 0.0
	match state:
		"idle", "run", "jump":
			_free_move(ix, delta)
		"roll":
			vu = facing * ROLL_SPEED * (1.0 - 0.45 * st_t / ROLL_TIME)
			if st_t >= ROLL_TIME:
				_to_free()
		"backdash":
			vu = -facing * BACKDASH_SPEED * (1.0 - st_t / BACKDASH_TIME)
			if st_t >= BACKDASH_TIME:
				_to_free()
		"attack":
			_attack_step(ix, delta)
		"guard":
			vu = move_toward(vu, 0.0, ACCEL * delta)
			if ix != 0.0:
				facing = signf(ix)
			if not Input.is_action_pressed("guard") or not control:
				_to_free()
		"hurt":
			vu = move_toward(vu, 0.0, 18.0 * delta)
			if st_t > 0.38:
				_to_free()
		"down":
			# helper #7: thrown flat on his back (Knockdown_Back = UAL Hit_Knockback), a beat on the
			# ground, then a real get-up from the back (GetUp_Back = UAL LayToIdle), not Death01
			# reversed. Falls back to the old Death01 hold only if the clips are missing.
			vu = move_toward(vu, 0.0, 10.0 * delta)
			iframes = maxf(iframes, 0.2)
			if visual.has_clip("GetUp_Back"):
				if st_t < KD_FALL:
					visual.hold("Knockdown_Back", clampf(st_t / KD_FALL, 0.0, 1.0), 0.06)
				elif st_t < KD_FALL + KD_LIE:
					visual.hold("Knockdown_Back", 1.0, 0.05)
				elif st_t < KD_FALL + KD_LIE + KD_RISE:
					visual.hold("GetUp_Back", (st_t - KD_FALL - KD_LIE) / KD_RISE, 0.08)
				else:
					iframes = 0.5
					_to_free()
			elif st_t < 0.75:
				visual.hold("Death01", clampf(st_t / 0.75, 0.0, 1.0) * 0.97, 0.08)
			elif st_t < 1.45:
				visual.hold("Death01", 0.97, 0.05)
			elif st_t < 2.25:
				visual.hold("Death01", 0.97 * (1.0 - (st_t - 1.45) / 0.8), 0.05)
			else:
				iframes = 0.5
				_to_free()
		"throw":
			vu = move_toward(vu, 0.0, ACCEL * delta)
			if st_t > 0.42:
				_to_free()
		"pray":
			vu = 0.0
			if not Input.is_action_pressed("pray") or not control:
				pray_hold = 0.0
				_to_free()
		"dead", "cutscene":
			vu = move_toward(vu, 0.0, ACCEL * delta)
	physics_step(delta)
	_footsteps(delta)


func _free_move(ix: float, delta: float) -> void:
	if visual and visual.layer:
		visual.layer.set_motion(vu, RUN)
	var acc := ACCEL if on_ground else AIR_ACCEL
	vu = move_toward(vu, ix * RUN, acc * delta)
	if ix != 0.0:
		facing = signf(ix)
	if on_ground:
		# hysteresis: no run/idle flicker around the threshold (v0.5 anti-jitter)
		state = "run" if absf(vu) > (0.3 if state == "run" else 0.6) else "idle"
		if state == "run":
			visual.play("Jog_Fwd", 0.12, clampf(absf(vu) / RUN * 1.15, 0.5, 1.3))
		else:
			visual.play("Sword_Idle" if has_sword and visual.has_clip("Sword_Idle") else "Idle", 0.18)
	else:
		state = "jump"
		visual.hold("Jump", clampf(0.35 + (-vy / JUMP_V) * 0.25, 0.1, 0.8), 0.1)
		# variable jump height
		if not _jump_held and vy > 3.0:
			vy = move_toward(vy, 3.0, 60.0 * delta)
	_jump_held = Input.is_action_pressed("jump") and control
	if not control:
		return
	# lane switching at forks
	if lane_cooldown <= 0.0 and on_ground:
		if Input.is_action_pressed("path_up"):
			_try_lane(-1)
		elif Input.is_action_pressed("path_down"):
			_try_lane(1)
	if Input.is_action_just_pressed("jump") and on_ground:
		vy = JUMP_V
		on_ground = false
		_jump_held = true
		Fx.sfx("move.jump", global_position)
	elif Input.is_action_just_pressed("roll"):
		_start_roll(ix)
	elif Input.is_action_just_pressed("attack"):
		_start_attack(false)
	elif Input.is_action_just_pressed("heavy"):
		_start_attack(true)
	elif Input.is_action_pressed("guard") and on_ground:
		_start_guard()
	elif Input.is_action_just_pressed("holy_water"):
		_throw_water()
	elif Input.is_action_pressed("pray") and on_ground:
		state = "pray"
		st_t = 0.0
		pray_hold = 0.0
		visual.play("Fixing_Kneeling" if visual.has_clip("Fixing_Kneeling") else "Crouch_Idle", 0.2)


func _try_lane(dir: int) -> void:
	var lanes: Array = level.lanes_at(u)
	if lanes.size() < 2:
		return
	var idx := lanes.find(lat_target)
	if idx < 0:
		idx = 0
	var ni := clampi(idx + dir, 0, lanes.size() - 1)
	if ni != idx:
		lat_target = lanes[ni]
		lane_cooldown = 0.35
		vy = maxf(vy, 4.0)
		on_ground = false
		Fx.sfx("move.jump", global_position)


func _to_free() -> void:
	state = "idle"
	st_t = 0.0
	move = ""


func _use_stamina(n: float) -> bool:
	if stamina < n * 0.5:
		return false
	stamina = maxf(0.0, stamina - n)
	stamina_delay = 0.55
	return true


func _start_roll(ix: float) -> void:
	if not _use_stamina(22.0):
		return
	st_t = 0.0
	if ix == 0.0 and on_ground:
		state = "backdash"
		iframes = 0.2
		visual.play("Jump_Land" if visual.has_clip("Jump_Land") else "Idle", 0.05, 1.5, true)
	else:
		if ix != 0.0:
			facing = signf(ix)
		state = "roll"
		iframes = ROLL_IFRAMES
		visual.play("Roll", 0.05, 1.45, true)
	Fx.sfx("move.roll", global_position)


func _start_guard() -> void:
	state = "guard"
	st_t = 0.0
	guard_t = 0.0
	# v0.5: neutral stance underneath; the AnimLayer raises the buckler arm (guard_target)
	visual.play("Sword_Idle" if has_sword and visual.has_clip("Sword_Idle") else "Idle", 0.08)


func _start_attack(heavy: bool, chained := false) -> void:
	if heavy and level.near_yielded() != null:
		return # Yield interaction owns deliberate Heavy; not a combat combo.
	var m := ""
	if not on_ground:
		m = "air"
	elif heavy:
		if not _use_stamina(20.0):
			return
		m = "heavy" if has_sword else "staff_heavy"
		combo = 0
	elif has_sword:
		m = ["cut", "back", "finisher"][combo % 3]
		combo = (combo + 1) % 3
	else:
		m = ["staff1", "staff2"][combo % 2]
		combo = (combo + 1) % 2
	var ix := Input.get_axis("move_left", "move_right")
	if absf(ix) > 0.3:
		facing = signf(ix) # turn between swings, as in Castlevania
	move = m
	move_data = MOVES[m]
	state = "attack"
	st_t = 0.0
	queued = false
	hit_set = {}
	var clip: String = move_data[0]
	var dur: float = move_data[2]
	var clip_len := 1.0
	if visual.has_clip(clip):
		clip_len = visual.anim.get_animation(clip).length
	visual.play(clip, 0.06, clampf(clip_len * (1.0 - float(move_data[1])) / dur * 0.85, 0.6, 4.0), true)
	if visual.layer:
		visual.layer.attack(heavy)
	if visual.has_clip(clip):
		visual.anim.seek(float(move_data[1]) * clip_len, true)
	Fx.sfx(("swing.heavy" if heavy else "swing.medium") if has_sword else "swing.staff", global_position)
	if m == "air":
		vy = maxf(vy, 1.5)
	level.on_player_attack_start(self, m)


func _attack_step(ix: float, delta: float) -> void:
	var dur: float = move_data[2]
	var k := st_t / dur
	var w: float = move_data[3]
	var e: float = move_data[4]
	var lunge: float = move_data[7]
	# lunge during wind-up -> active
	if k < e and on_ground:
		vu = facing * lunge * (1.0 if k > w * 0.5 else 0.4)
	else:
		vu = move_toward(vu, 0.0, 30.0 * delta)
	if not on_ground and move != "air":
		vu = move_toward(vu, ix * RUN, AIR_ACCEL * delta)
	if k >= w and k <= e:
		level.player_hit_check(self, move, move_data, hit_set)
	if Input.is_action_just_pressed("attack") and control:
		queued = true
	# cancels: after active frames, roll / guard / jump cancel the recovery
	if k > e and control:
		if Input.is_action_just_pressed("roll"):
			_start_roll(ix)
			return
		if Input.is_action_just_pressed("jump") and on_ground:
			_to_free()
			vy = JUMP_V
			on_ground = false
			return
		if Input.is_action_pressed("guard") and on_ground:
			_start_guard()
			return
		if Input.is_action_just_pressed("heavy"):
			_start_attack(true, true)
			return
	if k >= 0.72 and queued and move not in ["heavy", "finisher", "staff_heavy"]:
		_start_attack(false, true)
		return
	if k >= 1.0:
		if move in ["finisher", "heavy", "staff_heavy"]:
			combo = 0
		_to_free()
		if not queued:
			combo = 0


func _throw_water() -> void:
	if flasks <= 0:
		Game.show_toast("No holy water left", 1.0)
		return
	flasks -= 1
	state = "throw"
	st_t = 0.0
	visual.play("Spell_Simple_Shoot" if visual.has_clip("Spell_Simple_Shoot") else "Punch_Jab", 0.06, 1.4, true)
	level.spawn_holy_water(self)


## Returns true if the hit landed (false: dodged/blocked).
func take_hit(dmg: float, from_u: float, attacker: Node = null, unblockable := false) -> bool:
	if dead or iframes > 0.0 or state == "cutscene":
		return false
	var from_dir := signf(from_u - u) if from_u != u else facing
	if state == "guard" and not unblockable and signf(from_dir) == signf(facing):
		if st_t <= PARRY_WINDOW:
			last_defense = "parry"
			Game.hitstop(0.11)
			Fx.sfx("parry", center())
			Fx.burst(level, center() + world_dir() * 0.5, Color(1.0, 0.85, 0.5), 22, 6.0, 0.35, 0.05)
			Fx.flash_light(level, center() + world_dir() * 0.5, Color(1, 0.8, 0.5), 4.0, 5.0, 0.15)
			_buckler_flash(Color(1.0, 0.85, 0.5), 2.5)
			if attacker and attacker.has_method("parried"):
				attacker.parried()
			Devices.rumble(0.2, 0.5, 0.12)
			return false
		if _use_stamina(16.0 + 8.0 * maxf(dmg - 1.0, 0.0)):
			last_defense = "block"
			Fx.sfx("block", center())
			Fx.burst(level, center() + world_dir() * 0.45, Color(1.0, 0.7, 0.4), 10, 4.0, 0.25, 0.04)
			_buckler_flash(Color(1.0, 0.7, 0.4), 1.0)
			vu = -facing * 2.6  # short guard skid (was 4.0: read as sliding)
			Game.hitstop(0.04)
			# chip: heavy blows bleed a little through the buckler (never the killing blow)
			if dmg >= 2.0:
				hp = maxf(minf(hp, 1.0), hp - dmg * 0.25)
				hp_changed.emit(hp, max_hp)
			return false
		last_defense = "guard_break"
		Game.show_toast("Guard broken", 0.8)
	else:
		last_defense = "unblockable" if (unblockable and state == "guard") else "hit"
	hp = maxf(0.0, hp - dmg)
	hp_changed.emit(hp, max_hp)
	iframes = 0.85
	state = "hurt"
	st_t = 0.0
	vu = -from_dir * 5.0 * 65.0 / mass
	vy = 3.0
	on_ground = false
	visual.play("Hit_Chest", 0.04, 1.3, true)
	if visual.layer:
		visual.layer.kick(Vector2(from_dir * facing, 1.0), 1.0)
	Game.hitstop(0.07)
	Game.shake(0.35)
	Devices.rumble(0.4, 0.8, 0.2)
	Fx.sfx("voice.hurt", center())
	Fx.burst(level, center(), Color(0.5, 0.05, 0.03), 8, 3.0, 0.4, 0.04, -9.0, false)
	if hp <= 0.0:
		# 1295 gate: a 16-year-old cannot out-fight Corrado; phase 1 ends in THE TURN, not a death
		if level and level.has_method("death_guard") and level.death_guard(self):
			hp = maxf(hp, 0.5)
			hp_changed.emit(hp, max_hp)
			return true
		_die()
	return true


## helper #6: a heavy blow (gate captain's ride-down) throws Elias flat; he gets up on his own
## after a readable beat (state "down"). Never while dead or in a cutscene.
const KD_FALL := 0.83   # Knockdown_Back clip length (thrown back, lands flat)
const KD_LIE := 0.6     # a readable beat flat on his back
const KD_RISE := 1.5    # GetUp_Back (rolls up through a sit to his feet)

func knock_down(from_u: float) -> void:
	if dead or state == "cutscene":
		return
	var from_dir := signf(from_u - u) if from_u != u else facing
	state = "down"
	st_t = 0.0
	facing = from_dir
	vu = -from_dir * 4.5
	iframes = 2.4
	print("KNOCKDOWN elias u=", snappedf(u, 0.1))
	Fx.sfx("voice.hurt", center())
	Game.shake(0.5)


func _die() -> void:
	dead = true
	state = "dead"
	visual.play("Death01", 0.1)
	died.emit()


func heal_full() -> void:
	hp = max_hp
	flasks = max_flasks
	hp_changed.emit(hp, max_hp)


func revive() -> void:
	placed = false
	dead = false
	heal_full()
	state = "idle"
	iframes = 1.5
	vu = 0.0
	vy = 0.0


func set_cutscene(on: bool) -> void:
	control = not on
	if on:
		state = "cutscene"
		vu = 0.0
		if kneeling:
			visual.play("Fixing_Kneeling" if visual.has_clip("Fixing_Kneeling") else "Crouch_Idle", 0.25)
		else:
			visual.play("Sword_Idle" if has_sword and visual.has_clip("Sword_Idle") else "Idle", 0.2)
	elif state == "cutscene":
		_to_free()


func _landed(fall: float) -> void:
	SfxManager.get_instance().land(level.surface_at(u), fall, global_position, SfxSurface.armour_of(self))


func _footsteps(delta: float) -> void:
	if state == "run" and on_ground:
		_step_t -= delta * absf(vu) / RUN
		if _step_t <= 0.0:
			_step_t = 0.33
			var s := SfxManager.get_instance()
			if s:
				s.footstep(level.surface_at(u), global_position, "run")
