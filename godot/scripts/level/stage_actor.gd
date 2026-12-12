class_name StageActor
extends Node3D
## A staged (non-physics) character for the church drama: the existing cast models driven along the
## church rail with eased walks, smooth turns, blended clip changes and ground-true feet.
##   - position is always rail.pos(u, lat) at level.ground_at(u) (chancel step included) and FootIK
##     plants the soles on the real colliders, so nothing sinks or floats;
##   - walk_to() accelerates / decelerates and matches the Walk / Jog clip rate to ground speed, so feet
##     do not slide; turns are rate-limited (no snaps); every clip change blends (0.3-0.5 s).
## Props are placed through EnvAssets keys so the env kit can replace them without code changes.

const BLEND := 0.35
const WALK_CLIP_SPEED := 1.15   # m/s the UAL Walk clip covers at speed_scale 1 (stride-matched)
const JOG_CLIP_SPEED := 3.1

var level: Node
var model: CharacterModel
var who := ""
var u := 0.0
var lat := -0.6
var yaw := 0.0
var turn_rate := 5.0          # rad/s
var moving := false
var props: Dictionary = {}
var _lie_hold := false


static func spawn(lv: Node, path: String, name_: String, u0: float, lat0 := -0.6, yaw0 := 0.0, scl := 1.0) -> StageActor:
	var a := StageActor.new()
	a.level = lv
	a.who = name_
	a.name = "Stage_" + name_
	a.u = u0
	a.lat = lat0
	a.yaw = yaw0
	lv.add_child(a)
	a.model = CharacterModel.new()
	a.add_child(a.model)
	a.model.setup(path)
	a.model.scale = Vector3.ONE * scl
	var look := EliasLook.new()
	for mi in a.model.meshes:
		look._convert_materials(mi)
	look.free()
	preload("res://scripts/actors/style_figure.gd").outline(a.model, 0.012, Color("#130f18"))
	a.rotation.y = yaw0
	a._place()
	a.model.play("Idle", 0.0)
	return a


func _place() -> void:
	var p: Vector3 = level.rail.pos(clampf(u, 0.0, level.rail.length), lat)
	if u < 0.0:   # v0.6: west of the rail's start, on the way through the raked west portal
		p += level.rail.tangent(0.0) * u
	elif u > level.rail.length:   # v0.6b: east of the rail's end, to the sacristy door in the chancel wall
		p += level.rail.tangent(level.rail.length) * (u - level.rail.length)
	p.y = level.ground_at(clampf(u, 0.0, level.rail.length), lat, 0.0)
	global_position = p


## v0.6 west portal (ChurchEnds raked west front): its centre is at u=-1.58, lat=-2.48 and its
## axis runs (-0.75, -0.66) in (u, lat). Figures pass THROUGH it instead of into the corner.
const PORTAL_IN := Vector2(-0.62, -1.64)    # 1.3 m inside the door, on its axis
const PORTAL_OUT := Vector2(-2.6, -3.38)    # 1.4 m outside: hidden behind the west wall


func exit_west(speed := 1.1, run := false) -> void:
	await walk_to(PORTAL_IN.x, speed, run, PORTAL_IN.y)
	await walk_to(PORTAL_OUT.x, speed, run, PORTAL_OUT.y)
	visible = false


func enter_west(to_u: float, to_lat: float, speed := 1.0, run := false) -> void:
	u = PORTAL_OUT.x
	lat = PORTAL_OUT.y
	_place()
	visible = true
	await walk_to(PORTAL_IN.x, speed, run, PORTAL_IN.y)
	await walk_to(to_u, speed, run, to_lat)


func _process(delta: float) -> void:
	if level == null:
		return
	_place()
	rotation.y += clampf(wrapf(yaw - rotation.y, -PI, PI), -turn_rate * delta, turn_rate * delta)


# ------------------------------------------------------------------ facing

## yaw for a direction along the nave (+1 east / altar, -1 west / door), with `toward_cam` 0..1 of
## a three-quarter turn toward the camera so faces read side-on.
static func yaw_for(dir: float, toward_cam := 0.35) -> float:
	return atan2(dir, toward_cam)


func face(dir: float, toward_cam := 0.35) -> void:
	yaw = yaw_for(dir, toward_cam)


func face_u(target_u: float, toward_cam := 0.35) -> void:
	face(signf(target_u - u) if absf(target_u - u) > 0.01 else 1.0, toward_cam)


func face_actor(other: Node3D, toward_cam := 0.35) -> void:
	if other is StageActor:
		face_u((other as StageActor).u, toward_cam)
	elif other.get("u") != null:
		face_u(float(other.get("u")), toward_cam)


func face_wall() -> void:
	yaw = PI


func face_camera() -> void:
	yaw = 0.0


