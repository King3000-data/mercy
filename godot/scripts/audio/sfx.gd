class_name SfxManager
extends Node
## MERCY dynamic sound-effects runtime. Intended as the autoload "Sfx"
## (project.godot: Sfx="*res://scripts/audio/sfx.gd"); until it is registered,
## SfxManager.get_instance() creates one on demand.
##
## Plays EVENTS (res://assets/audio/sfx/events/**/*.tres, see SfxEvent), never raw files:
##   Sfx.play("hit.sword", {"material": "mail", "intensity": "heavy", "position": p, "hitstop": 0.08})
##   Sfx.footstep(ground, pos, "run", armour)    Sfx.land(ground, fall_speed, pos)
##   Sfx.hit(weapon, target_material, intensity, pos, hitstop)    Sfx.swing(weight, pos)
##   Sfx.set_space("church")    Sfx.dialogue(true/false)    Sfx.stop(handle, fade)
## Options: material, intensity, position (Vector3), node (Node3D to follow), volume_db, pitch,
##          hitstop (s; tail layers fire when it ends), delay (s), armour.
## Features: variation pools without immediate repeats, pitch/volume jitter, per-material
## resolution with fallbacks, intensity layers, hit-stop-synced tails, per-event voice limits +
## global stealing by priority, 3D distance attenuation + ray occlusion, reverb per space,
## music ducking under big hits and dialogue.

signal played(request: String, resolved: String)

const EVENTS_DIR := "res://assets/audio/sfx/events"
const MAX_VOICES := 48
const OCCLUSION_INTERVAL := 0.1
const OCCLUSION_RAYS_PER_FRAME := 8
const OCCLUDED_CUTOFF_HZ := 1100.0
const OCCLUDED_DB := -7.0
## Reverb presets per space (AudioEffectReverb on the World bus). Tuned by ear in the lab.
const SPACES := {
	"church": {"room_size": 0.92, "damping": 0.32, "spread": 1.0, "wet": 0.34, "dry": 1.0, "predelay_msec": 45.0, "predelay_feedback": 0.35, "hipass": 0.06},
	"street": {"room_size": 0.48, "damping": 0.55, "spread": 0.8, "wet": 0.15, "dry": 1.0, "predelay_msec": 18.0, "predelay_feedback": 0.25, "hipass": 0.1},
	"road": {"room_size": 0.22, "damping": 0.75, "spread": 0.6, "wet": 0.06, "dry": 1.0, "predelay_msec": 8.0, "predelay_feedback": 0.1, "hipass": 0.15},
	"forest": {"room_size": 0.38, "damping": 0.85, "spread": 1.0, "wet": 0.11, "dry": 1.0, "predelay_msec": 24.0, "predelay_feedback": 0.2, "hipass": 0.12},
	"house": {"room_size": 0.3, "damping": 0.6, "spread": 0.5, "wet": 0.12, "dry": 1.0, "predelay_msec": 6.0, "predelay_feedback": 0.15, "hipass": 0.08},
	"crypt": {"room_size": 0.75, "damping": 0.4, "spread": 1.0, "wet": 0.28, "dry": 1.0, "predelay_msec": 30.0, "predelay_feedback": 0.3, "hipass": 0.05},
}
const INTENSITIES := ["light", "heavy", "critical", "parry", "execute"]
## Fall speed (m/s, positive down) thresholds for landing weight.
const LAND_HEAVY := 9.0
const LAND_CRITICAL := 15.0

static var _singleton: SfxManager = null

var events: Dictionary = {} # StringName -> SfxEvent
var space := "road"
## Occlusion rays start here (e.g. the player); default = the active Camera3D.
var listener_node: Node3D = null
var occlusion_mask := 1
var enabled := true
var verbose := false
## Last resolved id per request, for the lab/tests.
var last_resolved := ""

var _rng := RandomNumberGenerator.new()
var _recent: Dictionary = {} # id -> Array[int] last picks
var _last_play_ms: Dictionary = {} # id -> msec
var _voices: Array = [] # Array[Dictionary]
var _pool2d: Array = []
var _pool3d: Array = []
var _duck_amount := 0.0
var _duck_until := 0
var _dialogue := false
var _duck_level := 1.0
var _occl_t := 0.0
var _occl_cursor := 0
var _warned: Dictionary = {}
var _reverb: AudioEffectReverb = null
var _space_tween: Tween = null


