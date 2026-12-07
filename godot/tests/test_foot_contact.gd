extends TestCase
## v0.2c foot contact gate (Jared: "the foot sinking through the floor glitch to be fully resolved").
## Every slice character (Elias, Tomas, Mira, Anselm, Remnant spearman/crossbow, Corrado, demon) is
## driven by the production Actor controller over flat ground, 15/25 deg slopes, a cross-slope,
## town stairs, cobbles and the real wall-walk geometry (style_fork: timber stair + wall top),
## in idle / walk / run / landing. Every sampled frame, each sole point is ray-tested against the
## collision that feet stand on: penetration must stay < 1.5 cm, and a foot the animation plants
## must not float > 2 cm. Pass `-- --feetlog` to print per-case numbers (also with IK disabled).

const PEN_MAX := 0.015
const FLOAT_MAX := 0.02
const FEET_MASK := 1 | 32


class FootWorld extends Node3D:
	var rail: Rail
	var u_min := 0.0
	var u_max := 30.0
	var env := Node3D.new()
	func _init() -> void:
		add_child(env)   # owned by the world, freed with it (no orphan per case)
	func ground_at(_u: float, _lat: float, _y: float) -> float:
		return 0.0
	func clamp_blockers(_u: float, next: float, _lat: float) -> float:
		return clampf(next, u_min, u_max)


func _body(parent: Node3D, xf: Transform3D, size: Vector3, layer := 1) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	body.add_child(c)
	parent.add_child(body)
	body.transform = xf


func _cobbles(parent: Node3D) -> void:
	# domed setts ~0.16 m, 0-2.5 cm crown, as one trimesh (what painted street relief would be)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 0.04
	var h := func(x: float, z: float) -> float:
		var cx := fposmod(x + (0.08 if int(floor(z / 0.16)) % 2 == 0 else 0.0), 0.16) / 0.16 - 0.5
		var cz := fposmod(z, 0.16) / 0.16 - 0.5
		var r := sqrt(cx * cx + cz * cz) * 2.0
		return maxf(0.0, 1.0 - r * r) * (0.015 + 0.01 * sin(x * 7.3 + z * 3.1))
	for i in int(34.0 / step):
		for j in int(3.0 / step):
			var x0 := -4.0 + i * step
			var z0 := -1.5 + j * step
			var q := [Vector3(x0, h.call(x0, z0), z0), Vector3(x0 + step, h.call(x0 + step, z0), z0),
				Vector3(x0 + step, h.call(x0 + step, z0 + step), z0 + step), Vector3(x0, h.call(x0, z0 + step), z0 + step)]
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])
	var mesh := st.commit()
	var body := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = mesh.create_trimesh_shape()
	body.add_child(c)
	parent.add_child(body)