func turn_done(limit := 3.0) -> void:
	while absf(wrapf(yaw - rotation.y, -PI, PI)) > 0.05 and limit > 0.0:
		limit -= get_process_delta_time()
		await get_tree().process_frame


# ------------------------------------------------------------------ motion

func act(clip: String, blend := BLEND, speed := 1.0, restart := false) -> void:
	_lie_hold = false
	if model.has_clip(clip):
		model.play(clip, blend, speed, restart)


## Plays a clip once and waits for it (minus the blend-out), then blends back to `then`.
func act_once(clip: String, speed := 1.0, then := "Idle", blend := BLEND) -> void:
	if not model.has_clip(clip):
		await get_tree().create_timer(0.6, false).timeout
		return
	act(clip, blend, speed, true)
	var len := model.anim.get_animation(clip).length / maxf(speed, 0.05)
	await get_tree().create_timer(maxf(len - blend, 0.2), false).timeout
	if then != "":
		act(then, blend)


func walk_to(target_u: float, speed := 1.05, run := false, target_lat := INF) -> void:
	var dist := absf(target_u - u)
	if dist < 0.03:
		return
	moving = true
	var dir := signf(target_u - u)
	if target_lat != INF:
		# face along the real (u, lat) path, but never more than ~115 deg off the camera (no backs)
		face(dir, clampf((target_lat - lat) / maxf(dist, 0.01), -0.45, 0.6))
	else:
		face(dir, 0.25)
	await get_tree().create_timer(0.12, false).timeout
	var clip := "Jog_Fwd" if run else "Walk"
	var clip_speed := JOG_CLIP_SPEED if run else WALK_CLIP_SPEED
	var v := 0.0
	var lat0 := lat
	var u0 := u
	act(clip, 0.4, 0.3)
	var guard := dist / maxf(speed, 0.1) * 3.0 + 4.0   # never hang a cutscene on a stalled walk
	while absf(target_u - u) > 0.01 and guard > 0.0:
		var d := get_process_delta_time()
		guard -= d
		var left := absf(target_u - u)
		var want := speed * clampf(left / (0.55 if not run else 0.9), 0.25, 1.0)   # ease out over the last stride
		v = move_toward(v, want, (2.2 if not run else 5.0) * d)                    # ease in
		u += dir * minf(v * d, left)
		if target_lat != INF:
			lat = lerpf(lat0, target_lat, clampf(absf(u - u0) / maxf(dist, 0.01), 0.0, 1.0))
		model.anim.speed_scale = clampf(v / clip_speed, 0.25, 1.6)
		await get_tree().process_frame
	u = target_u
	moving = false
	act("Idle", 0.45)


## Walks across the nave's depth (toward / away from the wall: the west door is in the back wall).
func walk_lat(target_lat: float, speed := 1.0) -> void:
	var dist := absf(target_lat - lat)
	if dist < 0.03:
		return
	moving = true
	# v0.6: a three-quarter turn toward the side they last faced, never a flat back to the camera
	var sx := 1.0 if sin(yaw) >= 0.0 else -1.0
	yaw = atan2(sx * 1.0, -0.55) if target_lat < lat else atan2(sx * 0.6, 1.0)
	act("Walk", 0.4, 0.3)
	var v := 0.0
	var dir := signf(target_lat - lat)
	var guard := dist / maxf(speed, 0.1) * 3.0 + 4.0
	while absf(target_lat - lat) > 0.01 and guard > 0.0:
		var d := get_process_delta_time()
		guard -= d
		var left := absf(target_lat - lat)
		v = move_toward(v, speed * clampf(left / 0.55, 0.3, 1.0), 2.2 * d)
		lat += dir * minf(v * d, left)
		model.anim.speed_scale = clampf(v / WALK_CLIP_SPEED, 0.25, 1.6)
		await get_tree().process_frame
	lat = target_lat
	moving = false
	act("Idle", 0.45)


func kneel() -> void:
	act("Crouch_Idle", 0.5, 0.6)
	await get_tree().create_timer(0.45, false).timeout
	act("Fixing_Kneeling" if model.has_clip("Fixing_Kneeling") else "Crouch_Idle", 0.55, 0.35)


func rise() -> void:
	act("Crouch_Idle", 0.45, 0.8)
	await get_tree().create_timer(0.4, false).timeout
	act("Idle", 0.5)


## Falls and stays down (Death01 held on its last frame; no blood).
func fall(speed := 1.0) -> void:
	act("Death01", 0.18, speed, true)
	var len := model.anim.get_animation("Death01").length / speed if model.has_clip("Death01") else 1.0
	await get_tree().create_timer(len * 0.97, false).timeout
	if model.current == "Death01":
		model.anim.pause()
		_lie_hold = true


func lie_now() -> void:
	if model.has_clip("Death01"):
		model.hold("Death01", 0.99, 0.0)
		_lie_hold = true


func sit() -> void:
	act("Sitting_Idle", 0.5)


