class_name Enemy
extends Actor
## Enemies on the rail. kind:
##   "spearman"  Remnant spearman: closes in, telegraphed thrust (design 06: wind-up ~0.5 s), may yield.
##   "crossbow"  Remnant crossbowman: keeps distance, aims with a visible line, fires a bolt; may yield.
##   "larva"     lesser demonic manifestation (06 §4a tier I): a shape of shadow and air. At 0
##               Manifestation it is BROKEN (scattered smoke); hold Pray near it or hit it with holy water
##               to banish it (EXPULSUS), otherwise it re-forms. Never "killed".
##   "corrado"   Corrado da Cave, Remnant sergeant, mid-boss (06 §1a): sword + buckler, feint; phase 2
##               billhook overhead + hook pull; yields at 25 %.
## Humans who yield kneel: hold Pray to spare, a fresh heavy strike executes (cut-away, no gore).

signal defeated(enemy: Enemy, how: String)

const MODELS := {
	"spearman": "res://assets/characters/elias/elias_modular.glb",
	"crossbow": "res://assets/characters/elias/elias_modular.glb",
	"larva": "res://assets/characters/elias/elias_modular.glb",
	"torchbearer": "res://assets/characters/elias/elias_modular.glb",
	"shieldbearer": "res://assets/characters/elias/elias_modular.glb",
	"hound": "res://assets/characters/beasts/wolf.glb",
	"corrado": "res://assets/characters/elias/elias_modular.glb",
	"captain": "res://assets/characters/elias/elias_modular.glb",
}

var kind := "spearman"
var who := "remnant_spearman"
var personality := "disciplined"
var state := "idle" ## idle approach windup attack recover stagger yield broken gone
var st_t := 0.0
var aggro := 11.0
var can_yield := true
var has_token := false
var atk := {}
var atk_hit := false
var phase := 1
var turned := false     ## Corrado: THE TURN happened (phase 2 'Wounded', sword arm crushed)
var fight_t := 0.0      ## Corrado: seconds engaged (death-guard timing)
var deflects := 0
static var _boss_db: Dictionary = {}
var poise := 0.0
var flash := 0.0
var bob := 0.0
var aim_line: MeshInstance3D
var smoke: CPUParticles3D
var eye_light: OmniLight3D
var beast_mat: ShaderMaterial   # TOWN-V06: hound smoke-beast body (shaded, rim-lit, dissolves)
var cooldown := 0.0
var poise_t := 0.0  # v0.5 anti-jitter: light hits flash but do not re-flinch while > 0
var passive := false ## dark-path hook: demons do not attack their own instruments (06 §4b)
var yield_timer := 0.0
var spare_hold := 0.0
var recovered_from_break := 0
var strike_hold := 0.0
var strike_armed := false
var bind_hold := 0.0
var threat_age := 999.0
var authored_context: Dictionary = {}
var lethal_context: Dictionary = {}
var weapon_parts: Array[Node3D] = []
var leaving := false
var breath_handle: Node


func _exit_tree() -> void:
	# v0.3: the crossbow aim line lives under the level; free it with its owner (it used to linger
	# as a thin red "laser" after the crossbowman yielded, died or left the frame).
	if is_instance_valid(aim_line):
		aim_line.queue_free()
	if is_instance_valid(breath_handle):
		SfxManager.get_instance().stop(breath_handle, 0.0)