func _terrain(world: FootWorld, kind: String) -> void:
	var line := PackedVector3Array([Vector3(-2, 0, 0), Vector3(28, 0, 0)])
	match kind:
		"flat":
			_body(world, Transform3D(Basis(), Vector3(12, -0.5, 0)), Vector3(40, 1, 6))
		"slope15", "slope25":
			var a := deg_to_rad(15.0 if kind == "slope15" else 25.0)
			_body(world, Transform3D(Basis(), Vector3(-6, -0.5, 0)), Vector3(12, 1, 6))
			var len := 20.0
			var b := Basis(Vector3.BACK, a)
			_body(world, Transform3D(b, Vector3(cos(a) * len * 0.5, sin(a) * len * 0.5, 0) + b * Vector3(0, -0.5, 0)), Vector3(len, 1, 6))
			line = PackedVector3Array([Vector3(-2, 0, 0), Vector3(cos(a) * 16.0, sin(a) * 16.0, 0)])
		"cross_slope":
			_body(world, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(14.0)), Vector3(12, -0.5, 0)), Vector3(40, 1, 8))
		"stairs":
			_body(world, Transform3D(Basis(), Vector3(-1, -0.5, 0)), Vector3(10, 1, 6))
			for k in 10:   # 0.17 m risers, 0.32 m treads, then a landing
				var top := 0.17 * (k + 1)
				var x0 := 4.0 + 0.32 * k
				_body(world, Transform3D(Basis(), Vector3(x0 + 3.0, top * 0.5, 0)), Vector3(6.0, top, 6))
			line = PackedVector3Array([Vector3(-2, 0, 0), Vector3(12, 1.7, 0)])
			# rail y only seeds spawn height; the capsule steps the real treads
		"cobbles":
			_cobbles(world)
	if kind == "wallwalk":
		var pts := PackedVector3Array()
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SliceLevel.LAYOUT))
		for p in d.main_lane.points:
			pts.append(Vector3(p[0], p[1], p[2]))
		world.rail = Rail.new(pts)
		var fork: Node3D = load("res://scripts/level/style_fork.gd").new()
		world.add_child(fork)
		fork.build(world)
		world.rail = fork.wall
		world.u_max = fork.wall.length - 0.5
		# ground around the stair foot (the street)
		var p0: Vector3 = world.rail.pos(0.0)
		_body(world, Transform3D(Basis(), p0 + Vector3(0, -0.5, 0)), Vector3(8, 1, 8))
		return
	world.rail = Rail.new(line)
	world.u_max = world.rail.length - 0.5


func _make(kind: String, actor: Actor) -> CharacterModel:
	var cm := CharacterModel.new()
	actor.add_child(cm)
	actor.visual = cm
	match kind:
		"elias":
			cm.setup("res://assets/characters/elias/elias_modular.glb")
			var ap := Appearance.new()
			actor.add_child(ap)
			ap.setup(cm)
		"tomas":
			cm.setup("res://assets/characters/tomas/tomas.glb", ["Idle", "Walk", "Jog_Fwd", "Jump", "Jump_Land"])
		"mira":
			cm.setup("res://assets/characters/mira/mira.glb", ["Idle", "Walk", "Jog_Fwd", "Jump", "Jump_Land"])
		"anselm":
			cm.setup("res://assets/characters/anselm/anselm.glb", ["Idle", "Walk", "Jog_Fwd", "Jump", "Jump_Land"])
		_:
			cm.setup("res://assets/characters/elias/elias_modular.glb")
			var k := "larva" if kind == "demon" else kind
			preload("res://scripts/actors/style_cast.gd").dress(cm, k)
			if kind == "corrado":
				cm.scale = Vector3.ONE * 1.08
			if kind == "demon":
				preload("res://scripts/actors/style_figure.gd").demon(cm, StandardMaterial3D.new())
	return cm


func _ground(space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 1.5, FEET_MASK)
	var hit := space.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else -INF


func _sample(cm: CharacterModel, actor: Actor, stats: Dictionary) -> void:
	if not actor.on_ground or cm.foot == null or cm.foot.weight < 0.99:
		return
	var space := actor.get_world_3d().direct_space_state
	if not cm.has_meta("final_soles"):
		return
	var fin: Dictionary = cm.get_meta("final_soles")
	for side in ["l", "r"]:
		var pts: PackedVector3Array = fin.get(side, PackedVector3Array())
		var pen := -INF
		var gap := INF
		for p in pts:
			var g := _ground(space, p)
			if g == -INF:
				continue
			pen = maxf(pen, g - p.y)
			gap = minf(gap, p.y - g)
		if pen > stats.pen:
			stats.pen = pen
			stats.pen_at = "u=%.2f y=%.3f %s info=%s" % [actor.u, actor.global_position.y, side, str(cm.foot.last.get(side, {}))]
		var info: Dictionary = cm.foot.last.get(side, {})
		if info.get("ok", false) and float(info.anim_h) < 0.02 and cm.foot.enabled_ik:
			if gap > stats.float:
				stats.float = gap
				stats.float_at = "u=%.2f y=%.3f %s pel=%.3f info=%s" % [actor.u, actor.global_position.y, side, cm.foot.pelvis_off, str(info)]
		stats.n += 1


