extends Node
## StoryState (autoload): the branching-story layer. Everything here is serialized into saves
## (SaveSystem.state.story) and is queried from level / dialogue / encounter data through
## condition strings, so villain- or plot-specific content stays in data and can be replaced.
##
## Model
##   flags        typed values: bool / int / float / String           set_flag("church_burned", true)
##   characters   id -> {alive: bool, rel: int, met: bool, fate: String} (registry: res://data/story/characters.json)
##   factions     id -> {standing: int, state: String}               (registry: res://data/story/factions.json)
##   karma        {mercy, exec}  (mercy / execute tally)
##   log          consequence log: [{t, who, what, where, followed}]  ("who was spared/killed, what followed")
##   endings_seen [ending ids]
##
## Conditions (Godot Expression with helpers; bare words inside helper calls are quoted for you):
##   "alive(bartolo) and karma.mercy >= 3"
##   "dead(anselm) or flag(church_burned)"
##   "rel(mira) > 2 and faction_standing(commune) >= 0 and not met(stranger)"
##   "flagv(bells_rung) == 3", "ngplus >= 1", "chapter == 'Act I'"
## Endings: res://data/story/endings.json [{id, title, priority, condition}] -> evaluate_ending()
## Soul (data: res://data/story/soul.json; rules: docs/design/09-karma-and-morality.md):
##   soul = {grace: bool, vice: float, virtues: {faith..temperance}}, amends ledger
##   meter() -1..1 good-vs-evil (UI), holy_aid() multiplier for sacramentals/relics/prayers/saints
##   (weakened in mortal sin, never below floor), temptation() / resistance() 0..1.
##   Conditions: "in_grace()", "virtue(charity) >= 20", "amends_open() == 0", "holy_aid() > 0.5"
## Reputation (separate from the Soul; scripts/story/reputation.gd, data/story/reputation.json):
##   rep.apply_event(npc, "helped"), rep.report("spared", [witnesses]) -> rumours spread with delay/distortion,
##   rep.advance(seconds) is driven by Game. Conditions: "trust(widow) > 20", "resentment(mira) < 30",
##   "standing(village) >= 5", "can_forgive(widow)", "heard(widow, r_spared_raider)", "attitude(mira) > 0"
## Variants: pick_variant([{when: "...", scene: "..."}, {scene: "default"}]) -> first match (no `when` = default)

signal flag_changed(id: String, value: Variant)
signal character_changed(id: String)
signal consequence_logged(entry: Dictionary)
signal soul_changed()

const CHAR_PATH := "res://data/story/characters.json"
const FACTION_PATH := "res://data/story/factions.json"
const ENDINGS_PATH := "res://data/story/endings.json"
const SOUL_PATH := "res://data/story/soul.json"
const REP_PATH := "res://data/story/reputation.json"
const LOG_CAP := 500

var flags: Dictionary = {}
var characters: Dictionary = {}
var factions: Dictionary = {}
var karma: Dictionary = {"mercy": 0, "exec": 0}
var log: Array = []
var endings_seen: Array = []
var soul: Dictionary = {}
var amends: Dictionary = {} ## id -> {harm, victim, quest, state: "open"|"closed"|"permanent", opened_at, closed_at}
var soul_cfg: Dictionary = {}
var rep := Reputation.new()

var _registry_chars: Dictionary = {}
var _registry_factions: Dictionary = {}
var _endings: Array = []
var _expr_cache: Dictionary = {}
const HELPERS := ["alive", "dead", "met", "flag", "flagv", "rel", "fate", "faction_standing", "faction_state", "seen_ending",
	"virtue", "amends_state", "trust", "fear", "gratitude", "resentment", "attitude", "standing", "can_forgive", "heard", "heard_kind"]
var _helper_call := RegEx.create_from_string("\\b([a-z_]+)\\(([^()]*)\\)")
var _ident := RegEx.create_from_string("^[A-Za-z_][A-Za-z0-9_]*$")


func _ready() -> void:
	_load_registries()
	reset()