func setup_enemy(lvl: Node, k: String, at_u: float, at_lat := 0.0) -> Enemy:
	level = lvl
	kind = k
	u = at_u
	lat = at_lat
	lat_target = at_lat
	facing = -1.0
	visual = CharacterModel.new()
	add_child(visual)
	if k == "hound":
		# smoke-dog (06 §larvae): the authored wolf rig and clips, never a stretched biped
		visual.setup_native(MODELS[k], HOUND_CLIPS)
	else:
		visual.setup(MODELS[k])
		preload("res://scripts/actors/style_cast.gd").dress(visual, "spearman" if k in ["torchbearer", "shieldbearer"] else k)
	if k not in ["larva", "hound"]:
		preload("res://scripts/actors/style_figure.gd").outline(visual, 0.012, Color("#130f18") if (Game.level and Game.level.get_script().get_global_name() == "ChurchLevel") else Color("#2a2630"))
	match k:
		"spearman":
			max_hp = 4.0
			who = "remnant_spearman"
			_attach(Fx.make_spear(), true)
			visual.set_tint(Color.WHITE, 0.0) # faded Colonna red jack (placeholder for real Remnant kit)
		"crossbow":
			max_hp = 3.0
			who = "remnant_crossbow"
			aggro = 16.0
			_attach(Fx.make_crossbow(), true)
			visual.set_tint(Color(0.45, 0.4, 0.3), 0.15)
			_make_aim_line()
		"larva":
			max_hp = 5.0
			who = "larva"
			can_yield = false
			aggro = 13.0
			_make_demon_look()
			if visual.layer:
				visual.layer.profile = "demon"
		"torchbearer":
			# firebrand: torch in the left hand, sweeps close, hurls a fire-pot at range
			max_hp = 3.0
			who = "remnant_torchbearer"
			aggro = 14.0
			_attach(Fx.make_spear(), true)
			_attach(_make_torch(), false)
			visual.set_tint(Color(0.5, 0.32, 0.2), 0.1)
		"shieldbearer":
			# shield-bearer: turns frontal light blows on his buckler; heavy blows / rolls behind break it
			max_hp = 5.0
			mass = 85.0
			who = "remnant_shieldbearer"
			_attach(Fx.make_spear(), true)
			_attach(Fx.make_buckler(), false)
		"hound":
			max_hp = 3.0
			mass = 45.0
			who = "larva"
			can_yield = false
			aggro = 16.0
			body_height = 0.9
			# e1 capture: the native wolf rig stood ~2 m tall, taller than Elias; a smoke dog sits
			# about hip-high to him (body_height 0.9) -- fit the model to ~1.05 m at the head
			_fit_visual_height(1.05)
			_make_demon_look(false)
		"corrado":
			max_hp = 30.0
			mass = 90.0
			who = "corrado"
			personality = "proud"
			aggro = 14.0
			visual.scale = Vector3.ONE * 1.08
			body_height = 1.9
			_attach(Fx.make_sword(), true)
			_attach(Fx.make_buckler(), false)
			pass  # v0.5: colours via StyleCast dye (oxblood surcoat), no flat overlay
		"captain":
			# helper #6: 1295 gate boss, the masked captain of the Count's silent riders (demo-
			# progression). Black surcoat over dark mail, closed great helm; a sword, no buckler.
			# He cannot be killed here (he is Ruffo, the A12 rematch): GateCaptain floors his hp.
			max_hp = 24.0
			mass = 95.0
			who = "captain"
			personality = "cold"
			can_yield = false
			aggro = 14.0
			visual.scale = Vector3.ONE * 1.1
			body_height = 1.95
			_attach(Fx.make_sword(), true)
	var mailed := kind in ["corrado", "captain"]
	set_meta("sfx_material", "demon" if is_demon() else ("mail" if mailed else "gambeson"))
	set_meta("sfx_armour", "mail" if mailed else "cloth")
	if is_demon():
		breath_handle = SfxManager.get_instance().play("demon.breath", {"node": self})
	hp = max_hp
	y = level.ground_at(u, lat, 100.0)
	_place()
	return self


func _attach(n: Node3D, right: bool) -> void:
	weapon_parts.append(n)
	var sock := visual.hand_r if right else visual.hand_l
	if sock:
		sock.add_child(n)
		n.position = Vector3(0, 0.06, 0.02)
		n.rotation_degrees = Vector3(90, 0, 0)
	else:
		visual.add_child(n)


func _make_aim_line() -> void:
	aim_line = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, 1.0)
	aim_line.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# v0.3: warm ochre streak whose alpha ramps with the wind-up (was a constant red laser).
	m.albedo_color = Color(0.95, 0.62, 0.28, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aim_line.material_override = m
	aim_line.visible = false
	level.add_child(aim_line)


const HOUND_CLIPS := {"Jog_Fwd": "Gallop", "Sword_Idle": "Idle", "Punch_Cross": "Attack", "Punch_Jab": "Attack",
	"Hit_Chest": "Idle_HitReact_Left", "Hit_Head": "Idle_HitReact_Right", "Death01": "Death", "Crouch_Idle": "Idle_2_HeadLow",
	"Spell_Simple_Shoot": "Attack"}


func _make_torch() -> Node3D:
	var t := Node3D.new()
	t.name = "Torch"
	var haft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.028
	cm.bottom_radius = 0.022
	cm.height = 0.62
	cm.radial_segments = 8
	haft.mesh = cm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.24, 0.16, 0.1)
	wm.roughness = 0.9
	haft.material_override = wm
	t.add_child(haft)
	var head := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.05
	hm.bottom_radius = 0.035
	hm.height = 0.12
	hm.radial_segments = 8
	head.mesh = hm
	var pitch := StandardMaterial3D.new()
	pitch.albedo_color = Color(0.08, 0.05, 0.04)
	pitch.emission_enabled = true
	pitch.emission = Color(0.6, 0.2, 0.05)
	head.material_override = pitch
	head.position.y = 0.33
	t.add_child(head)
	var fire := FireFX.make("torch", true, false)
	fire.position.y = 0.38
	fire.set_meta("upright", true)
	t.add_child(fire)
	return t


func _process(_d: float) -> void:
	# the torch flame burns upward whatever the arm does
	for w in weapon_parts:
		if is_instance_valid(w) and w.name == "Torch":
			var f: Node3D = w.get_child(2)
			f.global_basis = Basis.IDENTITY


