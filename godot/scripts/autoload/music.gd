extends Node
## Music (autoload): crossfading cue player, ported from the prototype's MUS (game/v3/game.js).
##
## - `cue(name)` requests a track; "" / null = silence. Names are the files in res://assets/audio/music/.
## - Equal-power crossfades: 1.5 s into a fight, 3 s back out of one, 2 s otherwise.
## - Intensity layering: while a fight cue plays, the exploration cue keeps running underneath at a
##   low "bed" level, so after the fight it swells back from where it was instead of restarting.
## - Priority is decided by the caller each frame through `request(layer, name)`: the highest
##   non-empty layer wins (story > death > boss > ambush/combat > shrine > zone).
## Cue map (see CREDITS.md / game/audio/music/CREDITS.md): chant only at sacred moments (adoramus,
## requiem); church/shrine/angel/dawn = luminous reverent choir; each zone has its own driving gothic
## theme; combat/ambush/legion and one theme per boss (boss_malacoda, boss_corrado, boss_hound).

const DIR := "res://assets/audio/music/"
const ALIAS := {"battle": "legion", "boss": "boss_malacoda", "ave": "church", "kyrie": "resolve", "valley": "road", "village": "orchard", "rosary": "shrine"}
const FIGHT_PREFIXES := ["combat", "ambush", "legion", "boss_"]
const BED_LEVEL := 0.18
## Layers in priority order (highest first).
const LAYERS := ["story", "death", "boss", "fight", "shrine", "zone"]

var volume := 0.85
var duck := 1.0
var target := ""
var bed := ""

var _players := {} # name -> {"p": AudioStreamPlayer, "k": float (0..1 fade amount)}
var _fade_time := 2.0
var _requests := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	volume = float(SaveSystem.get_value("settings.music", 0.85))


func _ensure_buses() -> void:
	for bus in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")


static func is_fight(n: String) -> bool:
	for p in FIGHT_PREFIXES:
		if n.begins_with(p):
			return true
	return false


## Per-frame layered request; call `resolve()` afterwards (Game does this each frame).
func request(layer: String, name) -> void:
	_requests[layer] = name


func clear_requests() -> void:
	_requests.clear()


func resolve() -> void:
	for l in LAYERS:
		if _requests.has(l) and _requests[l] != null:
			cue(_requests[l])
			return
	cue("")


func cue(name) -> void:
	var n: String = "" if name == null else str(name)
	n = ALIAS.get(n, n)
	if n == target:
		return
	var was := target
	if n != "" and is_fight(n) and was != "" and not is_fight(was):
		bed = was
		_fade_time = 1.5
	elif n == "" or not is_fight(n):
		_fade_time = 3.0 if is_fight(was) else 2.0
		bed = ""
	target = n
	if n != "":
		_player_for(n)
	if bed != "":
		_player_for(bed)


func _player_for(n: String) -> Dictionary:
	if _players.has(n):
		return _players[n]
	var path := DIR + n + ".ogg"
	var entry := {"p": null, "k": 0.0}
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = "Music"
		p.volume_linear = 0.0
		add_child(p)
		p.play()
		entry.p = p
	else:
		push_warning("Music: missing cue %s" % path)
	_players[n] = entry
	return entry


func _process(delta: float) -> void:
	var rate := delta / maxf(_fade_time, 0.05)
	var dead: Array = []
	for n in _players:
		var e: Dictionary = _players[n]
		var goal := 1.0 if n == target else (BED_LEVEL if n == bed else 0.0)
		e.k = move_toward(e.k, goal, rate)
		if e.p:
			# equal-power curve
			e.p.volume_linear = sin(e.k * PI * 0.5) * volume * duck
			e.p.stream_paused = e.k <= 0.0
		if e.k <= 0.0 and n != target and n != bed:
			dead.append(n)
	for n in dead:
		if _players[n].p:
			_players[n].p.queue_free()
		_players.erase(n)


func current_level(n: String) -> float:
	return _players[n].k if _players.has(n) else 0.0