func _load_registries() -> void:
	_registry_chars = _read_json(CHAR_PATH).get("characters", {})
	_registry_factions = _read_json(FACTION_PATH).get("factions", {})
	_endings = _read_json(ENDINGS_PATH).get("endings", [])
	rep.setup(_read_json(REP_PATH), _registry_chars)
	soul_cfg = _read_json(SOUL_PATH)
	if soul_cfg.is_empty():
		soul_cfg = {"virtues": ["faith", "hope", "charity", "prudence", "justice", "fortitude", "temperance"], "virtue_max": 100, "vice_max": 100,
			"meter": {"karma_weight": 4.0, "virtue_weight": 1.0, "vice_weight": 1.5, "open_amends_weight": 3.0, "mortal_sin_penalty": 25.0, "range": 100.0},
			"holy_aid": {"base": 1.0, "per_virtue_avg": 0.005, "vice_penalty": 0.004, "mortal_sin_factor": 0.35, "floor": 0.15, "max": 1.6},
			"temptation": {"base": 0.1, "per_vice": 0.008}, "resistance": {"base": 0.6, "per_virtue_avg": 0.004, "per_vice": 0.005, "floor": 0.05}}


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func reset() -> void:
	flags = {}
	characters = {}
	for id in _registry_chars:
		var r: Dictionary = _registry_chars[id]
		characters[id] = {"alive": true, "rel": int(r.get("rel", 0)), "met": false, "fate": ""}
	factions = {}
	for id in _registry_factions:
		var r: Dictionary = _registry_factions[id]
		factions[id] = {"standing": int(r.get("standing", 0)), "state": str(r.get("state", "neutral"))}
	karma = {"mercy": 0, "exec": 0}
	log = []
	endings_seen = []
	var v := {}
	for n in soul_cfg.get("virtues", []):
		v[n] = 0.0
	soul = {"grace": true, "vice": 0.0, "virtues": v}
	amends = {}
	rep.reset()


# ---- serialization ------------------------------------------------------

func to_dict() -> Dictionary:
	return {"flags": flags.duplicate(true), "characters": characters.duplicate(true), "factions": factions.duplicate(true),
		"karma": karma.duplicate(), "log": log.duplicate(true), "endings_seen": endings_seen.duplicate(),
		"soul": soul.duplicate(true), "amends": amends.duplicate(true), "reputation": rep.to_dict()}


func from_dict(d: Dictionary) -> void:
	flags = d.get("flags", {}).duplicate(true)
	for id in d.get("characters", {}):
		var c: Dictionary = characters.get(id, {"alive": true, "rel": 0, "met": false, "fate": ""})
		c.merge(d.characters[id], true)
		characters[id] = c
	for id in d.get("factions", {}):
		var f: Dictionary = factions.get(id, {"standing": 0, "state": "neutral"})
		f.merge(d.factions[id], true)
		factions[id] = f
	karma = {"mercy": int(d.get("karma", {}).get("mercy", 0)), "exec": int(d.get("karma", {}).get("exec", 0))}
	log = d.get("log", []).duplicate(true)
	endings_seen = d.get("endings_seen", []).duplicate()
	var sd: Dictionary = d.get("soul", {})
	soul.grace = bool(sd.get("grace", true))
	soul.vice = float(sd.get("vice", 0.0))
	for n in sd.get("virtues", {}):
		soul.virtues[n] = float(sd.virtues[n])
	amends = d.get("amends", {}).duplicate(true)
	rep.from_dict(d.get("reputation", {}))


# ---- mutation -----------------------------------------------------------

func set_flag(id: String, value: Variant = true) -> void:
	flags[id] = value
	flag_changed.emit(id, value)


func _char(id: String) -> Dictionary:
	if not characters.has(id):
		characters[id] = {"alive": true, "rel": 0, "met": false, "fate": ""}
	return characters[id]


## Permadeath for side characters: once dead, never revived by code paths other than reset/load.
func kill(id: String, how: String, where: String = "") -> void:
	var c := _char(id)
	if not c.alive:
		return
	c.alive = false
	c.fate = how
	log_consequence("death", id, how, where)
	character_changed.emit(id)


func meet(id: String) -> void:
	_char(id).met = true
	character_changed.emit(id)


func change_rel(id: String, delta: int) -> void:
	var c := _char(id)
	c.rel = int(c.rel) + delta
	character_changed.emit(id)


func set_fate(id: String, fate: String) -> void:
	_char(id).fate = fate
	character_changed.emit(id)


func change_faction(id: String, delta: int, new_state: String = "") -> void:
	if not factions.has(id):
		factions[id] = {"standing": 0, "state": "neutral"}
	factions[id].standing = int(factions[id].standing) + delta
	if new_state != "":
		factions[id].state = new_state


## Mercy / execution of a beaten human foe. `who` = stable id (named NPC id or level spawn id).
func record_mercy(who: String, kind: String, personality: String, where: String, how: String) -> void:
	karma.mercy = int(karma.mercy) + 1
	log_consequence("mercy", who, how, where, {"kind": kind, "pers": personality})


func record_execution(who: String, kind: String, personality: String, where: String) -> void:
	karma.exec = int(karma.exec) + 1
	if characters.has(who):
		kill(who, "executed", where)
	log_consequence("exec", who, "executed", where, {"kind": kind, "pers": personality})


## Appends to the consequence log. `followed` can be filled in later via `annotate_followed`.
func log_consequence(t: String, who: String, what: String, where: String, extra: Dictionary = {}) -> void:
	var e := {"t": t, "who": who, "what": what, "where": where, "followed": "",
		"playtime": SaveSystem.state.get("playtime", 0.0) if SaveSystem.state else 0.0}
	e.merge(extra)
	log.append(e)
	if log.size() > LOG_CAP:
		log = log.slice(log.size() - LOG_CAP)
	consequence_logged.emit(e)