func _run_case(kind: String, terrain: String, ik: bool, log_lines: Array) -> Dictionary:
	var world := FootWorld.new()
	add_child(world)
	_terrain(world, terrain)
	var actor := Actor.new()
	actor.level = world
	world.add_child(actor)
	var cm := _make(kind, actor)
	if cm.foot:
		cm.foot.enabled_ik = ik
		# measure the FINAL skinned pose (after every modifier), independent of FootIK's own bookkeeping
		cm.skel.skeleton_updated.connect(func():
			if cm.foot.ready_soles:
				cm.set_meta("final_soles", {"l": cm.foot.sole_points("l"), "r": cm.foot.sole_points("r")}))
	var out := {}
	var u0 := 1.0
	if terrain in ["slope15", "slope25", "stairs"]:
		u0 = 2.0
	for state in ["idle", "walk", "run", "land"]:
		var stats := {"pen": -INF, "float": -INF, "n": 0, "pen_at": "", "float_at": ""}
		actor.u = u0
		actor.lat = 0.0
		actor.lat_target = 0.0
		actor.vu = 0.0
		actor.y = world.rail.pos(u0).y + (0.9 if state == "land" else 0.05)
		actor.placed = false
		actor.on_ground = false
		match state:
			"idle":
				cm.play("Idle", 0.0)
			"walk":
				cm.play("Walk", 0.0)
			"run":
				cm.play("Jog_Fwd", 0.0)
			"land":
				cm.hold("Jump", 0.5, 0.0)
		var landed := false
		var frames := 150 if state != "idle" else 70
		for f in frames:
			if state == "walk":
				actor.vu = 1.6
			elif state == "run":
				actor.vu = 5.0
			var was := actor.on_ground
			actor.physics_step(1.0 / 60.0)
			if state == "land" and actor.on_ground and not was and not landed:
				landed = true
				cm.play("Jump_Land", 0.05, 1.0, true)
			await physics_frames(1)
			if f > 20 and (state != "land" or landed):
				_sample(cm, actor, stats)
			if state in ["walk", "run"] and actor.u >= world.u_max - 0.6:
				break
		out[state] = stats
		log_lines.append("FEET %-8s %-11s %-5s ik=%s pen=%.4f float=%.4f n=%d" % [kind, terrain, state, ik, stats.pen, stats.float, stats.n])
		if ik and (stats.pen >= PEN_MAX or stats.float >= FLOAT_MAX):
			log_lines.append("   worst pen: %s\n   worst float: %s" % [stats.pen_at, stats.float_at])
	world.free()
	return out


func test_feet_never_sink_or_float() -> void:
	FootIK.cull_enabled = false
	var verbose := "--feetlog" in OS.get_cmdline_user_args()
	var kinds := ["elias", "tomas", "mira", "anselm", "spearman", "crossbow", "corrado", "demon"]
	var terrains := ["flat", "slope15", "slope25", "cross_slope", "stairs", "cobbles", "wallwalk"]
	var only_k := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--feetkind="):
			only_k = a.substr(11)
		if a.begins_with("--feetterrain="):
			terrains = Array(a.substr(14).split(","))
	var lines: Array = []
	for k in kinds:
		if only_k != "" and k != only_k:
			continue
		for t in terrains:
			if "--feetraw" in OS.get_cmdline_user_args():
				await _run_case(k, t, false, lines)
			var r: Dictionary = await _run_case(k, t, true, lines)
			for state in r:
				var s: Dictionary = r[state]
				check(s.n > 0, "%s %s %s sampled grounded frames" % [k, t, state])
				check(s.pen < PEN_MAX, "%s %s %s sole penetration %.3f m < %.3f" % [k, t, state, s.pen, PEN_MAX])
				check(s.float < FLOAT_MAX, "%s %s %s planted-foot float %.3f m < %.3f" % [k, t, state, s.float, FLOAT_MAX])
	FootIK.cull_enabled = true
	if verbose:
		for l in lines:
			print(l)
