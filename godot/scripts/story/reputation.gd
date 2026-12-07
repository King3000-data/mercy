class_name Reputation
extends RefCounted
## Reputation layer (separate from the Soul): how people see Elias.
## - per-NPC attitude {trust, fear, gratitude, resentment} 0..100, shaped by the NPC's temperament
##   (gains, resentment decay, whether forgiveness is possible) and an `unforgiven` latch
## - per-community standing (village, parish, pilgrims, commune …)
## - rumours: an act witnessed by someone spreads through the NPC link graph and community membership,
##   one hop per `delay_per_hop` seconds of play, weakening per hop and sometimes distorted.
## NPC metadata (temperament, community, links) comes from res://data/story/characters.json;
## tuning from res://data/story/reputation.json. All randomness uses a seeded RNG stored in the save,
## so outcomes are reproducible (and testable).

signal attitude_changed(npc: String)
signal rumour_heard(npc: String, rumour: Dictionary)

const KEYS := ["trust", "fear", "gratitude", "resentment"]

var cfg: Dictionary = {}
var npcs: Dictionary = {}       ## registry: id -> {temperament, community, links: [ids]}
var attitudes: Dictionary = {}  ## id -> {trust, fear, gratitude, resentment, unforgiven: bool}
var communities: Dictionary = {}## id -> standing (float)
var pending: Array = []         ## rumours in transit: {id, kind, mag, to, hop, due, distorted, origin}
var heard: Dictionary = {}      ## npc -> {rumour_id: {kind, mag, hop, distorted}}
var clock := 0.0                ## seconds of play processed by advance()
var seed := 1300
var _rng := RandomNumberGenerator.new()
var _next_id := 1


func setup(config: Dictionary, registry: Dictionary) -> void:
	cfg = config
	npcs = {}
	for id in registry:
		var r: Dictionary = registry[id]
		npcs[id] = {"temperament": str(r.get("temperament", "steady")), "community": str(r.get("community", "")), "links": r.get("links", [])}
	reset()


func reset() -> void:
	attitudes = {}
	communities = {}
	for c in cfg.get("communities", {}):
		communities[c] = float(cfg.communities[c].get("standing", 0))
	pending = []
	heard = {}
	clock = 0.0
	_next_id = 1
	_rng.seed = seed


func temperament(npc: String) -> Dictionary:
	var t := str(npcs.get(npc, {}).get("temperament", "steady"))
	return cfg.get("temperaments", {}).get(t, cfg.get("temperaments", {}).get("steady", {}))


func _att(npc: String) -> Dictionary:
	if not attitudes.has(npc):
		attitudes[npc] = {"trust": 0.0, "fear": 0.0, "gratitude": 0.0, "resentment": 0.0, "unforgiven": false}
	return attitudes[npc]


func get_value(npc: String, key: String) -> float:
	return float(attitudes.get(npc, {}).get(key, 0.0))


## Net attitude -100..100: positive = friendly. Fear neither helps nor hurts the sign.
func net(npc: String) -> float:
	var a: Dictionary = attitudes.get(npc, {})
	return clampf(float(a.get("trust", 0)) + float(a.get("gratitude", 0)) - float(a.get("resentment", 0)) * 1.2, -100.0, 100.0)


func _event_table(kind: String) -> Dictionary:
	var e: Dictionary = cfg.get("events", {}).get(kind, {})
	if e.is_empty():
		e = cfg.get("distort_events", {}).get(kind, {})
	return e


## Direct act toward / witnessed by an NPC. magnitude scales the table (1 = first-hand).
func apply_event(npc: String, kind: String, magnitude := 1.0) -> void:
	var e := _event_table(kind)
	if e.is_empty():
		push_warning("Reputation: unknown event '%s'" % kind)
		return
	var t := temperament(npc)
	var a := _att(npc)
	for k in KEYS:
		if e.has(k):
			var d := float(e[k]) * magnitude
			if d > 0.0:
				d *= float(t.get(k + "_gain", 1.0))
			if k == "resentment" and d < 0.0 and a.unforgiven:
				continue # an unforgiving heart does not soften
			a[k] = clampf(float(a[k]) + d, 0.0, 100.0)
	if e.get("unforgivable", false) and not bool(t.get("forgiving", true)):
		a.unforgiven = true
	var c := str(npcs.get(npc, {}).get("community", ""))
	if c != "" and communities.has(c):
		communities[c] = clampf(float(communities[c]) + float(cfg.get("community_weight", {}).get(kind, 0)) * magnitude, -100.0, 100.0)
	attitude_changed.emit(npc)


func change_standing(community: String, delta: float) -> void:
	communities[community] = clampf(float(communities.get(community, 0.0)) + delta, -100.0, 100.0)


func standing(community: String) -> float:
	return float(communities.get(community, 0.0))