func annotate_followed(who: String, text: String) -> void:
	for i in range(log.size() - 1, -1, -1):
		if log[i].who == who:
			log[i].followed = text
			return


func outcome_of(who: String) -> String:
	for i in range(log.size() - 1, -1, -1):
		if log[i].who == who:
			return log[i].t
	return ""


# ---- soul -------------------------------------------------------------

## Grave sin knowingly committed (DESIGN decides which acts): loses the state of grace.
func fall_from_grace(reason: String, where: String = "") -> void:
	if soul.grace:
		soul.grace = false
		log_consequence("mortal_sin", "elias", reason, where)
		soul_changed.emit()


## Confession / absolution restores grace (does not erase open amends: restitution remains owed).
func restore_grace(how: String = "confession", where: String = "") -> void:
	if not soul.grace:
		soul.grace = true
		log_consequence("absolution", "elias", how, where)
		soul_changed.emit()


func add_vice(amount: float) -> void:
	soul.vice = clampf(float(soul.vice) + amount, 0.0, float(soul_cfg.get("vice_max", 100)))
	soul_changed.emit()


func add_virtue(name: String, amount: float) -> void:
	if not soul.virtues.has(name):
		push_warning("StoryState: unknown virtue '%s'" % name)
		return
	soul.virtues[name] = clampf(float(soul.virtues[name]) + amount, 0.0, float(soul_cfg.get("virtue_max", 100)))
	soul_changed.emit()


func in_grace() -> bool:
	return bool(soul.grace)

func vice() -> float:
	return float(soul.vice)

func virtue(name: String) -> float:
	return float(soul.virtues.get(name, 0.0))

func virtue_avg() -> float:
	var vs: Dictionary = soul.virtues
	if vs.is_empty():
		return 0.0
	var t := 0.0
	for n in vs:
		t += float(vs[n])
	return t / vs.size()


## Visible good-vs-evil meter in -1 (evil) .. +1 (good), derived from karma, virtues, vice, amends, grace.
func meter() -> float:
	var m: Dictionary = soul_cfg.meter
	var raw := (float(karma.mercy) - float(karma.exec)) * float(m.karma_weight) + virtue_avg() * float(m.virtue_weight) \
		- vice() * float(m.vice_weight) - amends_open() * float(m.open_amends_weight) - (0.0 if in_grace() else float(m.mortal_sin_penalty))
	return clampf(raw / float(m.range), -1.0, 1.0)


## Multiplier read by sacramentals, relics, prayers and saint/angel abilities.
## Weakened in mortal sin but never zero (conscience / repentance prompts stay available).
func holy_aid() -> float:
	var h: Dictionary = soul_cfg.holy_aid
	var a := float(h.base) + virtue_avg() * float(h.per_virtue_avg) - vice() * float(h.vice_penalty)
	if not in_grace():
		a *= float(h.mortal_sin_factor)
	return clampf(a, float(h.floor), float(h.max))


func temptation() -> float:
	var t: Dictionary = soul_cfg.temptation
	return clampf(float(t.base) + vice() * float(t.per_vice), 0.0, 1.0)


func resistance() -> float:
	var r: Dictionary = soul_cfg.resistance
	return clampf(float(r.base) + virtue_avg() * float(r.per_virtue_avg) - vice() * float(r.per_vice), float(r.floor), 1.0)


## Amends ledger: a harm done that can (usually) be repaired by a restitution quest.
func open_amends(id: String, harm: String, victim: String = "", quest: String = "", permanent := false) -> void:
	if amends.has(id):
		return
	amends[id] = {"harm": harm, "victim": victim, "quest": quest, "state": "permanent" if permanent else "open",
		"opened_at": SaveSystem.state.get("playtime", 0.0) if SaveSystem.state else 0.0, "closed_at": -1.0}
	log_consequence("harm", victim if victim != "" else id, harm, "")
	soul_changed.emit()


## Returns false for unknown or permanent harms (a death cannot be undone).
func close_amends(id: String, how: String = "restitution") -> bool:
	if not amends.has(id) or amends[id].state != "open":
		return false
	amends[id].state = "closed"
	amends[id].how = how
	amends[id].closed_at = SaveSystem.state.get("playtime", 0.0) if SaveSystem.state else 0.0
	annotate_followed(amends[id].victim if amends[id].victim != "" else id, "amends made: " + how)
	soul_changed.emit()
	return true


func amends_open() -> int:
	var n := 0
	for id in amends:
		if amends[id].state == "open":
			n += 1
	return n