# ------------------------------------------------------------------ props

func hold_prop(key: String, builder: Callable, right := true) -> Node3D:
	var sock: BoneAttachment3D = model.hand_r if right else model.hand_l
	var parent: Node = sock if sock else model
	var x := Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), 0, 0)), Vector3(0, 0.06, 0.02))
	var p := EnvAssets.place(parent, key, x, builder)
	props[key] = p
	return p


func drop_prop(key: String) -> void:
	if props.has(key) and is_instance_valid(props[key]):
		(props[key] as Node).queue_free()
	props.erase(key)


static func _wood() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.24, 0.15)
	m.roughness = 0.9
	return m


## Pitch torch: ash shaft, tarred rag head bound with cord, a living ChurchFlame with embers and smoke.
static func build_torch(holder: Node3D) -> void:
	var shaft := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.022
	c.bottom_radius = 0.018
	c.height = 0.62
	c.radial_segments = 10
	shaft.mesh = c
	shaft.material_override = _wood()
	shaft.position = Vector3(0, 0.12, 0)
	holder.add_child(shaft)
	var head := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.042
	hc.bottom_radius = 0.034
	hc.height = 0.16
	hc.radial_segments = 10
	hc.rings = 3
	head.mesh = hc
	var tar := StandardMaterial3D.new()
	tar.albedo_color = Color(0.09, 0.07, 0.06)
	tar.roughness = 0.6
	tar.emission_enabled = true
	tar.emission = Color(0.9, 0.3, 0.05)
	tar.emission_energy_multiplier = 0.35
	head.material_override = tar
	head.position = Vector3(0, 0.48, 0)
	holder.add_child(head)
	for k in 3:
		var band := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.038
		tm.outer_radius = 0.046
		band.mesh = tm
		band.material_override = _wood()
		band.position = Vector3(0, 0.42 + k * 0.05, 0)
		holder.add_child(band)
	var f := ChurchFlame.make(holder, Vector3(0, 0.54, 0), "torch", 1.6, 6.0)
	f.top_level = true   # the flame stays upright whatever the hand does
	holder.set_meta("flame", f)
	holder.add_child(_follow(f, Vector3(0, 0.54, 0)))


## keeps a top_level node at a local offset of its holder without inheriting the hand's rotation
static func _follow(target: Node3D, local: Vector3) -> Node:
	var n := Node.new()
	n.set_script(preload("res://scripts/level/stage_follow.gd"))
	n.set("target", target)
	n.set("local", local)
	return n


## Mason's walling hammer: ash handle, iron head with a square face and a chisel peen.
static func build_hammer(holder: Node3D) -> void:
	var handle := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.016
	c.bottom_radius = 0.019
	c.height = 0.42
	handle.mesh = c
	handle.material_override = _wood()
	handle.position = Vector3(0, 0.12, 0)
	holder.add_child(handle)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.30, 0.29, 0.29)
	iron.metallic = 0.75
	iron.roughness = 0.5
	var head := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.17, 0.055, 0.055)
	head.mesh = b
	head.material_override = iron
	head.position = Vector3(0.02, 0.33, 0)
	holder.add_child(head)
	var peen := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.055, 0.07, 0.055)
	peen.mesh = pm
	peen.material_override = iron
	peen.position = Vector3(-0.095, 0.33, 0)
	peen.rotation_degrees = Vector3(0, 0, 90)
	holder.add_child(peen)


## Silver-gilt pyx (small round box with a conical lid and cross finial).
static func build_pyx(holder: Node3D) -> void:
	var gilt := StandardMaterial3D.new()
	gilt.albedo_color = Color(0.86, 0.68, 0.32)
	gilt.metallic = 0.9
	gilt.roughness = 0.3
	var body := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.045
	c.bottom_radius = 0.045
	c.height = 0.05
	body.mesh = c
	body.material_override = gilt
	body.position = Vector3(0, 0.04, 0.04)
	holder.add_child(body)
	var lid := MeshInstance3D.new()
	var l := CylinderMesh.new()
	l.top_radius = 0.004
	l.bottom_radius = 0.047
	l.height = 0.05
	lid.mesh = l
	lid.material_override = gilt
	lid.position = Vector3(0, 0.09, 0.04)
	holder.add_child(lid)


## Small processional cross (what Cecco took).
static func build_cross(holder: Node3D) -> void:
	var gilt := StandardMaterial3D.new()
	gilt.albedo_color = Color(0.78, 0.6, 0.3)
	gilt.metallic = 0.85
	gilt.roughness = 0.35
	for spec in [[Vector3(0.025, 0.42, 0.02), Vector3(0, 0.2, 0)], [Vector3(0.22, 0.025, 0.02), Vector3(0, 0.3, 0)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = spec[0]
		m.mesh = b
		m.material_override = gilt
		m.position = spec[1]
		holder.add_child(m)