static func get_instance() -> SfxManager:
	if is_instance_valid(_singleton):
		return _singleton
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var existing := tree.root.get_node_or_null("Sfx")
	if existing is SfxManager:
		return existing
	var m := SfxManager.new()
	m.name = "Sfx"
	tree.root.add_child.call_deferred(m)
	m._setup() # usable for resolution at once; playback starts when it enters the tree
	return m


func _enter_tree() -> void:
	if not is_instance_valid(_singleton):
		_singleton = self


func _exit_tree() -> void:
	if _singleton == self:
		_singleton = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup()


var _is_setup := false

func _setup() -> void:
	if _is_setup:
		return
	_is_setup = true
	_rng.randomize()
	_ensure_buses()
	load_events()
	set_space(space, 0.0)


# ---------------------------------------------------------------- buses

static func _bus(name: String, send: String) -> int:
	var i := AudioServer.get_bus_index(name)
	if i == -1:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
	AudioServer.set_bus_send(i, send)
	return i


static func _has_effect(bus: int, cls: String) -> int:
	for e in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, e).get_class() == cls:
			return e
	return -1


func _ensure_buses() -> void:
	var sfx := _bus("SFX", "Master")
	if _has_effect(sfx, "AudioEffectHardLimiter") == -1:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		lim.pre_gain_db = 0.0
		AudioServer.add_bus_effect(sfx, lim)
	var world := _bus("World", "SFX")
	var ri := _has_effect(world, "AudioEffectReverb")
	if ri == -1:
		_reverb = AudioEffectReverb.new()
		AudioServer.add_bus_effect(world, _reverb, 0)
	else:
		_reverb = AudioServer.get_bus_effect(world, ri)
	_bus("Voice", "World")
	_bus("UI", "SFX")
	if AudioServer.get_bus_index("Ambience") == -1:
		_bus("Ambience", "Master")


## Smoothly moves the World reverb to a space preset ("church", "street", "road", "forest", "house", "crypt").
func set_space(name: String, fade := 1.2) -> void:
	if not SPACES.has(name):
		push_warning("Sfx: unknown space %s" % name)
		return
	space = name
	if _reverb == null:
		return
	var p: Dictionary = SPACES[name]
	if _space_tween and _space_tween.is_valid():
		_space_tween.kill()
	if fade <= 0.0 or not is_inside_tree():
		for k in p:
			_reverb.set(k, p[k])
		return
	_space_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	for k in p:
		_space_tween.tween_property(_reverb, k, p[k], fade)


func reverb_effect() -> AudioEffectReverb:
	return _reverb


# ---------------------------------------------------------------- events

func load_events(dir := EVENTS_DIR) -> int:
	events.clear()
	_scan(dir)
	return events.size()


func _scan(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		var name := f.trim_suffix(".remap")
		if name.ends_with(".tres") or name.ends_with(".res"):
			var ev = load(dir + "/" + name)
			if ev is SfxEvent and ev.id != &"":
				if events.has(ev.id):
					push_warning("Sfx: duplicate event id %s (%s)" % [ev.id, name])
				events[ev.id] = ev
				if ev.loop:
					for s in ev.streams:
						if s is AudioStreamOggVorbis:
							s.loop = true
						elif s is AudioStreamWAV:
							s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	for d in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + d)


func add_event(ev: SfxEvent) -> void:
	events[ev.id] = ev


func has_event(id: String) -> bool:
	return events.has(StringName(id))


## Most specific existing event for a request, or null.
func resolve(id: String, material := "", intensity := "") -> SfxEvent:
	for c in SfxSurface.candidates(id, material, intensity):
		var ev: SfxEvent = events.get(StringName(c))
		if ev != null:
			return ev
	return null


# ---------------------------------------------------------------- playback

## Plays an event. Returns the voice node (AudioStreamPlayer/3D) or null if nothing played.
func play(id: String, opts: Dictionary = {}) -> Node:
	if not enabled:
		return null
	if not _is_setup:
		_setup()
	var material: String = str(opts.get("material", ""))
	var intensity: String = str(opts.get("intensity", ""))
	var ev := resolve(id, material, intensity)
	if ev == null:
		if not _warned.has(id):
			_warned[id] = true
			push_warning("Sfx: no event for '%s' (material=%s intensity=%s)" % [id, material, intensity])
		return null
	last_resolved = String(ev.id)
	var d := float(opts.get("delay", 0.0)) + ev.delay
	if d > 0.0 and is_inside_tree():
		var o := opts.duplicate()
		o.erase("delay")
		get_tree().create_timer(d, true, false, true).timeout.connect(_play_event.bind(ev, o, id, true))
		return null
	return _play_event(ev, opts, id, false)


