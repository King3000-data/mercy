extends Node
class_name JitterTrace
## v0.5 combat-jitter trace (Jared: "the fights ... show him acting jittery").
## Records every physics frame for Elias and each live enemy: facing, visual yaw, anim clip,
## anim position, state, rail u / velocity, world position; and every render frame the camera.
## Summarises what a viewer perceives as jitter:
##   facing_flips_close  facing reversals while the fighters are within 1.6 m (per second)
##   yaw_reversals       visual turn direction reversing with > 20 deg/frame swings
##   anim_pingpong       clip A -> B -> A within 0.25 s (state thrash)
##   anim_restarts       same clip jumping back to its start within 0.15 s of the last start
##   move_reversals      velocity sign reversing while > 0.6 m/s within 0.2 s (stutter-step)
##   max_step            largest per-physics-frame position delta (snaps / push-out pops)
##   cam_jerk            camera per-frame velocity changes > 0.6 m/s between frames
## Usage: add as a child anywhere, call begin(label) / end() -> Dictionary.  `csv` = path keeps
## a frame trace for inspection.

var level: Node
var label := ""
var active := false
var t := 0.0
var close_t := 0.0
var rows: Array = []
var csv_path := ""
var trk := {}   # actor id -> dict
var cam_prev := Vector3.ZERO
var cam_v_prev := Vector3.ZERO
var cam_n := 0
var m := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 1000  # after actors moved


func begin(lbl: String, lvl: Node, csv := "") -> void:
	level = lvl
	label = lbl
	csv_path = csv
	active = true
	t = 0.0
	close_t = 0.0
	rows.clear()
	trk.clear()
	cam_n = 0
	m = {"label": lbl, "frames": 0, "facing_flips": 0, "facing_flips_close": 0, "yaw_reversals": 0,
		"anim_changes": 0, "anim_pingpong": 0, "anim_restarts": 0, "move_reversals": 0,
		"max_step": 0.0, "max_step_who": "", "steps_over_25cm": 0, "cam_jerk": 0, "secs": 0.0,
		"close_secs": 0.0, "worst": {}}


func _bump_worst(who: String, key: String) -> void:
	var w: Dictionary = m.worst
	var k := "%s:%s" % [who, key]
	w[k] = int(w.get(k, 0)) + 1


func _actors() -> Array:
	var out: Array = []
	if level == null or not is_instance_valid(level):
		return out
	if level.player:
		out.append(level.player)
	for e in level.enemies:
		if is_instance_valid(e) and not e.dead:
			out.append(e)
	return out


func _physics_process(delta: float) -> void:
	if not active or level == null or not is_instance_valid(level):
		return
	if get_tree().paused:
		return
	t += delta
	m.frames += 1
	var p = level.player
	var close := false
	for e in level.enemies:
		if is_instance_valid(e) and not e.dead and absf(e.u - p.u) < 1.6 and e.state not in ["yield", "gone"]:
			close = true
	if close:
		close_t += delta
	_cam_step()
	for a in _actors():
		var id: int = a.get_instance_id()
		var who: String = "elias" if a == p else str(a.get("kind"))
		var anim: AnimationPlayer = a.visual.anim if a.visual else null
		var clip: String = str(a.visual.current) if a.visual else ""
		var apos: float = anim.current_animation_position if anim and anim.is_playing() else 0.0
		var yaw: float = a.visual.global_rotation.y if a.visual else 0.0
		var pos: Vector3 = a.global_position
		var s: Dictionary = trk.get(id, {})
		if s.is_empty():
			trk[id] = {"facing": a.facing, "clip": clip, "clip_t": t, "prev_clip": "", "prev_clip_t": -9.0,
				"apos": apos, "start_t": t, "yaw": yaw, "dyaw": 0.0, "pos": pos, "vu": a.vu, "rev_t": -9.0}
			continue
		# facing
		if a.facing != s.facing:
			m.facing_flips += 1
			if close:
				m.facing_flips_close += 1
				_bump_worst(who, "flip_close")
		s.facing = a.facing
		# yaw reversals (visible wobble)
		var dyaw: float = wrapf(yaw - s.yaw, -PI, PI)
		if absf(dyaw) > 0.02 and absf(s.dyaw) > 0.02 and signf(dyaw) != signf(s.dyaw) and maxf(absf(dyaw), absf(s.dyaw)) > 0.35:
			m.yaw_reversals += 1
			_bump_worst(who, "yaw_rev")
		s.dyaw = dyaw
		s.yaw = yaw
		# anim thrash
		if clip != s.clip:
			m.anim_changes += 1
			if clip == s.prev_clip and t - s.prev_clip_t < 0.25:
				m.anim_pingpong += 1
				_bump_worst(who, "pingpong %s<->%s" % [clip, s.clip])
			s.prev_clip = s.clip
			s.prev_clip_t = t
			s.clip = clip
			s.clip_t = t
			s.start_t = t
		elif anim and apos + 0.05 < s.apos and s.apos < anim.current_animation_length - 0.08:
			# jumped back without wrapping = restarted
			if t - s.start_t < 0.15:
				m.anim_restarts += 1
				_bump_worst(who, "restart %s" % clip)
			s.start_t = t
		s.apos = apos
		# stutter steps
		if absf(a.vu) > 0.6 and absf(s.vu) > 0.6 and signf(a.vu) != signf(s.vu):
			if t - s.rev_t < 0.2:
				m.move_reversals += 1
				_bump_worst(who, "move_rev")
			s.rev_t = t
		s.vu = a.vu
		var step: float = pos.distance_to(s.pos)
		if step > m.max_step:
			m.max_step = step
			m.max_step_who = who
		if step > 0.25:
			m.steps_over_25cm += 1
			_bump_worst(who, "snap")
		s.pos = pos
		if csv_path != "":
			rows.append("%.3f,%s,%s,%.1f,%.3f,%s,%.3f,%.3f,%.3f,%.3f,%d" % [t, who, a.state, a.facing, yaw, clip, apos, a.u, a.vu, step, 1 if close else 0])


func _cam_step() -> void:
	# sampled per physics tick: with physics interpolation the camera transform only changes on
	# ticks (the renderer interpolates), so per-render-frame sampling would alias
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	# per-frame displacement change (2nd difference), independent of time_scale / hitstop
	var d := cp - cam_prev
	if cam_n > 2 and (d - cam_v_prev).length() > 0.08:
		m.cam_jerk += 1
		_bump_worst("camera", "jerk %.2f d=%s camu=%.2f pu=%.2f lat=%.2f cy=%.2f st=%s" % [(d - cam_v_prev).length(), (d - cam_v_prev).snapped(Vector3(0.01,0.01,0.01)), level.cam_u, level.player.u, level.player.lat, level.cam_y, level.player.state])
	cam_v_prev = d
	cam_prev = cp
	cam_n += 1


func end() -> Dictionary:
	active = false
	m.secs = snappedf(t, 0.01)
	m.close_secs = snappedf(close_t, 0.01)
	m.flips_close_per_s = snappedf(m.facing_flips_close / maxf(close_t, 0.5), 0.01)
	m.max_step = snappedf(m.max_step, 0.001)
	if csv_path != "" and rows.size() > 0:
		var f := FileAccess.open(csv_path, FileAccess.WRITE)
		if f:
			f.store_line("t,who,state,facing,yaw,clip,apos,u,vu,step,close")
			for r in rows:
				f.store_line(r)
	return m
