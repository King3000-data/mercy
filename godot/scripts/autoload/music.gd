extends Node
## Music (autoload): crossfading cue player with a data-driven beat map (music pass v0.6, 11 Dec 2026).
##
## Callers (all of the old API still works):
## - `request(layer, name)`: per-frame request, cleared by Game every frame (slice_level._music does this).
## - `hold(layer, name, secs := 0.0)`: the same, but it persists until released or until the scene changes
##   (one-shot callers such as church_drama must use this: a one-shot `request` lasts only one frame).
##   `hold(layer, "")` releases the layer. `secs > 0` releases it automatically.
## - `beat(id)`: looks the id up in BEATS (church_drama._mark ids, "endcard", ...) and holds its cue.
## - `beat_for_scene(scene_id)`: the dialogue box calls this for every scene; SCENE_BEATS maps it.
## - `cue(name)`: direct switch (main menu title). "" = silence.
## Priority: the highest non-empty layer wins (story > death > boss > fight > beat > shrine > zone).
## A beat whose cue is SILENT ("-") holds real silence on the beat layer (zone music is suppressed).
##
## Crossfades: equal power; 1.5 s into a fight, 3 s out of one, 2 s otherwise (CUES can override).
## Fight cues keep the exploration cue running underneath at BED_LEVEL so it swells back afterwards.
## Dialogue ducking (Sfx writes `duck` every frame) never takes the score below DUCK_FLOOR.
## While the score plays, the Ambience bus (wind, crowd, fire) is lowered by AMB_DUCK_DB so the
## music stays audible over it (an Amplify effect on the bus: the player's volume slider is untouched).
## Every cue change is logged as "[MUSIC] ..." to stdout and user://music_cues.log, with bus peaks.

const DIR := "res://assets/audio/music/"
const SILENT := "-"
## Legacy names other modules still request. Malacoda is not in the demo: "boss" means the first boss.
const ALIAS := {"battle": "legion", "boss": "boss_legion", "kyrie": "resolve", "valley": "road", "village": "orchard", "rosary": "shrine", "tension": "demons"}
const FIGHT_PREFIXES := ["combat", "ambush", "legion", "boss_"]
const BED_LEVEL := 0.18
const REQUEST_TTL_MS := 150
const DUCK_FLOOR := 0.55
const AMB_DUCK_DB := -10.0
## Layers in priority order (highest first).
const LAYERS := ["story", "death", "boss", "fight", "beat", "shrine", "zone"]

## Per-cue data. gain_db trims loudness (all files are -16 LUFS); loop=false plays once, then holds `then`.
## Sources and licences: CREDITS.md, "MERCY — Music Credits".
const CUES := {
	"title": {"what": "Agnus Dei X (choir, organ)"},
	"adoramus": {"what": "Vexilla Regis, Gregorian chant (diegetic)", "gain_db": 1.0},
	"ave": {"what": "Ave Maria antiphon, Gregorian chant, 'Ave Maria ... fructus ventris tui' only, 33.8 s (diegetic)", "loop": false, "then": "church", "gain_db": 1.0},
	"church": {"what": "For Originz (serene choir)"},
	"lullaby": {"what": "Heavy Heart (lute, cellos, pennywhistle): Mamma's song, Mira's leitmotif", "fade": 3.0},
	"dread": {"what": "Night Vigil (choir, flute, low strings)"},
	"demons": {"what": "Halls of the Undead (pipe organ, choir, brass, chimes)"},
	"ambush": {"what": "Interloper"},
	"boss_legion": {"what": "Unholy Knight (organ, choir, strings, brass)"},
	"lament": {"what": "Lost Time (violas, cellos, basses): P11 lament, not a solo-viola recording", "fade": 4.0, "gain_db": 2.0},
	"memory": {"what": "Lamentation (solo harp)"},
	"dawn": {"what": "Ever Mindful, dawn section (choir, strings)", "fade": 4.0},
	"requiem": {"what": "De profundis, Gregorian chant"},
	"turn": {"what": "For the Fallen (brass, strings)", "gain_db": 3.0},
	"resolve": {"what": "Long Road Ahead B"},
	"road": {"what": "The Pyre"},
	"chase_town": {"what": "Five Armies: the town chase, main street route"},
	"lane": {"what": "Darkling: the town chase, back-lanes route"},
	"ridge": {"what": "Moonlight Hall: the town chase, wall-walk route"},
	"gate": {"what": "Serpentine Trek"},
	"combat": {"what": "Obliteration"},
	"legion": {"what": "Final Count"},
	"boss_captain": {"what": "Stoneworld Battle: the masked Captain of the riders (1295 gate boss)"},
	"boss_corrado": {"what": "Clash Defiant: Corrado (1300 burnt mill)"},
	"boss_hound": {"what": "Grim Idol: the Hound"},
	"endcard": {"what": "Long Road Ahead: the demo's end cards", "loop": false, "then": SILENT, "fade": 1.0},
}