func _make_demon_look(humanoid := true) -> void:
	# A body of shadow and air (Aquinas: assumed bodies). Round 3: an opaque ink-black mass (reads
	# as one menacing silhouette, no sorting artefacts) with an ember rim, ember eyes and smoke.
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.012, 0.01, 0.016)
	m.roughness = 1.0
	m.rim_enabled = true
	m.rim = 0.7
	m.rim_tint = 0.0
	m.emission_enabled = true
	m.emission = Color(0.07, 0.012, 0.012)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if humanoid:
		visual.set_override(m)
		preload("res://scripts/actors/style_figure.gd").demon(visual, m)
	else:
		# TOWN-V06 (Jared: "the hound is a solid black unlit blob"): shaded smoke body with moon and
		# ember rims, ember veins, and a burn-away dissolve when banished
		beast_mat = ShaderMaterial.new()
		beast_mat.shader = preload("res://shaders/actors/smoke_beast.gdshader")
		visual.set_override(beast_mat)
	smoke = CPUParticles3D.new()
	smoke.amount = 28
	smoke.lifetime = 1.4
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.3, 0.9, 0.3)
	smoke.position = Vector3(0, 1.0, 0)
	if kind == "hound":
		# TOWN-V06 #4: the hound is hip height now (fit 1.05 m); smoke streams off its back and flanks
		# and trails behind it so the body reads as smoke, not a wolf
		# helper #5: denser, longer trail (the fray alone did not read at gameplay size)
		smoke.amount = 56
		smoke.lifetime = 1.6
		smoke.emission_box_extents = Vector3(0.6, 0.25, 0.2)
		smoke.position = Vector3(0, 0.62, 0)
		smoke.local_coords = false
	smoke.gravity = Vector3(0, 0.9, 0)
	smoke.initial_velocity_max = 0.4
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.2
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	var tex_path := "res://assets/textures/fire_smoke/smoke_flipbook/smoke_flipbook.tres"
	sm.albedo_color = Color(0.03, 0.02, 0.03, 0.55)
	# soft round puff (the quads were drawn as hard squares before)
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var pg := Gradient.new()
	pg.set_color(0, Color(1, 1, 1, 1))
	pg.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = pg
	puff.width = 64
	puff.height = 64
	sm.albedo_texture = puff
	q.material = sm
	smoke.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.25, Color(1, 1, 1, 0.8))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	smoke.color_ramp = g
	add_child(smoke)
	eye_light = OmniLight3D.new()
	eye_light.light_color = Color(1.0, 0.25, 0.1)
	eye_light.light_energy = 0.8
	eye_light.omni_range = 2.2
	eye_light.position = Vector3(0, 1.62, 0.15)
	add_child(eye_light)


func is_demon() -> bool:
	return kind == "larva" or kind == "hound"


func is_human() -> bool:
	return not is_demon()


func _physics_process(delta: float) -> void:
	if level == null:
		return
	if aim_line and aim_line.visible and (state != "windup" or level.busy):
		aim_line.visible = false
	if state == "gone":
		if leaving:
			vu = facing * 2.0
			physics_step(delta)
		return
	if level.busy:
		vu = 0.0
		physics_step(delta)
		return
	st_t += delta
	threat_age += delta
	if state in ["approach", "windup", "attack"] and not passive:
		threat_age = 0.0
	cooldown -= delta
	poise_t = maxf(0.0, poise_t - delta)
	flash = maxf(0.0, flash - delta * 4.0)
	var p: Player = level.player
	var du := p.u - u
	var dist := absf(du)
	var lane_ok := absf(p.lat - lat) < 1.2
	match state:
		"idle":
			vu = 0.0
			visual.play("Sword_Idle" if kind == "corrado" else "Idle", 0.2)
			if dist < aggro and not p.dead:
				state = "approach"
				level.on_enemy_aggro(self)
		"approach":
			_face(du)
			_ai_approach(p, du, dist, lane_ok, delta)
		"windup":
			vu = move_toward(vu, 0.0, 30.0 * delta)
			_windup(p, du, delta)
		"attack":
			_attack(p, du, delta)
		"recover":
			# helper #7: a horse at the gallop runs out its pass (slows over ~1.5 s), it does not stop dead
			vu = move_toward(vu, 0.0, (6.5 if has_meta("mounted") else 20.0) * delta)
			if st_t > float(atk.get("recover", 0.5)):
				_release()
				state = "approach"
				st_t = 0.0
		"stagger":
			vu = move_toward(vu, 0.0, 14.0 * delta)
			if st_t > float(atk.get("stagger_t", 0.55)):
				state = "approach"
				st_t = 0.0
		"yield":
			vu = 0.0
			_yield_step(p, dist, delta)
		"broken":
			vu = 0.0
			_broken_step(p, dist, delta)
	if aim_line and state != "windup":
		aim_line.visible = false
	if is_demon() and state not in ["broken"]:
		bob += delta * 3.0
	physics_step(delta)
	if is_demon():
		# Manifestation motion belongs to torso/smoke; raising the entire rig breaks sole contact.
		visual.position.y = 0.0
		if eye_light:
			eye_light.light_energy = 0.8 + (3.0 if state == "windup" else 0.0)


func _face(du: float) -> void:
	# deadzone: no turn-on-the-spot flicker when bodies are level (v0.5 anti-jitter)
	if absf(du) > 0.5:
		facing = signf(du)


