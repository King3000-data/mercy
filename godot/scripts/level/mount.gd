class_name Mount
extends Node3D
## helper #7: a war horse on the rail (Quaternius "Horse", CC0, restyled in Blender: painted coat,
## dark caparison with spring-bone hem chains, period saddle, bridle and reins; 1.6 m at the
## withers). Native rig clips: Idle / Walk / Gallop / Gallop_Jump / Idle_HitReact_*.
##
## A rider is any CharacterModel: mount(model) seats its pelvis on the "Seat" socket each frame
## (riding clips through the model's alias map, foot IK off). carry(model) drapes a second model
## over the withers on the "Bow" socket (Mira, readable from the camera side).
## Movement: drive `u`/`facing` from outside (follow an Enemy) or call ride_to(u, speed).

const GLB := "res://assets/characters/beasts/horse.glb"
const GREY_TEX := "res://assets/characters/beasts/horse_grey_paint.png"
const RIDE_ALIAS := {"Idle": "Ride_Idle", "Sword_Idle": "Ride_Idle", "Walk": "Ride_Idle", "Jog_Fwd": "Ride_Idle",
	"Sprint": "Ride_Idle", "Hit_Chest": "Ride_Idle", "Hit_Head": "Ride_Idle", "Crouch_Idle": "Ride_Idle",
	"Sword_Attack": "Ride_Charge", "Punch_Jab": "Ride_Charge", "Punch_Cross": "Ride_Charge"}

var level: Node
var model: CharacterModel
var u := 0.0
var lat := 0.0
var facing := 1.0
var follow: Node = null          # an Actor whose u / facing this horse copies (the rider's body)
var target_u := NAN
var ride_speed := 0.0
var speed := 0.0                 # measured |du/dt|, picks the gait
var rider: CharacterModel = null
var carried: CharacterModel = null
var seat: Node3D
var bow: Node3D
var _last_u := 0.0
var _yaw := 0.0
var _hold_clip := ""
var _dbg := 0


static func spawn(lv: Node, at_u: float, at_lat: float, face: float, grey := false) -> Mount:
	var m := Mount.new()
	m.level = lv
	m.u = at_u
	m.lat = at_lat
	m.facing = face
	m._last_u = at_u
	m.name = "Mount_grey" if grey else "Mount"
	lv.add_child(m)
	m.model = CharacterModel.new()
	m.add_child(m.model)
	m.model.setup_native(GLB, {})
	for mi in m.model.meshes:
		if grey and String(mi.name).begins_with("Horse"):
			var tex: Texture2D = load(GREY_TEX)
			for si in mi.mesh.get_surface_count():
				var sm := mi.mesh.surface_get_material(si) as StandardMaterial3D
				if sm and tex:
					sm = sm.duplicate()
					sm.albedo_texture = tex
					mi.set_surface_override_material(si, sm)
	var look := EliasLook.new()
	for mi in m.model.meshes:
		look._convert_materials(mi)
	look.free()
	preload("res://scripts/actors/style_figure.gd").outline(m.model, 0.012, Color("#2a2630"))
	m.seat = m.model.find_child("Seat", true, false)
	m.bow = m.model.find_child("Bow", true, false)
	m._yaw = m._want_yaw()
	m._place()
	return m


## Seat a rider (a CharacterModel, usually an Enemy's visual): riding clips, no foot IK.
func mount(r: CharacterModel) -> void:
	rider = r
	r.alias = RIDE_ALIAS
	if r.foot:
		r.foot.enabled_ik = false
	r.current = ""
	r.play("Ride_Idle", 0.25)
	if r.skel:
		# the drawn-look contrapposto treats "Ride_Idle" as an idle and swings the thighs inward
		for c in r.skel.get_children():
			if c is DrawnPose:
				c.active = false
		# legs straddle the barrel, feet in the stirrups (last modifier: after clip, layer, foot IK)
		var st_l := model.find_child("Stirrup_L", true, false) as Node3D
		var st_r := model.find_child("Stirrup_R", true, false) as Node3D
		if st_l and st_r:
			var ik := RideIK.new()
			ik.name = "RideIK"
			r.skel.add_child(ik)
			ik.setup(r.skel, st_l, st_r, model)


func dismount() -> void:
	if rider == null:
		return
	rider.alias = {}
	if rider.foot:
		rider.foot.enabled_ik = true
	if rider.skel:
		for c in rider.skel.get_children():
			if c is DrawnPose:
				c.active = true
			elif c is RideIK:
				c.queue_free()
				c.active = false
	rider.current = ""
	rider = null