## Beat id -> [layer, cue, secs]. church_drama._mark ids (P2..P13) plus the slice's own beats.
## cue SILENT = deliberate silence (wind only); secs 0 = hold until the next beat or the scene ends.
const BEATS := {
	# P2 Vespers ends: the community's chant, then the quiet church.
	"p2_vespers": ["beat", "adoramus", 0.0],
	"p2_aumbry": ["beat", "church", 0.0],
	# P3 the vigil: serene choir; Mamma's song; the Angelic Salutation in chant.
	"p3_mira": ["beat", "church", 0.0],
	"p3_sparrow": ["beat", "church", 0.0],
	"p3_song": ["beat", "lullaby", 0.0],
	"p3_ave": ["beat", "ave", 0.0],
	"p3_knock": ["beat", "church", 0.0],
	"p3_tomas_back": ["beat", "church", 0.0],
	"p4_stones": ["beat", "church", 0.0],
	# P5 the bell: silence, one toll, then dread.
	"p5_rope": ["beat", SILENT, 0.0],
	"p5_bell": ["beat", SILENT, 0.0],
	# P6 the doors: dread; Anselm consumes the Hosts (reverent chant); the doors break.
	"p6_shouts": ["beat", "dread", 0.0],
	"p6_hand": ["beat", "dread", 0.0],
	"p6_consume": ["beat", "adoramus", 0.0],
	"p6_door_breaks": ["beat", "ambush", 0.0],
	# P7 Tomas: no music over the blow, wind only (handoff E).
	"p7_accuse": ["beat", "dread", 0.0],
	"p7_hammer": ["beat", SILENT, 0.0],
	"p7_tomas_down": ["beat", SILENT, 0.0],
	# P8 Mira's last look: her knock, her song.
	"p8_knock": ["beat", "lullaby", 0.0],
	"p8_anselm": ["beat", SILENT, 0.0],
	# P9 the curse.
	"p9_ugolino": ["beat", "dread", 0.0],
	"p9_curse": ["beat", "demons", 0.0],
	# P10 Legion: the first boss theme (church_drama also holds it on the boss layer).
	"p10_appear": ["beat", "boss_legion", 0.0],
	"p10_expelled": ["beat", SILENT, 0.0],
	# P11 the cost: no music, only wind, then one viola.
	"p11_vieri": ["beat", SILENT, 0.0],
	"p11_absolution": ["beat", "lament", 0.0],
	"p11_lamp_out": ["beat", SILENT, 0.0],
	# P12 Cecco: the first act of mercy (harp).
	"p12_cecco": ["beat", "memory", 0.0],
	"p12_spared": ["beat", "memory", 0.0],
	"p12_left": ["beat", SILENT, 0.0],
	# P13 dawn and the oath: the dawn choir, then Mira's song.
	"p13_dawn": ["beat", "dawn", 0.0],
	"p13_oath": ["beat", "lullaby", 0.0],
	# Town chase (slice_level): the end cards.
	"p6_fight": ["beat", "ambush", 0.0],
	"p6_shepherds": ["beat", "ambush", 0.0],
	"p6_riders": ["beat", "ambush", 0.0],
	"p7_let_go": ["beat", SILENT, 0.0],
	"p7_held": ["beat", SILENT, 0.0],
	"p8_cord": ["beat", "lullaby", 0.0],
	"p9_windows": ["beat", "demons", 0.0],
	"p9_lamp_burns": ["beat", "demons", 0.0],
	"p10_eyes": ["beat", "boss_legion", 0.0],
	"p10_exsurgat": ["beat", "boss_legion", 0.0],
	"p10_phase1": ["beat", "boss_legion", 0.0],
	"p10_phase2": ["beat", "boss_legion", 0.0],
	"p10_phase3": ["beat", "boss_legion", 0.0],
	"p11_sword": ["beat", "lament", 0.0],
	"p11_chisel": ["beat", "lament", 0.0],
	"p11_anselm_last": ["beat", "lament", 0.0],
	"chase_main": ["zone", "chase_town", 0.0],
	"chase_lanes": ["zone", "lane", 0.0],
	"chase_wall": ["zone", "ridge", 0.0],
	"fields": ["beat", "road", 0.0],
	"gate_captain": ["boss", "boss_captain", 0.0],
	"endcard": ["story", "endcard", 0.0],
}