func _ai_approach(p: Player, du: float, dist: float, lane_ok: bool, delta: float) -> void:
	if visual and visual.layer:
		visual.layer.set_motion(vu, 4.0)
	if p.dead:
		vu = move_toward(vu, 0.0, 20.0 * delta)
		visual.play("Idle", 0.2)
		return
	if passive or (is_demon() and level.demons_passive()):
		# dark path: they follow at the edge of the light, never attack (06 §4b)
		var want := 5.0
		vu = move_toward(vu, signf(du) * (2.5 if dist > want else 0.0), 12.0 * delta)
		visual.play("Walk" if absf(vu) > 0.3 else "Idle", 0.2)
		return
	var speed := 3.4
	var reach := 2.3
	match kind:
		"crossbow":
			speed = 2.6
			reach = 14.0
		"larva":
			speed = 4.4
			reach = 3.4
		"hound":
			speed = 6.4
			reach = 3.6
		"torchbearer":
			speed = 3.0
			reach = 9.0 if cooldown <= -1.5 else 2.4   # hurls only after holding back a while
		"shieldbearer":
			speed = 2.4
			reach = 2.3
		"corrado":
			speed = float(boss_phase_data().get("speed", 3.0))
			reach = 2.3  # v0.5: hit reach matches the visible blade (no phantom 2.8-4.2 m hits)
		"captain":
			speed = 3.1
			reach = 2.4
	var target_vu := 0.0
	if kind == "crossbow":
		if dist < 5.5:
			target_vu = -signf(du) * speed # back off
		elif dist > 12.0:
			target_vu = signf(du) * speed
	elif dist > reach * 0.8:
		target_vu = signf(du) * speed
	elif dist < 1.2:
		target_vu = -signf(du) * 1.5
	vu = move_toward(vu, target_vu, 18.0 * delta)
	var moving: bool = absf(vu) > (0.2 if visual.current in ["Walk", "Jog_Fwd"] else 0.5)
	if moving:
		var jog: bool = absf(vu) > (2.2 if visual.current == "Jog_Fwd" else 2.7)
		visual.play("Jog_Fwd" if jog else "Walk", 0.2, 1.0)
	else:
		visual.play("Sword_Idle" if kind in ["corrado", "captain"] else "Idle", 0.2)
	if dist <= reach and lane_ok and cooldown <= 0.0 and absf(p.y - y) < 2.5 and p.state != "down":
		if kind in ["corrado", "captain"] or Game.request_token(self):
			has_token = kind not in ["corrado", "captain"]
			_begin_attack(dist)


var _last_moves: Array = []


## v0.5: attack tables (data, so tests can check telegraph/fairness rules). Every wind-up is
## >= 0.45 s (readable), unblockable moves wind up >= 0.7 s and flash red; Corrado phase 2 is
## faster in recovery, not in telegraph. Every attack leaves a punish window (recover >= 0.5 s).
static func boss_data() -> Dictionary:
	if _boss_db.is_empty():
		var t: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/bosses/corrado.json"))
		_boss_db = t if t is Dictionary else {"phase1": {}, "phase2": {}, "turn": {}, "mercy": {}}
	return _boss_db


func boss_phase_data() -> Dictionary:
	return boss_data().get("phase%d" % phase, {})


static func attack_table(k: String, ph := 1) -> Array:
	if k == "corrado" and boss_data().get("phase%d" % ph, {}).has("attacks"):
		return (boss_data()["phase%d" % ph]["attacks"] as Array).duplicate(true)
	match k:
		"captain":
			# helper #6: every wind-up >= 0.55 s; the ride-down (unblockable, red flash, 0.85 s)
			# throws Elias flat (knockdown) - roll it; each blow leaves a >= 0.7 s punish window.
			return [
				{"name": "cut", "windup": 0.55, "active": 0.2, "recover": 0.75, "dmg": 1.0, "reach": 2.3, "lunge": 4.5, "clip": "Sword_Attack"},
				{"name": "thrust", "windup": 0.6, "active": 0.18, "recover": 0.8, "dmg": 1.0, "reach": 2.7, "lunge": 6.5, "clip": "Punch_Jab"},
				{"name": "ride_down", "windup": 0.85, "active": 0.24, "recover": 1.15, "dmg": 1.5, "reach": 2.5, "lunge": 5.0, "clip": "Sword_Attack", "unblockable": true, "knockdown": true},
			]
		"spearman":
			return [{"name": "thrust", "windup": 0.55, "active": 0.18, "recover": 0.6, "dmg": 1.0, "reach": 2.7, "lunge": 5.0, "clip": "Punch_Jab"}]
		"crossbow":
			return [{"name": "bolt", "windup": 1.0, "active": 0.05, "recover": 1.6, "dmg": 1.0, "clip": "Spell_Simple_Shoot"}]
		"larva":
			return [{"name": "rake", "windup": 0.5, "active": 0.32, "recover": 0.7, "dmg": 1.0, "reach": 1.8, "lunge": 9.0, "clip": "Punch_Cross"}]
		"hound":
			# crouch-and-spring: the head drops and the eyes flare (0.55 s), then a long low leap
			return [{"name": "spring", "windup": 0.55, "active": 0.34, "recover": 0.9, "dmg": 1.0, "reach": 1.9, "lunge": 11.0, "clip": "Attack", "crouch": "Idle_2_HeadLow"}]
		"torchbearer":
			return [{"name": "sweep", "windup": 0.6, "active": 0.22, "recover": 0.7, "dmg": 1.0, "reach": 2.5, "lunge": 4.0, "clip": "Sword_Attack"},
				{"name": "firepot", "windup": 0.9, "active": 0.05, "recover": 1.3, "dmg": 1.0, "clip": "Spell_Simple_Shoot", "ranged": true}]
		"shieldbearer":
			return [{"name": "shove", "windup": 0.6, "active": 0.2, "recover": 0.8, "dmg": 0.5, "reach": 1.9, "lunge": 6.0, "clip": "Punch_Jab", "push": true},
				{"name": "thrust", "windup": 0.65, "active": 0.18, "recover": 0.7, "dmg": 1.0, "reach": 2.6, "lunge": 4.0, "clip": "Punch_Jab"}]
		"corrado":
			if ph == 1:
				return [
					{"name": "bash", "windup": 0.48, "active": 0.16, "recover": 0.8, "dmg": 1.0, "reach": 1.7, "lunge": 4.0, "clip": "Punch_Jab"},
					{"name": "rising", "windup": 0.5, "active": 0.2, "recover": 0.7, "dmg": 1.0, "reach": 2.2, "lunge": 4.5, "clip": "Sword_Attack"},
					{"name": "feint", "windup": 0.55, "active": 0.2, "recover": 0.8, "dmg": 1.0, "reach": 2.2, "lunge": 5.0, "clip": "Sword_Attack", "feint": true},
				]
			return [
				{"name": "overhead", "windup": 0.75, "active": 0.22, "recover": 1.1, "dmg": 2.0, "reach": 2.4, "lunge": 4.0, "clip": "Sword_Attack", "unblockable": true},
				{"name": "hook", "windup": 0.5, "active": 0.2, "recover": 0.8, "dmg": 1.0, "reach": 2.0, "lunge": 7.0, "clip": "Punch_Cross", "pull": true},
				{"name": "rising", "windup": 0.45, "active": 0.2, "recover": 0.55, "dmg": 1.0, "reach": 2.2, "lunge": 5.0, "clip": "Sword_Attack"},
			]
	return [{"name": "swing", "windup": 0.5, "active": 0.2, "recover": 0.6, "dmg": 1.0, "reach": 2.0, "lunge": 3.0, "clip": "Punch_Jab"}]