func _play_event(ev: SfxEvent, opts: Dictionary, request: String, delayed: bool) -> Node:
	var now := Time.get_ticks_msec()
	if ev.cooldown > 0.0 and now - int(_last_play_ms.get(ev.id, -100000)) < int(ev.cooldown * 1000.0):
		return null
	if ev.streams.is_empty():
		return null
	# per-event voice limit
	var mine: Array = _voices.filter(func(v): return v.ev == ev)
	if mine.size() >= ev.max_voices:
		if ev.steal == SfxEvent.Steal.NONE:
			return null
		var victim: Dictionary = mine[0]
		if ev.steal == SfxEvent.Steal.QUIETEST:
			for v in mine:
				if v.base_db < victim.base_db:
					victim = v
		_release(victim)
	# global limit: steal the oldest voice of lower-or-equal priority
	if _voices.size() >= MAX_VOICES:
		var victim2 = null
		for v in _voices:
			if v.ev.priority <= ev.priority and not v.ev.loop:
				victim2 = v
				break
		if victim2 == null:
			return null
		_release(victim2)
	_last_play_ms[ev.id] = now

	var stream := _pick(ev)
	var pos = opts.get("position", null)
	var follow = opts.get("node", null)
	var spatial: bool = ev.spatial and (pos is Vector3 or follow is Node3D)
	var p: Node = _take_player(spatial)
	var intensity: String = str(opts.get("intensity", ""))
	var vol := ev.volume_db + _rng.randf_range(-ev.volume_jitter_db, ev.volume_jitter_db) * 0.5
	vol += float(ev.intensity_volume_db.get(intensity, 0.0)) + float(opts.get("volume_db", 0.0))
	var pitch := _rng.randf_range(ev.pitch_min, ev.pitch_max) * float(opts.get("pitch", 1.0))
	p.stream = stream
	p.bus = ev.bus if AudioServer.get_bus_index(ev.bus) != -1 else &"SFX"
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	if spatial:
		var p3 := p as AudioStreamPlayer3D
		p3.max_distance = ev.max_distance
		p3.unit_size = ev.unit_size
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p3.attenuation_filter_cutoff_hz = 20500.0
		p3.attenuation_filter_db = -6.0
		p3.panning_strength = 0.8
		p3.volume_db = vol
		if p3.is_inside_tree():
			p3.global_position = (follow as Node3D).global_position if follow is Node3D else pos
		else:
			p3.position = (follow as Node3D).global_position if follow is Node3D else pos
	else:
		p.volume_db = vol
	var voice := {"p": p, "ev": ev, "t": now, "base_db": vol, "follow": follow if follow is Node3D else null, "occl": 0.0, "spatial": spatial}
	_voices.append(voice)
	if p.is_inside_tree():
		p.play()
	if verbose:
		print("Sfx %s -> %s (%s)" % [request, ev.id, stream.resource_path.get_file() if stream else "?"])
	played.emit(request, String(ev.id))

	# layers (same options, never recursing more than 3 deep)
	var depth := int(opts.get("_depth", 0))
	if depth < 3:
		var o := opts.duplicate()
		o["_depth"] = depth + 1
		o.erase("delay")
		o.erase("hitstop")
		for l in ev.layers:
			play(l, o)
		if intensity != "" and ev.intensity_layers.has(intensity):
			for l in ev.intensity_layers[intensity]:
				play(l, o)
		if not ev.tail_layers.is_empty():
			var hs := float(opts.get("hitstop", _game_hitstop_left()))
			if hs > 0.0 and is_inside_tree():
				for l in ev.tail_layers:
					get_tree().create_timer(hs, true, false, true).timeout.connect(play.bind(String(l), o))
			else:
				for l in ev.tail_layers:
					play(l, o)
	if ev.duck_music > 0.0:
		duck(ev.duck_music, ev.duck_time)
	return p


func _game_hitstop_left() -> float:
	var g := get_node_or_null("/root/Game")
	if g != null and "_hitstop_left" in g:
		return maxf(float(g._hitstop_left), 0.0)
	return 0.0