## Drape a model over the withers (Mira): Carried_Over loop, faced to the camera side.
func carry(c: CharacterModel) -> void:
	carried = c
	if c.foot:
		c.foot.enabled_ik = false
	c.play("Carried_Over", 0.1)


func ride_to(to_u: float, spd: float) -> void:
	target_u = to_u
	ride_speed = spd


func arrived() -> bool:
	return is_nan(target_u)


func _want_yaw() -> float:
	var dir: Vector3 = level.rail.tangent(clampf(u, 0.0, level.rail.length)) * facing
	return atan2(dir.x, dir.z)


func _place() -> void:
	var cu := clampf(u, 0.0, level.rail.length)
	var p: Vector3 = level.rail.pos(cu, lat)
	if u > level.rail.length:
		p += level.rail.tangent(level.rail.length) * (u - level.rail.length)
	elif u < 0.0:
		p += level.rail.tangent(0.0) * u
	p.y = level.ground_at(cu, lat, 100.0)
	global_position = p


func _process(delta: float) -> void:
	if level == null or not is_instance_valid(level):
		return
	if follow and is_instance_valid(follow):
		u = follow.u
		lat = follow.lat
		if absf(follow.vu) > 0.3 or follow.get("state") in ["windup", "approach", "recover"]:
			facing = follow.facing
	elif not is_nan(target_u):
		var d := target_u - u
		if absf(d) < 0.05:
			target_u = NAN
		else:
			facing = signf(d)
			u = move_toward(u, target_u, ride_speed * delta)
	if delta > 0.0:
		speed = lerpf(speed, absf(u - _last_u) / delta, 0.15)
	_last_u = u
	_place()
	# a horse wheels: it turns at a readable rate, never snaps
	var want := _want_yaw()
	_yaw += clampf(wrapf(want - _yaw, -PI, PI), -4.0 * delta, 4.0 * delta)
	model.rotation.y = _yaw
	if _hold_clip == "":
		var turning := absf(wrapf(want - _yaw, -PI, PI)) > 0.3
		if speed > 4.2:
			model.play("Gallop", 0.25, clampf(speed / 9.0, 0.7, 1.3))
		elif speed > 0.35 or turning:
			model.play("Walk", 0.25, clampf(maxf(speed, 1.2) / 1.7, 0.6, 1.9))
		else:
			model.play("Idle", 0.3)
	if rider and is_instance_valid(rider):
		_seat_on(rider, seat, 0.0)
		rider.rotation.y = lerp_angle(rider.rotation.y, _yaw - rider.get_parent().global_rotation.y, 0.5)
	_dbg += 1
	if OS.has_feature("mount_debug") and _dbg % 90 == 1:
		var pel := Vector3.INF
		if rider and is_instance_valid(rider) and rider.skel:
			var bi := Retarget.find_bone(rider.skel, "pelvis")
			if bi >= 0:
				pel = rider.skel.global_transform * rider.skel.get_bone_global_pose(bi).origin
		print("MOUNTDBG ", name, " u=", snappedf(u, 0.1), " pos=", global_position.snapped(Vector3.ONE * 0.01), " vis=", is_visible_in_tree(), " clip=", model.current,
			" seat=", seat.global_position.snapped(Vector3.ONE * 0.01) if seat else Vector3.INF, " rider=", rider.current if rider and is_instance_valid(rider) else "-",
			" pel=", pel.snapped(Vector3.ONE * 0.01), " carried=", carried.current if carried and is_instance_valid(carried) else "-")
	if carried and is_instance_valid(carried) and bow:
		var side: Vector3 = level.rail.side(clampf(u, 0.0, level.rail.length)) if level.rail.has_method("side") else Vector3.BACK
		carried.global_rotation = Vector3(0.0, atan2(side.x, side.z), 0.0)
		_seat_on(carried, bow, 0.08)


## Move the model so its pelvis sits on the socket (iterative: the clip moves the pelvis slightly).
func _seat_on(m: CharacterModel, sock: Node3D, lift: float) -> void:
	if m.skel == null or sock == null:
		return
	var pi := Retarget.find_bone(m.skel, "pelvis")
	if pi < 0:
		return
	var pel: Vector3 = m.skel.global_transform * m.skel.get_bone_global_pose(pi).origin
	m.global_position += sock.global_position + Vector3.UP * lift - pel