## Dialogue scene id -> beat id (or a direct [layer, cue, secs]). Called from DialogueBox.play_scene.
const SCENE_BEATS := {
	"pro.vespers": "p2_vespers",
	"pro.vespers_aumbry": "p2_aumbry",
	"pro.song": "p3_song",
	"pro.ave": "p3_ave",
	"pro.consume": "p6_consume",
	"pro.taken": "p8_knock",
	"pro.curse": "p9_curse",
	"pro.after": "p11_absolution",
	"pro.cecco": "p12_cecco",
	"pro.dawn": "p13_dawn",
	"pro.oath": "p13_oath",
	"act1.tomas_sword": ["story", "resolve", 22.0],
	"act1.corrado_gate": ["beat", "boss_captain", 45.0],
	"act1.corrado_turn": ["story", "turn", 24.0],
	"act1.captain_gate": ["beat", "boss_captain", 45.0],
	"pro.fields": "fields",
}

var volume := 0.85
var duck := 1.0
var target := ""
var bed := ""
var last_beat := ""

var _players := {} # name -> {"p": AudioStreamPlayer, "k": float (0..1 fade amount)}
var _fade_time := 2.0
var _requests := {}
var _req_ms := {}
var _holds := {}    # layer -> {"n": String, "until": msec (0 = none)}
var _scope := 0     # instance id of the scene the holds belong to
var _log: FileAccess
var _t0 := 0
var _peak_t := 0.0
var _peaks := {}    # bus -> max peak dB since the last log line
var _amb_amp: AudioEffectAmplify
var _amb_db := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	volume = float(SaveSystem.get_value("settings.music", 0.85))
	_t0 = Time.get_ticks_msec()
	_log = FileAccess.open("user://music_cues.log", FileAccess.WRITE)
	_logline("start %s" % Time.get_datetime_string_from_system())


func _ensure_buses() -> void:
	for bus in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	var ai := AudioServer.get_bus_index("Ambience")
	for j in AudioServer.get_bus_effect_count(ai):
		if AudioServer.get_bus_effect(ai, j) is AudioEffectAmplify:
			_amb_amp = AudioServer.get_bus_effect(ai, j)
	if _amb_amp == null:
		_amb_amp = AudioEffectAmplify.new()
		AudioServer.add_bus_effect(ai, _amb_amp)


static func is_fight(n: String) -> bool:
	for p in FIGHT_PREFIXES:
		if n.begins_with(p):
			return true
	return false