func amends_state(id: String) -> String:
	return str(amends[id].state) if amends.has(id) else ""


## Snapshot for UI (HUD meter, codex/soul screen).
func soul_summary() -> Dictionary:
	return {"grace": in_grace(), "meter": meter(), "holy_aid": holy_aid(), "vice": vice(), "virtues": soul.virtues.duplicate(),
		"temptation": temptation(), "resistance": resistance(), "amends_open": amends_open(), "amends": amends.duplicate(true)}


# ---- condition helpers (callable from expressions) ------------------------

func trust(npc: String) -> float:
	return rep.get_value(npc, "trust")

func fear(npc: String) -> float:
	return rep.get_value(npc, "fear")

func gratitude(npc: String) -> float:
	return rep.get_value(npc, "gratitude")

func resentment(npc: String) -> float:
	return rep.get_value(npc, "resentment")

func attitude(npc: String) -> float:
	return rep.net(npc)

func standing(community: String) -> float:
	return rep.standing(community)

func can_forgive(npc: String) -> bool:
	return rep.can_forgive(npc)

func heard(npc: String, rumour_id: String) -> bool:
	return rep.has_heard(npc, rumour_id)

func heard_kind(npc: String, rumour_id: String) -> String:
	return rep.heard_kind(npc, rumour_id)

func alive(id: String) -> bool:
	return bool(_char(id).alive) if characters.has(id) else true

func dead(id: String) -> bool:
	return characters.has(id) and not bool(characters[id].alive)

func met(id: String) -> bool:
	return characters.has(id) and bool(characters[id].met)

func rel(id: String) -> int:
	return int(characters[id].rel) if characters.has(id) else 0

func fate(id: String) -> String:
	return str(characters[id].fate) if characters.has(id) else ""

func flag(id: String) -> bool:
	var v = flags.get(id, false)
	match typeof(v):
		TYPE_NIL: return false
		TYPE_BOOL: return v
		TYPE_INT, TYPE_FLOAT: return v != 0
		TYPE_STRING, TYPE_STRING_NAME: return v != ""
	return true

func flagv(id: String) -> Variant:
	return flags.get(id, 0)

func faction_standing(id: String) -> int:
	return int(factions[id].standing) if factions.has(id) else 0

func faction_state(id: String) -> String:
	return str(factions[id].state) if factions.has(id) else ""

func seen_ending(id: String) -> bool:
	return id in endings_seen


## Evaluates a condition string. Empty / null = true. Errors are reported and count as false.
func check(condition) -> bool:
	if condition == null:
		return true
	var src := str(condition).strip_edges()
	if src == "" or src == "true":
		return true
	var prepared: String = _expr_cache.get(src, "")
	if prepared == "":
		prepared = _quote_args(src)
		prepared = prepared.replace(" && ", " and ").replace(" || ", " or ")
		_expr_cache[src] = prepared
	var e := Expression.new()
	var names := PackedStringArray(["karma", "ngplus", "chapter", "difficulty", "flags"])
	if e.parse(prepared, names) != OK:
		push_warning("StoryState: bad condition '%s': %s" % [src, e.get_error_text()])
		return false
	var st: Dictionary = SaveSystem.state if SaveSystem.state else {}
	var result = e.execute([karma, int(st.get("ngplus", 0)), str(st.get("chapter", "")), str(st.get("difficulty", "")), flags], self, false)
	if e.has_execute_failed():
		push_warning("StoryState: condition failed '%s': %s" % [src, e.get_error_text()])
		return false
	return bool(result)


## Quotes bare identifiers inside helper calls: heard(widow, r1) -> heard("widow", "r1").
func _quote_args(src: String) -> String:
	var out := src
	for m in _helper_call.search_all(src):
		if not (m.get_string(1) in HELPERS):
			continue
		var args: PackedStringArray = []
		for a in m.get_string(2).split(","):
			var t := a.strip_edges()
			args.append("\"%s\"" % t if _ident.search(t) != null else t)
		out = out.replace(m.get_string(0), "%s(%s)" % [m.get_string(1), ", ".join(args)])
	return out


## First variant whose `when` holds; a variant without `when` is the default.
func pick_variant(variants: Array) -> Dictionary:
	var fallback := {}
	for v in variants:
		if not (v is Dictionary):
			continue
		if not v.has("when") or str(v.when) == "":
			if fallback.is_empty():
				fallback = v
			continue
		if check(v.when):
			return v
	return fallback


## Highest-priority ending whose condition holds (endings.json). {} if none.
func evaluate_ending() -> Dictionary:
	var best := {}
	var best_p := -INF
	for en in _endings:
		if check(en.get("condition", "")) and float(en.get("priority", 0)) > best_p:
			best_p = float(en.get("priority", 0))
			best = en
	return best


func set_endings(list: Array) -> void: ## tests / tools
	_endings = list