## Random variation, never the same as last time (and not the one before when the pool has 4+).
func _pick(ev: SfxEvent) -> AudioStream:
	var n := ev.streams.size()
	if n == 1:
		return ev.streams[0]
	var recent: Array = _recent.get(ev.id, [])
	var avoid := 0
	if ev.no_repeat:
		avoid = 2 if n >= 4 else 1
	var choices: Array = []
	for i in n:
		if not recent.slice(maxi(recent.size() - avoid, 0)).has(i):
			choices.append(i)
	if choices.is_empty():
		choices = range(n)
	var idx: int = choices[_rng.randi() % choices.size()]
	recent.append(idx)
	if recent.size() > 4:
		recent.pop_front()
	_recent[ev.id] = recent
	return ev.streams[idx]


func _take_player(spatial: bool) -> Node:
	var pool := _pool3d if spatial else _pool2d
	while not pool.is_empty():
		var p = pool.pop_back()
		if is_instance_valid(p):
			return p
	var np: Node = AudioStreamPlayer3D.new() if spatial else AudioStreamPlayer.new()
	np.finished.connect(_on_finished.bind(np))
	add_child(np)
	return np


func _on_finished(p: Node) -> void:
	for v in _voices:
		if v.p == p:
			_release(v)
			return


func _release(v: Dictionary) -> void:
	_voices.erase(v)
	var p: Node = v.p
	if not is_instance_valid(p):
		return
	if p.playing:
		p.stop()
	p.stream = null
	(_pool3d if p is AudioStreamPlayer3D else _pool2d).append(p)


## Fades out and stops a voice returned by play() (loops, long ambiences).
func stop(handle: Node, fade := 0.4) -> void:
	if not is_instance_valid(handle):
		return
	for v in _voices:
		if v.p == handle:
			if fade <= 0.0 or not is_inside_tree():
				_release(v)
			else:
				v["fading"] = true
				var tw := create_tween()
				tw.tween_property(handle, "volume_db", -60.0, fade)
				tw.tween_callback(func(): if _voices.has(v): _release(v))
			return


func stop_all(category := "") -> void:
	for v in _voices.duplicate():
		if category == "" or v.ev.category == category:
			_release(v)


func active_voices(id := "") -> int:
	if id == "":
		return _voices.size()
	return _voices.filter(func(v): return String(v.ev.id) == id).size()


func is_occluded(handle: Node) -> float:
	for v in _voices:
		if v.p == handle:
			return v.occl
	return 0.0


# ---------------------------------------------------------------- mix

## Dips the music (and nothing else) by `amount` (0..1) for `hold` seconds, then releases.
func duck(amount: float, hold := 0.35) -> void:
	var until := Time.get_ticks_msec() + int(hold * 1000.0)
	if amount >= _duck_amount or until > _duck_until:
		_duck_amount = maxf(amount, _duck_amount if Time.get_ticks_msec() < _duck_until else 0.0)
		_duck_until = maxi(until, _duck_until)


## Hold the music down while dialogue plays.
func dialogue(on: bool) -> void:
	_dialogue = on


func duck_level() -> float:
	return _duck_level


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	var target := 1.0
	if now < _duck_until:
		target = 1.0 - _duck_amount * 0.6
	else:
		_duck_amount = 0.0
	if _dialogue:
		target = minf(target, 0.5)
	var rate := 14.0 if target < _duck_level else 1.6 # fast attack, slow release
	_duck_level = move_toward(_duck_level, target, rate * delta)
	var music := get_node_or_null("/root/Music")
	if music != null and "duck" in music:
		music.duck = _duck_level
	# follow moving sources
	for v in _voices:
		if v.spatial and is_instance_valid(v.follow) and is_instance_valid(v.p):
			v.p.global_position = v.follow.global_position
	_occl_t += delta
	if _occl_t >= OCCLUSION_INTERVAL:
		_occl_t = 0.0
		_update_occlusion()
	for v in _voices:
		if v.spatial and v.ev.occlusion and not v.get("fading", false) and is_instance_valid(v.p):
			var goal: float = v.get("occl_goal", 0.0)
			v.occl = move_toward(v.occl, goal, delta * 4.0)
			v.p.attenuation_filter_cutoff_hz = lerpf(20500.0, OCCLUDED_CUTOFF_HZ, v.occl)
			v.p.volume_db = v.base_db + OCCLUDED_DB * v.occl


func listener_position() -> Variant:
	if is_instance_valid(listener_node):
		return listener_node.global_position
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	return cam.global_position if cam else null


