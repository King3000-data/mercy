extends TestCase
## v0.5 buckler (Jared: "Elias needs a shield to deflect attacks with"). Drives the production
## slice level: Elias holds a buckler on the left hand; Guard blocks frontal hits for stamina (heavy
## blows chip), a guard raised <=150 ms before the hit deflects and staggers the attacker, attacks
## flagged unblockable go through the guard, hits from behind are not blocked. Every case runs
## facing right AND left, against a Remnant and against Corrado.

var level: Node


func before_each() -> void:
	super.before_each()
	level = load("res://scenes/slice/slice_level.tscn").instantiate()
	get_tree().root.add_child(level)
	await frames(20)


func after_each() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(level):
		level.queue_free()
	await frames(2)
	super.after_each()


func _enemy(kind: String, du: float) -> Enemy:
	var p: Player = level.player
	var e := Enemy.new()
	level.add_child(e)
	e.setup_enemy(level, kind, p.u + du, 0.0)
	e.set_physics_process(false)
	return e


func _reset(p: Player, f: float) -> void:
	p.control = false
	p.iframes = 0.0
	p.dead = false
	p.hp = p.max_hp
	p.stamina = Player.STAMINA_MAX
	p.facing = f
	p._to_free()


func _guard(p: Player, held: float) -> void:
	p._start_guard()
	p.st_t = held


func test_buckler_attached_to_left_hand() -> void:
	var p: Player = level.player
	check(p.buckler != null, "Elias carries a buckler")
	if p.buckler == null:
		return
	check(p.buckler.get_parent() == p.appearance.sockets.get("hand_L"), "buckler hangs from the left-hand socket")
	var mi := p.buckler.get_node_or_null("BucklerMesh") as MeshInstance3D
	check(mi != null, "buckler mesh present")
	var aabb := mi.get_aabb()
	near(aabb.size.x, 0.332, 0.03, "buckler is ~32-33 cm across (MS I.33 size)")


func test_block_parry_unblockable_both_facings() -> void:
	var p: Player = level.player
	for kind in ["spearman", "corrado"]:
		for f in [1.0, -1.0]:
			var e := _enemy(kind, 1.6 * f)
			var tag := "%s facing %s" % [kind, "R" if f > 0 else "L"]
			# --- block: guard held well past the deflect window
			_reset(p, f)
			_guard(p, 0.6)
			var st0 := p.stamina
			var hp0 := p.hp
			check(not p.take_hit(1.0, e.u, e, false), "frontal hit blocked (%s)" % tag)
			eq(p.last_defense, "block", "block registered (%s)" % tag)
			check(p.stamina < st0, "block costs stamina (%s)" % tag)
			near(p.hp, hp0, 0.001, "light block takes no damage (%s)" % tag)
			# heavy blow chips through
			_reset(p, f)
			_guard(p, 0.6)
			p.take_hit(2.0, e.u, e, false)
			check(p.hp < p.max_hp and p.hp > p.max_hp - 2.0, "heavy blow chips a little through the buckler (%s)" % tag)
			# --- deflect: guard raised just before the hit; attacker staggers
			_reset(p, f)
			e.state = "attack"
			_guard(p, 0.10)
			check(not p.take_hit(1.0, e.u, e, false), "timed guard deflects (%s)" % tag)
			eq(p.last_defense, "parry", "deflect registered (%s)" % tag)
			eq(e.state, "stagger", "deflect staggers the attacker (%s)" % tag)
			Engine.time_scale = 1.0
			# just outside the window is a block, not a deflect
			_reset(p, f)
			e.state = "attack"
			_guard(p, Player.PARRY_WINDOW + 0.03)
			p.take_hit(1.0, e.u, e, false)
			eq(p.last_defense, "block", "late guard is a block, not a deflect (%s)" % tag)
			# --- unblockable goes through guard and deflect alike
			_reset(p, f)
			_guard(p, 0.05)
			var hp1 := p.hp
			check(p.take_hit(1.0, e.u, e, true), "unblockable hit lands through the guard (%s)" % tag)
			check(p.hp < hp1, "unblockable deals damage (%s)" % tag)
			eq(p.last_defense, "unblockable", "flagged unblockable (%s)" % tag)
			# --- from behind is not blocked
			_reset(p, f)
			_guard(p, 0.6)
			check(p.take_hit(1.0, p.u - 1.6 * f, e, false), "hit from behind is not blocked (%s)" % tag)
			e.queue_free()
			await frames(1)
	Engine.time_scale = 1.0


func test_corrado_overhead_is_unblockable_and_telegraphed() -> void:
	var p: Player = level.player
	var e := _enemy("corrado", 2.0)
	var found := false
	# 1295 redesign: the killing overhead is phase 1 (veteran); phase 2's is the desperate lunge
	for a in Enemy.attack_table("corrado", 1) + Enemy.attack_table("corrado", 2):
		if a.name in ["overhead", "desperate_lunge"]:
			found = true
			check(a.get("unblockable", false), "Corrado's overhead is flagged unblockable (dodge it)")
			check(float(a.windup) >= 0.7, "unblockable overhead has a long, readable wind-up (>=0.7 s)")
	check(found, "Corrado has an overhead")
	e.queue_free()


func test_guard_pose_raises_buckler_to_front_both_facings() -> void:
	var p: Player = level.player
	for f in [1.0, -1.0]:
		_reset(p, f)
		_guard(p, 0.5)
		for i in 40:
			p.state = "guard"
			p.st_t = 0.5
			await physics_frames(1)
		var fy: Vector3 = p.buckler.global_transform.basis.y.normalized()
		var off: Vector3 = p.buckler.global_position - p.center()
		check(fy.dot(p.world_dir()) > 0.8, "buckler face looks toward the enemy (facing %s): %.2f" % [f, fy.dot(p.world_dir())])
		check(off.dot(p.world_dir()) > 0.25, "buckler held out in front of the chest (facing %s): %.2f" % [f, off.dot(p.world_dir())])
		p._to_free()