## Per-frame layered request; call `resolve()` afterwards (Game does this each frame).
## Requests stay valid for REQUEST_TTL_MS: callers in _physics_process (slice_level._music) skip render
## frames, and a per-frame clear made the cue flicker to silence on every frame without a physics tick.
func request(layer: String, name) -> void:
	if layer == "combat":
		layer = "fight"   # slice_level asks for "combat"; it was never a layer, so fight music never played
	_requests[layer] = name
	_req_ms[layer] = Time.get_ticks_msec()


func clear_requests() -> void:
	var now := Time.get_ticks_msec()
	for l in _req_ms.keys():
		if now - int(_req_ms[l]) > REQUEST_TTL_MS:
			_requests.erase(l)
			_req_ms.erase(l)


## Persistent request for one-shot callers; scoped to the current scene. "" / null releases the layer.
func hold(layer: String, name, secs := 0.0) -> void:
	_check_scope()
	var n: String = "" if name == null else str(name)
	if n == "":
		if _holds.has(layer):
			_holds.erase(layer)
			_logline("release %s" % layer)
		return
	var until: int = 0
	if secs > 0.0:
		until = Time.get_ticks_msec() + int(secs * 1000.0)
	_holds[layer] = {"n": n, "until": until}


## Story beat (BEATS id). Unknown ids are ignored, so every _mark can call it.
func beat(id: String) -> void:
	if not BEATS.has(id):
		return
	var b: Array = BEATS[id]
	last_beat = id
	_logline("beat %s -> %s/%s" % [id, b[0], b[1]])
	hold(b[0], b[1], float(b[2]))


func beat_for_scene(scene_id: String) -> void:
	if not SCENE_BEATS.has(scene_id):
		return
	var v = SCENE_BEATS[scene_id]
	if v is String:
		beat(v)
	else:
		last_beat = scene_id
		_logline("scene %s -> %s/%s" % [scene_id, v[0], v[1]])
		hold(v[0], v[1], float(v[2]))


func _check_scope() -> void:
	var s: Node = null
	if is_inside_tree():
		s = get_tree().current_scene
	var id: int = s.get_instance_id() if s else 0
	if id != _scope:
		_scope = id
		if not _holds.is_empty():
			_logline("scene changed: holds cleared %s" % [_holds.keys()])
		_holds.clear()
		_requests.clear()
		_req_ms.clear()
		last_beat = ""


func resolve() -> void:
	_check_scope()
	var now := Time.get_ticks_msec()
	for l in LAYERS:
		if _holds.has(l) and int(_holds[l].until) > 0 and now >= int(_holds[l].until):
			_holds.erase(l)
			_logline("hold %s expired" % l)
	for l in LAYERS:
		if _requests.has(l) and _requests[l] != null:
			cue(_requests[l], l)
			return
		if _holds.has(l):
			cue(_holds[l].n, l)
			return
	cue("", "none")


func cue(name, layer := "direct") -> void:
	var n: String = "" if name == null else str(name)
	n = ALIAS.get(n, n)
	if n == SILENT:
		n = ""
	if layer == "direct":
		# A direct cue (main menu title) must survive Game's per-frame resolve(): hold it as the scene's zone.
		hold("zone", n)
	if n == target:
		return
	# A one-shot (the Ave) is never cut off by a request for its own `then` cue: it finishes its text and
	# hands over itself (_on_finished). Anything else (a fight, a story cue) may still interrupt it.
	var cur: Dictionary = CUES.get(target, {})
	if target != "" and not bool(cur.get("loop", true)) and n == str(cur.get("then", "")) \
			and _players.has(target) and _players[target].p and _players[target].p.playing:
		return
	var was := target
	var spec: Dictionary = CUES.get(n, {})
	if n != "" and is_fight(n) and was != "" and not is_fight(was):
		bed = was
		_fade_time = 1.5
	elif n == "" or not is_fight(n):
		_fade_time = 3.0 if is_fight(was) else 2.0
		bed = ""
	if spec.has("fade"):
		_fade_time = float(spec.fade)
	target = n
	if n != "":
		var e := _player_for(n)
		if e.p and not bool(spec.get("loop", true)) and float(e.k) <= 0.0:
			e.p.play()   # one-shot cues restart from the top each time they are cued
	if bed != "":
		_player_for(bed)
	_logline("cue %s <- %s (layer %s, beat %s, bed %s, fade %.1fs)" % [n if n != "" else "<silence>", was if was != "" else "<silence>", layer, last_beat, bed, _fade_time])