func _update_occlusion() -> void:
	var lp = listener_position()
	if lp == null or _voices.is_empty():
		return
	var world := get_viewport().world_3d if get_viewport() else null
	if world == null:
		return
	var space_state := world.direct_space_state
	var n := _voices.size()
	var rays := 0
	for k in n:
		if rays >= OCCLUSION_RAYS_PER_FRAME:
			break
		_occl_cursor = (_occl_cursor + 1) % n
		var v: Dictionary = _voices[_occl_cursor]
		if not v.spatial or not v.ev.occlusion or not is_instance_valid(v.p):
			continue
		rays += 1
		var src: Vector3 = v.p.global_position
		var q := PhysicsRayQueryParameters3D.create(lp, src, occlusion_mask)
		var hit := space_state.intersect_ray(q)
		var blocked := not hit.is_empty() and (hit.position as Vector3).distance_to(src) > 0.75
		v["occl_goal"] = 1.0 if blocked else 0.0


# ---------------------------------------------------------------- gameplay helpers

## gait: walk | run | sneak. armour: none | cloth | gambeson | mail | plate (adds jingle/creak layer).
func footstep(ground: String, pos: Vector3, gait := "walk", armour := "none") -> Node:
	var o := {"material": ground, "position": pos}
	if gait == "sneak":
		o["volume_db"] = -7.0
	var p := play("foot.%s" % ("run" if gait == "run" else "walk"), o)
	if armour in ["mail", "plate", "gambeson"]:
		play("move.armour.%s" % armour, {"position": pos, "volume_db": -3.0 if gait != "run" else 0.0})
	return p


## fall_speed in m/s (positive = downward). Picks light / heavy / critical landing.
func land(ground: String, fall_speed: float, pos: Vector3, armour := "none") -> Node:
	var inten := "light"
	if fall_speed >= LAND_CRITICAL:
		inten = "critical"
	elif fall_speed >= LAND_HEAVY:
		inten = "heavy"
	var p := play("land", {"material": ground, "intensity": inten, "position": pos})
	if armour in ["mail", "plate"]:
		play("move.armour.%s" % armour, {"position": pos, "volume_db": 2.0 if inten != "light" else -2.0})
	return p


static func land_intensity(fall_speed: float) -> String:
	if fall_speed >= LAND_CRITICAL:
		return "critical"
	return "heavy" if fall_speed >= LAND_HEAVY else "light"


## weapon: sword | staff | club | axe | spear | falchion | claw | bolt.  target: SfxSurface.TARGET.
## intensity: light | heavy | critical | parry | execute.  hitstop: seconds of freeze (tails wait for it).
func hit(weapon: String, target: String, intensity: String, pos: Vector3, hitstop := 0.0) -> Node:
	var o := {"material": target, "intensity": intensity, "position": pos}
	if hitstop > 0.0:
		o["hitstop"] = hitstop
	if intensity == "parry":
		return play("parry", o)
	return play("hit.%s" % weapon, o)


## weight: light | medium | heavy (also "staff").
func swing(weight: String, pos: Vector3) -> Node:
	return play("swing.%s" % weight, {"position": pos})


# ---------------------------------------------------------------- validation

## Static checks used by tests and the lab: every event valid, every stream loads, layers resolve.
func validate() -> PackedStringArray:
	var errs: PackedStringArray = []
	for id in events:
		var ev: SfxEvent = events[id]
		if not ev.is_valid():
			errs.append("%s: invalid (empty/null streams or pitch range)" % id)
		if ev.streams.size() > 1 and ev.streams.size() < 2:
			errs.append("%s: pool too small" % id)
		for s in ev.streams:
			if s == null or s.resource_path == "" or not ResourceLoader.exists(s.resource_path):
				errs.append("%s: missing stream" % id)
		for l in ev.layers + ev.tail_layers:
			if resolve(l) == null:
				errs.append("%s: layer %s does not resolve" % [id, l])
		for k in ev.intensity_layers:
			if not INTENSITIES.has(k):
				errs.append("%s: unknown intensity %s" % [id, k])
			for l in ev.intensity_layers[k]:
				if resolve(l) == null:
					errs.append("%s: intensity layer %s does not resolve" % [id, l])
		if ev.bus not in [&"World", &"Voice", &"UI", &"Ambience", &"SFX"]:
			errs.append("%s: unknown bus %s" % [id, ev.bus])
	return errs
