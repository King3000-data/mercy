extends TestCase
## helper #6: the 1295 gate boss (demo-progression "Boss placement"). The masked captain's blows
## are telegraphed (wind-up >= 0.55 s, the unblockable ride-down >= 0.7 s and flashes red), the
## ride-down throws Elias into the knockdown state and he gets up on his own, the captain cannot
## die at the gate (hp floor), the 1295 lane runs the captain encounter and keeps Corrado's full
## fight intact but parked for the 1300 mill.

var level: Node


func before_each() -> void:
	super.before_each()
	level = load("res://scenes/slice/slice_level.tscn").instantiate()
	get_tree().root.add_child(level)
	await frames(20)


func after_each() -> void:
	if is_instance_valid(level):
		level.queue_free()
	await frames(2)
	super.after_each()


func test_captain_blows_are_telegraphed() -> void:
	var t: Array = Enemy.attack_table("captain", 1)
	check(t.size() >= 3, "captain has a cut, a thrust and the ride-down")
	var has_kd := false
	for a in t:
		check(float(a.windup) >= 0.55, "%s wind-up >= 0.55 s" % a.name)
		check(float(a.recover) >= 0.7, "%s leaves a >= 0.7 s punish window" % a.name)
		if a.get("knockdown", false):
			has_kd = true
			check(a.get("unblockable", false), "the knockdown blow is the red-flash unblockable")
			check(float(a.windup) >= 0.7, "unblockable wind-up >= 0.7 s")
	check(has_kd, "one blow knocks Elias down")


func test_knockdown_and_get_up() -> void:
	var p: Player = level.player
	p.iframes = 0.0
	p._to_free()
	p.knock_down(p.u + 1.5)
	check(p.state == "down", "Elias is thrown down")
	check(p.iframes > 1.5, "no hits while he is on the ground")
	await physics_frames(200)
	check(p.state != "down", "he gets up on his own (state=%s)" % p.state)
	check(not p.dead, "a knockdown is not a death")


func test_captain_cannot_die_at_the_gate() -> void:
	var p: Player = level.player
	var e := Enemy.new()
	level.add_child(e)
	e.setup_enemy(level, "captain", p.u + 2.0, 0.0)
	e.set_physics_process(false)
	for i in 30:
		e.take_damage(5.0, -1.0, 0.0, true)
	check(e.hp >= 1.0, "hp floor holds (hp=%s)" % e.hp)
	check(e.state != "gone", "he is not killed (he is Ruffo, the A12 rematch)")
	check(e.get_node_or_null("Visual") != null or e.visual != null, "captain has a rigged visual")


func test_lane_runs_captain_and_parks_corrado() -> void:
	var cap := -1
	var cor := -1
	for i in level.ENCOUNTERS.size():
		if level.ENCOUNTERS[i].id == "captain":
			cap = i
		if level.ENCOUNTERS[i].id == "corrado":
			cor = i
	check(cap >= 0, "1295 gate encounter is the captain")
	check(cap >= 0 and level.ENCOUNTERS[cap].music == "boss_captain", "boss_captain cue")
	check(cor >= 0 and level.ENCOUNTERS[cor].get("mill", false), "Corrado's fight is kept, parked for the mill")


## helper #8: a mounted rider sits astride, feet in the stirrups, knees bent (not legs hanging
## straight down the horse's side to the ground); dismounting hands the legs back to the clip.
func test_rider_straddles_in_stirrups() -> void:
	var p: Player = level.player
	var m := Mount.spawn(level, p.u + 3.0, 0.0, 1.0)
	var r := CharacterModel.new()
	m.add_child(r)
	r.setup("res://assets/characters/elias/elias_modular.glb")
	m.mount(r)
	await frames(30)
	var sk: Skeleton3D = r.skel
	check(sk != null, "rider has a skeleton")
	if sk == null:
		return
	var sts: Array = [m.model.find_child("Stirrup_L", true, false), m.model.find_child("Stirrup_R", true, false)]
	check(sts[0] != null and sts[1] != null, "horse has stirrup sockets")
	if sts[0] == null or sts[1] == null:
		return
	var ground: float = m.global_position.y
	for side in ["l", "r"]:
		var t: Vector3 = sk.global_transform * sk.get_bone_global_pose(Retarget.find_bone(sk, "thigh_" + side)).origin
		var k: Vector3 = sk.global_transform * sk.get_bone_global_pose(Retarget.find_bone(sk, "calf_" + side)).origin
		var f: Vector3 = sk.global_transform * sk.get_bone_global_pose(Retarget.find_bone(sk, "foot_" + side)).origin
		var d := minf(f.distance_to(sts[0].global_position), f.distance_to(sts[1].global_position))
		check(d < 0.15, "%s foot in its stirrup (%.2f m off)" % [side, d])
		check(f.y - ground > 0.45, "%s foot well off the ground (%.2f m)" % [side, f.y - ground])
		var knee_deg := rad_to_deg((t - k).angle_to(f - k))
		check(knee_deg < 168.0, "%s knee bent (%.0f deg)" % [side, knee_deg])
	var feet_apart: float = (sk.global_transform * sk.get_bone_global_pose(Retarget.find_bone(sk, "foot_l")).origin).distance_to(
		sk.global_transform * sk.get_bone_global_pose(Retarget.find_bone(sk, "foot_r")).origin)
	check(feet_apart > 0.45, "legs straddle the barrel (feet %.2f m apart)" % feet_apart)
	m.dismount()
	await frames(3)
	var has_ik := false
	for c in sk.get_children():
		if c is RideIK and c.active:
			has_ik = true
	check(not has_ik, "dismount removes the ride IK")
	m.queue_free()