func _player_for(n: String) -> Dictionary:
	if _players.has(n):
		return _players[n]
	var path := DIR + n + ".ogg"
	var entry := {"p": null, "k": 0.0}
	var spec: Dictionary = CUES.get(n, {})
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream is AudioStreamOggVorbis:
			stream = stream.duplicate()
			stream.loop = bool(spec.get("loop", true))
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = "Music"
		p.volume_linear = 0.0
		add_child(p)
		p.play()
		p.finished.connect(_on_finished.bind(n))
		entry.p = p
	else:
		push_warning("Music: missing cue %s" % path)
		_logline("MISSING %s" % path)
	_players[n] = entry
	return entry


## A one-shot cue ended: every hold that pointed at it moves on to its `then` cue.
func _on_finished(n: String) -> void:
	var nxt: String = str(CUES.get(n, {}).get("then", SILENT))
	for l in _holds:
		if _holds[l].n == n:
			_holds[l].n = nxt
	_logline("finished %s -> %s" % [n, nxt])


func _process(delta: float) -> void:
	var rate := delta / maxf(_fade_time, 0.05)
	var dead: Array = []
	var d: float = duck if get_tree().paused else maxf(duck, DUCK_FLOOR)
	var presence := 0.0
	for n in _players:
		var e: Dictionary = _players[n]
		var goal := 1.0 if n == target else (BED_LEVEL if n == bed else 0.0)
		e.k = move_toward(e.k, goal, rate)
		if e.p:
			# equal-power curve
			var g := db_to_linear(float(CUES.get(n, {}).get("gain_db", 0.0)))
			e.p.volume_linear = sin(e.k * PI * 0.5) * volume * d * g
			e.p.stream_paused = e.k <= 0.0
			if e.p.playing:
				presence = maxf(presence, e.k)
		if e.k <= 0.0 and n != target and n != bed:
			dead.append(n)
	for n in dead:
		if _players[n].p:
			_players[n].p.queue_free()
		_players.erase(n)
	# Ambience sits under the score: duck it in proportion to how present the music is.
	_amb_db = move_toward(_amb_db, AMB_DUCK_DB * presence, delta * 6.0)
	if _amb_amp:
		_amb_amp.volume_db = _amb_db
	_sample_peaks(delta)


func current_level(n: String) -> float:
	return _players[n].k if _players.has(n) else 0.0


# ------------------------------------------------------------------ cue log

func _sample_peaks(delta: float) -> void:
	for b in ["Music", "Ambience", "SFX", "Master"]:
		var i := AudioServer.get_bus_index(b)
		if i < 0:
			continue
		var p := maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0))
		_peaks[b] = maxf(float(_peaks.get(b, -200.0)), p)
	_peak_t += delta
	if _peak_t >= 2.0:
		_peak_t = 0.0
		_logline("peaks cue=%s beat=%s music=%.1f amb=%.1f sfx=%.1f master=%.1f duck=%.2f ambduck=%.1f" % [
			target if target != "" else "<silence>", last_beat,
			_peaks.get("Music", -200.0), _peaks.get("Ambience", -200.0), _peaks.get("SFX", -200.0),
			_peaks.get("Master", -200.0), duck, _amb_db])
		_peaks.clear()


func _logline(s: String) -> void:
	var line := "[MUSIC] %8.2f %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, s]
	print(line)
	if _log:
		_log.store_line(line)
		_log.flush()
