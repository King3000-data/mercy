class_name FireAmbience
extends AudioStreamPlayer3D
## Positional fire ambience (music pass v0.6, 11 Dec 2026). One looping 3D voice per fire, on the
## "Ambience" bus (which Music ducks under the score), inverse-distance falloff, random start offset
## and pitch so neighbouring fires never phase. Voices are capped: every 0.25 s the nearest
## MAX_VOICES emitters to the camera play and the rest are silenced (fade, then stream paused).
##   FireAmbience.attach(fire_root, "house")   # FireFX.make() calls this for every fire it builds
## Samples (credited in CREDITS.md, "Fire ambience"): torch = pagdev "Fireplace Sound loop" (CC0),
## house = qubodup "Fire Loop" (CC BY 3.0) + pagdev crackle, embers = antumdeluge "Fire Crackling" (CC0).

const DIR := "res://assets/audio/sfx/fire_amb/"
const MAX_VOICES := 8
## kind -> [file, volume_db, unit_size, max_distance, pitch]
const KINDS := {
	"torch": ["amb_fire_torch.ogg", -4.0, 2.0, 18.0, 1.08],
	"brazier": ["amb_fire_torch.ogg", -1.0, 3.0, 24.0, 0.94],
	"house": ["amb_fire_house.ogg", 0.0, 7.0, 48.0, 1.0],
	"smoulder": ["amb_fire_embers.ogg", 0.0, 3.0, 20.0, 1.0],
}

static var _all: Array = []
static var _rank_frame := -1
static var _rank_t := 0.0

var kind := "torch"
var _base_db := 0.0
var _active := false
var _fade := 0.0


## Adds a positional fire loop under `parent` (no-op for candles and lamps, which are silent).
static func attach(parent: Node3D, fire_kind: String) -> void:
	if parent == null or not KINDS.has(fire_kind):
		return
	var k: Array = KINDS[fire_kind]
	var path: String = DIR + String(k[0])
	if not ResourceLoader.exists(path):
		return
	var a := FireAmbience.new()
	a.kind = fire_kind
	a.name = "FireAmbience"
	var s = load(path)
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = true
	a.stream = s
	a._base_db = float(k[1])
	a.unit_size = float(k[2])
	a.max_distance = float(k[3])
	a.pitch_scale = float(k[4]) * randf_range(0.96, 1.04)
	a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	a.attenuation_filter_cutoff_hz = 6000.0   # distant fires lose their crackle first
	a.attenuation_filter_db = -18.0
	a.panning_strength = 0.8
	a.bus = &"Ambience" if AudioServer.get_bus_index("Ambience") != -1 else &"Master"
	a.volume_db = -60.0
	a.position = Vector3(0, 0.6, 0)
	parent.add_child(a)


func _ready() -> void:
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


static func voices() -> int:
	var n := 0
	for a in _all:
		if is_instance_valid(a) and a._active:
			n += 1
	return n


static func _rank(vp: Viewport, delta: float) -> void:
	var f := Engine.get_process_frames()
	if f == _rank_frame:
		return
	_rank_frame = f
	_rank_t -= delta
	if _rank_t > 0.0:
		return
	_rank_t = 0.25
	var cam := vp.get_camera_3d() if vp else null
	if cam == null:
		return
	var at := cam.global_position
	var cands: Array = []
	for a in _all:
		if not is_instance_valid(a) or not a.is_inside_tree():
			continue
		var d: float = a.global_position.distance_to(at)
		a._active = false
		if d < a.max_distance * 1.1:
			cands.append([d / maxf(a.unit_size, 0.1), a])
	cands.sort_custom(func(x, y): return x[0] < y[0])
	for i in mini(cands.size(), MAX_VOICES):
		cands[i][1]._active = true


func _process(delta: float) -> void:
	_rank(get_viewport(), delta)
	if not _active:
		stop() # strict eight-voice cap, including reassignment frames
		_fade = 0.0
		return
	_fade = move_toward(_fade, 1.0 if _active else 0.0, delta * 1.5)
	if _fade > 0.0:
		if not playing:
			play(randf() * maxf(stream.get_length() - 0.5, 0.0) if stream else 0.0)
		stream_paused = false
		volume_db = _base_db + linear_to_db(maxf(_fade, 0.001))
	elif playing and not stream_paused:
		stream_paused = true