func _begin_attack(dist: float) -> void:
	state = "windup"
	st_t = 0.0
	atk_hit = false
	var opts := attack_table(kind, phase)
	if kind == "torchbearer":
		var far := dist > 3.5
		opts = opts.filter(func(a): return bool(a.get("ranged", false)) == far)
	# v0.5 boss fairness: never the same Corrado move three times running
	if opts.size() > 1 and _last_moves.size() >= 2 and _last_moves[-1] == _last_moves[-2]:
		opts = opts.filter(func(a): return a.name != _last_moves[-1])
	if has_meta("mounted"):
		# helper #7: in the saddle the captain only cuts from horseback or rides Elias down
		opts = opts.filter(func(a): return a.name in ["cut", "ride_down"])
	atk = (opts[randi() % opts.size()] as Dictionary).duplicate()
	if has_meta("mounted") and atk.name == "ride_down":
		# the ride-down is a real gallop pass: the horse charges THROUGH Elias's line (not solid
		# while it passes, see SliceLevel._solid) and runs out beyond him before wheeling
		atk.lunge = 9.0
		atk.active = 0.75
		atk.reach = 2.6
		atk.recover = 1.6
	elif has_meta("mounted") and atk.name == "cut":
		atk.lunge = 6.0
		atk.active = 0.3
	_last_moves.append(atk.name)
	if _last_moves.size() > 4:
		_last_moves.pop_front()
	var clip: String = atk.clip
	visual.hold(String(atk.get("crouch", clip)), 0.12 if not atk.has("crouch") else 0.5, 0.1)
	flash = 1.0
	Fx.sfx("demon.growl" if is_demon() else ("voice.attack.crossbow" if kind == "crossbow" else "voice.attack"), center())
	if atk.get("unblockable", false):
		# v0.5: unblockable blows flash RED (dodge, don't guard) - readable on both facings
		Fx.flash_light(level, center() + Vector3.UP * 0.6, Color(1.0, 0.15, 0.1), 4.0, 3.5, 0.35)
		Fx.burst(level, center() + Vector3.UP * 0.9, Color(1.0, 0.18, 0.1), 14, 3.0, 0.35, 0.05)
		Fx.sfx("parry", center())  # metallic ring: the blade is lifted for a killing blow