## Whether asking forgiveness can work now (temperament + current resentment + unforgiven latch).
func can_forgive(npc: String) -> bool:
	var t := temperament(npc)
	var a: Dictionary = attitudes.get(npc, {})
	if a.get("unforgiven", false) or not bool(t.get("forgiving", true)):
		return false
	return get_value(npc, "resentment") <= float(t.get("forgive_max_resentment", 60))


## Attempts forgiveness: clears most resentment if possible. Returns success.
func forgive(npc: String) -> bool:
	if not can_forgive(npc):
		return false
	var a := _att(npc)
	a.resentment = 0.0
	a.trust = clampf(float(a.trust) + 5.0, 0.0, 100.0)
	attitude_changed.emit(npc)
	return true


# ---- rumours ------------------------------------------------------------

## An act seen by `witnesses` (who get it first-hand now). It then spreads as rumour.
## Returns the rumour id (conditions can test heard(npc, id) via StoryState.heard()).
func report(kind: String, witnesses: Array, rumour_id := "") -> String:
	var id := rumour_id if rumour_id != "" else "r%d" % _next_id
	_next_id += 1
	for w in witnesses:
		_hear(str(w), {"id": id, "kind": kind, "mag": 1.0, "hop": 0, "distorted": false, "origin": kind})
	return id


func _hear(npc: String, r: Dictionary) -> void:
	if not heard.has(npc):
		heard[npc] = {}
	if heard[npc].has(r.id):
		return # each person reacts to a story once
	heard[npc][r.id] = {"kind": r.kind, "mag": r.mag, "hop": r.hop, "distorted": r.distorted}
	apply_event(npc, r.kind, r.mag)
	rumour_heard.emit(npc, r)
	_spread_from(npc, r)


func _spread_from(npc: String, r: Dictionary) -> void:
	var rc: Dictionary = cfg.get("rumour", {})
	if int(r.hop) >= int(rc.get("max_hops", 3)):
		return
	var t := temperament(npc)
	if _rng.randf() > float(t.get("gossip", 0.5)):
		return # this one keeps quiet
	var targets: Array = []
	for l in npcs.get(npc, {}).get("links", []):
		targets.append(str(l))
	var comm := str(npcs.get(npc, {}).get("community", ""))
	if comm != "":
		for other in npcs:
			if other != npc and str(npcs[other].community) == comm and not targets.has(other):
				targets.append(other)
	for to in targets:
		if heard.has(to) and heard[to].has(r.id):
			continue
		var kind := str(r.kind)
		var distorted := bool(r.distorted)
		if _rng.randf() < float(rc.get("distort_chance", 0.2)):
			var opts: Array = cfg.get("distort", {}).get(kind, [])
			if opts.size() > 0:
				kind = str(opts[_rng.randi() % opts.size()])
				distorted = distorted or kind != str(r.kind)
		var mag := float(r.mag) * float(rc.get("hop_falloff", 0.6)) * float(temperament(to).get("credulity", 0.6)) / 0.6
		if mag < float(rc.get("min_magnitude", 0.15)):
			continue
		pending.append({"id": r.id, "kind": kind, "mag": mag, "to": to, "hop": int(r.hop) + 1, "distorted": distorted,
			"origin": r.origin, "due": clock + float(rc.get("delay_per_hop", 60.0))})


## Advances rumour time (Game calls this with play time; tests call it directly).
func advance(seconds: float) -> void:
	clock += seconds
	var guard := 0
	while guard < 1000:
		guard += 1
		var due: Array = pending.filter(func(p): return float(p.due) <= clock)
		if due.is_empty():
			break
		pending = pending.filter(func(p): return float(p.due) > clock)
		for p in due:
			_hear(str(p.to), p)
	# slow cooling of resentment (per temperament), 1 point per in-game minute * decay
	for npc in attitudes:
		var a: Dictionary = attitudes[npc]
		if not a.unforgiven and float(a.resentment) > 0.0:
			a.resentment = maxf(0.0, float(a.resentment) - seconds / 60.0 * float(temperament(npc).get("resentment_decay", 1.0)))


func has_heard(npc: String, rumour_id: String) -> bool:
	return heard.has(npc) and heard[npc].has(rumour_id)


func heard_kind(npc: String, rumour_id: String) -> String:
	return str(heard[npc][rumour_id].kind) if has_heard(npc, rumour_id) else ""


func to_dict() -> Dictionary:
	return {"attitudes": attitudes.duplicate(true), "communities": communities.duplicate(), "pending": pending.duplicate(true),
		"heard": heard.duplicate(true), "clock": clock, "next_id": _next_id, "rng_state": str(_rng.state)}


func from_dict(d: Dictionary) -> void:
	attitudes = d.get("attitudes", {}).duplicate(true)
	for c in d.get("communities", {}):
		communities[c] = float(d.communities[c])
	pending = d.get("pending", []).duplicate(true)
	heard = d.get("heard", {}).duplicate(true)
	clock = float(d.get("clock", 0.0))
	_next_id = int(d.get("next_id", 1))
	if d.has("rng_state"):
		_rng.state = int(str(d.rng_state))