func _windup(p: Player, du: float, _delta: float) -> void:
	var wt: float = atk.windup
	if atk.get("unblockable", false):
		visual.set_tint(Color(1.0, 0.12, 0.08), 0.45 * (0.6 + 0.4 * sin(st_t * 30.0)))
	elif not is_demon():
		visual.set_tint(Color(1.0, 0.9, 0.75), (0.0 if kind == "corrado" else 0.12) * flash)
	if kind == "crossbow" and aim_line:
		_face(du)
		aim_line.visible = true
		(aim_line.material_override as StandardMaterial3D).albedo_color.a = clampf(st_t / maxf(wt, 0.01), 0.0, 1.0) * 0.6
		var a := center() + Vector3.UP * 0.2
		var b := p.center()
		aim_line.global_position = (a + b) * 0.5
		var direction := b - a
		if direction.length_squared() > 0.0001:
			aim_line.look_at(b, Vector3.FORWARD if absf(direction.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP)
			aim_line.scale = Vector3(1, 1, direction.length())
		else:
			aim_line.visible = false
	if atk.get("feint", false) and st_t > wt * 0.6 and not atk.has("feinted"):
		atk["feinted"] = true
		st_t = 0.0
		atk.windup = 0.32 # the first swing stops; punish the real second one
		visual.hold(atk.clip, 0.05, 0.05)
		return
	if st_t >= wt:
		state = "attack"
		st_t = 0.0
		var clip: String = atk.clip
		visual.play(clip, 0.04, 1.6, true)
		if visual.layer:
			visual.layer.attack(is_demon() or kind == "corrado")
		if visual.has_clip(clip) and kind != "hound":
			visual.anim.seek(0.25 * visual.anim.get_animation(visual._clip(clip)).length, true)
		if atk.get("ranged", false) and kind == "torchbearer":
			var b := Bolt.new()
			level.add_child(b)
			b.launch(level, self, center() + Vector3.UP * 0.5, p.center(), "firepot")
			Fx.sfx("swing.medium", center())
		elif kind == "crossbow":
			level.spawn_bolt(self, p)
			Fx.sfx("crossbow.loose", center())
		else:
			Fx.sfx("demon.attack" if is_demon() else "swing.medium", center())
		if not is_demon():
			visual.set_tint(Color.WHITE, 0.0)


func _attack(p: Player, du: float, delta: float) -> void:
	var act: float = atk.active
	if st_t < act:
		vu = facing * float(atk.get("lunge", 0.0))
		if not atk_hit and kind != "crossbow" and not atk.get("ranged", false):
			var reach: float = atk.get("reach", 2.0)
			if signf(du) == facing and absf(du) <= reach and absf(p.lat - lat) < 1.2 and absf(p.y - y) < 1.7:
				atk_hit = true
				var landed: bool = p.take_hit(float(atk.dmg) * level.damage_mult(), u, self, bool(atk.get("unblockable", false)))
				if landed and atk.get("pull", false):
					p.vu = -facing * 7.0
				if landed and atk.get("knockdown", false) and not p.dead and p.has_method("knock_down"):
					p.knock_down(u)
				if atk.get("push", false):
					p.vu = facing * 9.0   # shield shove: sends Elias back even through his guard
	else:
		vu = move_toward(vu, 0.0, 30.0 * delta)
		state = "recover"
		st_t = 0.0
		cooldown = float(boss_phase_data().get("cooldown", 0.6)) if kind == "corrado" else randf_range(0.8, 1.6)


func parried() -> void:
	if state in ["attack", "windup"]:
		state = "stagger"
		st_t = 0.0
		atk["stagger_t"] = 1.1
		visual.play("Hit_Head", 0.05, 0.8, true)
		if visual.layer:
			visual.layer.kick(Vector2(0.0, 1.6), 1.6)
		vu = -facing * 3.0
		_release()


func _release() -> void:
	if has_token:
		Game.release_token(self)
		has_token = false


## Returns true if the strike connected.
func take_damage(dmg: float, from_dir: float, knock: float, heavy: bool, holy := false) -> bool:
	if state in ["gone", "scripted"]:
		return false
	if state == "yield":
		# Damage / buffered combo tails never authorize a deliberate finisher.
		return false
	if state == "broken":
		if holy:
			banish()
		return holy
	if is_demon() and holy:
		dmg *= 3.0
	# 1295 gate: Corrado is a veteran sword-for-hire; in phase 1 he turns most blows aside on his
	# buckler, shoves the boy back, and cannot be worn below hp_floor (data/bosses/corrado.json).
	if kind == "corrado" and state not in ["stagger", "yield"]:
		var pd := boss_phase_data()
		var chance := float(pd.get("deflect_heavy" if heavy else "deflect_light", 0.0))
		if chance > 0.0 and randf() < chance:
			_boss_deflect(from_dir, float(pd.get("shove", 4.0)))
			return false
	# shield-bearer: light blows from the front ring off the buckler (heavy / from behind land)
	if kind == "shieldbearer" and not heavy and not holy and state in ["idle", "approach", "recover"] and signf(-from_dir) == facing:
		_boss_deflect(from_dir, 3.0)
		return false
	lethal_context = combat_context(false)
	hp -= dmg
	flash = 1.0
	vu = from_dir * knock * 65.0 / mass
	# v0.5 anti-jitter (Jared: fights looked jittery). Repeated light hits used to restart the
	# flinch clip every swing and cancel each wind-up a few frames in (Hit_Chest <-> Sword_Attack
	# thrash, 21 times in one Corrado fight). Now: a flinch is never restarted mid-flinch (the
	# timer is extended instead), and after a flinch the enemy has a short poise window in which
	# light hits only flash and push; Corrado also keeps hyper-armour while swinging.
	var interrupt := true
	if not heavy and kind in ["corrado", "captain"] and state == "attack":
		interrupt = false
	if not heavy and poise_t > 0.0 and state != "stagger":
		interrupt = false
	if interrupt:
		if state == "stagger":
			st_t = minf(st_t, 0.08)
		else:
			state = "stagger"
			st_t = 0.0
			atk["stagger_t"] = 0.32 if kind != "corrado" else 0.28
			_release()
			visual.play("Hit_Chest", 0.06, 1.3, true)
			poise_t = (1.1 if kind == "corrado" else 0.5) + float(atk.get("stagger_t", 0.3))
			cooldown = maxf(cooldown, 0.35)
	else:
		vu *= 0.4  # armoured: a hit nudges but does not shove
	if visual.layer:
		visual.layer.kick(Vector2(-from_dir * 0.6, 1.0), 1.6 if heavy else 1.0)
	if kind == "corrado":
		if phase == 1:
			hp = maxf(hp, max_hp * float(boss_phase_data().get("hp_floor", 0.65)))
		elif hp <= max_hp * float(boss_phase_data().get("yield_frac", 0.0)) + 0.001:
			_yield()
			return true
	if kind == "captain":
		hp = maxf(hp, 1.0)   # GateCaptain stages the beats; he is never killed at the gate
		return true
	if hp <= 0.0:
		if is_demon():
			_break()
		elif can_yield and kind != "corrado" and level.should_yield(self):
			_yield()
		else:
			_fall()
	elif can_yield and kind != "corrado" and hp <= max_hp * 0.3 and level.should_yield(self):
		_yield()
	return true


func _boss_deflect(from_dir: float, shove: float) -> void:
	deflects += 1
	_face(-from_dir)
	var hit_at: Vector3 = center() + Vector3.UP * 0.25 - level.rail.tangent(u) * from_dir * 0.4
	Fx.sfx("parry", hit_at)
	Fx.burst(level, hit_at, Color(1.0, 0.82, 0.45), 16, 5.0, 0.3, 0.045)
	Fx.flash_light(level, hit_at, Color(1.0, 0.8, 0.5), 3.0, 4.0, 0.12)
	Game.hitstop(0.05)
	var p = level.player
	if p and is_instance_valid(p) and not p.dead:
		p.vu = -signf(u - p.u) * shove
		if p.visual and p.visual.layer:
			p.visual.layer.kick(Vector2(-1.0, 0.8), 1.2)
	if visual.layer:
		visual.layer.kick(Vector2(0.3, 0.4), 0.6)


## THE TURN (called by the level after the beam): phase 2 'Wounded', left-handed and limping.
func wound(hp_frac: float) -> void:
	turned = true
	phase = 2
	hp = max_hp * hp_frac
	state = "recover"
	st_t = 0.0
	cooldown = 1.5
	poise_t = 0.0
	_last_moves.clear()
	visual.set_meta("wounded", true)
	if visual.anim:
		visual.anim.speed_scale = float(boss_phase_data().get("anim_speed", 0.85))
	if visual.layer and "limp_arm" in visual.layer:
		visual.layer.limp_arm = 1.0
	level.on_boss_phase(self, 2)


func _yield() -> void:
	state = "yield"
	st_t = 0.0
	strike_hold = 0.0
	strike_armed = false
	bind_hold = 0.0
	_drop_weapons()
	hp = maxf(hp, 0.5)
	_release()
	visual.play("Crouch_Idle" if visual.has_clip("Crouch_Idle") else "Sitting_Idle", 0.25)
	level.on_enemy_yield(self)


func _yield_step(p: Player, dist: float, delta: float) -> void:
	var near := dist < 3.0 and absf(p.lat - lat) < 1.2 and p.control and p.on_ground
	if near and strike_gate(Input.is_action_pressed("heavy"), delta):
		lethal_context = combat_context(true)
		level.execute_enemy(self)
		return
	if near and Input.is_action_pressed("interact"):
		bind_hold += delta
		if bind_hold >= 2.0:
			bind_hold = 0.0
			level.bind_enemy(self)
	else:
		bind_hold = 0.0
	if near and Input.is_action_pressed("pray"):
		spare_hold += delta
		if spare_hold >= 1.2:
			level.spare_enemy(self)
	else:
		spare_hold = maxf(0.0, spare_hold - delta * 2.0)
	if dist > 18.0:
		yield_timer += delta
		if yield_timer > 3.0:
			level.spare_enemy(self, "let_go")


func strike_gate(pressed: bool, delta: float) -> bool:
	# User's ~1 s safety lock supersedes the older 0.4 s table.
	if state != "yield" or st_t < 1.0:
		strike_hold = 0.0
		strike_armed = false
		return false
	if not pressed:
		strike_armed = true
		strike_hold = 0.0
	elif strike_armed:
		strike_hold += delta
		if strike_hold >= 0.3:
			strike_armed = false
			strike_hold = 0.0
			return true
	return false

func combat_context(deliberate: bool) -> Dictionary:
	var c := authored_context.duplicate(true)
	c["demon"] = is_demon()
	c["threat_active"] = threat_age < 4.0 and state not in ["yield", "gone", "broken"]
	c["yielded"] = state == "yield"
	c["disarmed"] = state == "yield"
	c["wounded_helpless"] = state == "yield"
	c["deliberate"] = deliberate
	return c

func _drop_weapons() -> void:
	# v0.3: weapons fall IN the lane plane and lie flat along the street. A free RigidBody could
	# tumble toward the camera and prop itself against the foreground lip, leaving a giant pike shaft
	# hanging from the top of the frame (release-v02c slice_05). Scripted fall = deterministic.
	var t: Vector3 = level.rail.tangent(u) if level and "rail" in level and level.rail else Vector3.RIGHT
	var sd: Vector3 = level.rail.side(u) if level and "rail" in level and level.rail else Vector3.BACK
	var gy: float = level.ground_at(u, lat, 100.0) if level and level.has_method("ground_at") else global_position.y
	var k := 0
	for part in weapon_parts:
		if not is_instance_valid(part):
			continue
		var pose := part.global_transform
		part.reparent(level, true)
		part.global_transform = pose
		# lie along the tangent (weapon long axis = local +Y), flat side down, just behind the body
		var dir := t * (1.0 if k % 2 == 0 else -1.0)
		var up_axis := Vector3.UP
		var x_axis := dir.cross(up_axis).normalized()
		var rest := Basis(x_axis, dir, x_axis.cross(dir).normalized())
		var land := global_position + dir * 0.25 - sd * (0.15 + 0.12 * k)
		land.y = gy + 0.025
		var tw := part.create_tween()
		tw.tween_property(part, "global_transform", Transform3D(rest, land), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(part, "global_position", land + Vector3.UP * 0.05, 0.08).set_ease(Tween.EASE_OUT)
		tw.tween_property(part, "global_position", land, 0.08).set_ease(Tween.EASE_IN)
		tw.tween_interval(14.0)
		tw.tween_callback(part.queue_free)
		k += 1
	weapon_parts.clear()
	Fx.sfx("item.weapon.drop", center())

func _fall() -> void:
	state = "gone"
	_release()
	visual.play("Death01", 0.08)
	defeated.emit(self, "fell")
	# Round 3: the body stays a beat, then sinks and fades into the ground (no pop)
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_method(func(a: float): visual.set_tint(Color(0.05, 0.04, 0.05), a), 0.0, 0.85, 0.5)
	tw.parallel().tween_property(visual, "position:y", visual.position.y - 0.35, 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _break() -> void:
	# the assumed shape scatters; banish it or it re-forms (06 §4a)
	state = "broken"
	st_t = 0.0
	_release()
	visual.visible = true
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.3, 0.35, 1.3), 0.35)
	if smoke:
		smoke.amount = 40
	level.on_demon_broken(self)


func _broken_step(p: Player, dist: float, delta: float) -> void:
	if dist < 3.2 and Input.is_action_pressed("pray") and p.control:
		spare_hold += delta
		if spare_hold >= 0.8:
			banish()
			return
	else:
		spare_hold = maxf(0.0, spare_hold - delta)
	if st_t > 4.5:
		# it re-forms
		recovered_from_break += 1
		hp = max_hp * 0.5
		state = "approach"
		st_t = 0.0
		var tw := create_tween()
		tw.tween_property(visual, "scale", Vector3(1.05, 1.12, 1.05), 0.4)
		Game.show_toast("It re-forms", 1.0)


func _fit_visual_height(h: float) -> void:
	var top := 0.0
	for m in visual.meshes:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf: Transform3D = visual.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else mi.transform
		var ab: AABB = xf * mi.mesh.get_aabb()
		top = maxf(top, ab.end.y)
	if top > 0.2:
		visual.scale = Vector3.ONE * (h / top)
	print("HOUND fit top=%.2f scale=%.2f" % [top, visual.scale.x])


func banish() -> void:
	if state == "gone":
		return
	state = "gone"
	_release()
	var c := center()
	Fx.flash_light(level, c, Color(1.0, 0.95, 0.8), 9.0, 8.0, 0.6)
	Fx.burst(level, c, Color(0.05, 0.04, 0.05), 60, 3.0, 1.6, 0.12, 0.6, false) # dark ash rising
	Fx.burst(level, c, Color(1.0, 0.92, 0.7), 18, 5.0, 0.4, 0.05) # brief light
	Fx.sfx("holy.flame.ignite", c)
	Fx.sfx("demon.death", c)
	defeated.emit(self, "banished")
	level.on_demon_banished(self)
	var tw := create_tween()
	tw.set_parallel(true)
	if eye_light:
		tw.tween_property(eye_light, "light_energy", 0.0, 0.3)
	if beast_mat:
		# TOWN-V06: the smoke body burns away into ash from glowing edges instead of popping out
		Fx.burst(level, c, Color(0.35, 0.3, 0.32), 40, 1.6, 1.4, 0.1, 0.9, false) # grey ash drifting up
		tw.tween_method(func(v: float): beast_mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.9)
		if smoke:
			smoke.amount = 40
			tw.tween_property(smoke, "emitting", false, 0.0).set_delay(0.6)
		tw.chain().tween_interval(0.6)
		tw.chain().tween_callback(queue_free)
		return
	tw.tween_property(visual, "scale", Vector3(0.6, 1.6, 0.6), 0.5)
	if smoke:
		smoke.emitting = false
	tw.chain().tween_callback(queue_free)
	visual.visible = false


func leave() -> void:
	state = "gone"
	facing = 1.0 if randf() > 0.5 else -1.0
	visual.play("Jog_Fwd", 0.2)
	leaving = true
	get_tree().create_timer(2.0).timeout.connect(queue_free)
