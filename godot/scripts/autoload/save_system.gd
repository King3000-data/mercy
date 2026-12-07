extends Node
## SaveSystem (autoload).
##
## Two stores:
##  1. Settings  — user://settings.json, flat dotted keys (quality, volumes, bindings, accessibility).
##               `get_value` / `set_value`, coalesced writes.
##  2. Game state — `state` (Dictionary) for the run in progress, persisted to 20 slots:
##       user://saves/slot_NN/{auto,manual}.json  + .png thumbnail  (+ .bak previous copy)
##     Each file = {"version", "meta": {...}, "state": {...}}; `migrate()` upgrades old versions.
##     Writes are atomic (temp file then rename) through a SaveBackend, so console / Steam Cloud
##     storage can replace FileSaveBackend without touching gameplay code.
##     state.story is StoryState.to_dict() (flags, characters, factions, karma, consequence log).
##
## Checkpoints (shrines / wayside crosses) call `checkpoint(...)` which autosaves the active slot.
## New Game+ carries the keys listed in res://data/ngplus_carry.json (data-driven; DESIGN owns the
## rules in docs/design/16-menus-and-saves.md + 08-difficulty).

signal saved(slot: int, kind: String)
signal loaded(slot: int, kind: String)

const FORMAT_VERSION := 2
const SLOT_COUNT := 20
const SAVE_ROOT := "user://saves"
const SETTINGS_PATH := "user://settings.json"
const CARRY_PATH := "res://data/ngplus_carry.json"

var backend: SaveBackend = FileSaveBackend.new()
var settings: Dictionary = {}
var state: Dictionary = {}
var active_slot := 1
var save_root := SAVE_ROOT ## tests point this at a scratch folder

var _dirty := false
var _flush_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	state = fresh_state("normal", 0)


# =========================================================================
# settings
# =========================================================================

func _load_settings() -> void:
	settings = {}
	var bytes := backend.read_bytes(SETTINGS_PATH)
	if not bytes.is_empty():
		var parsed = JSON.parse_string(bytes.get_string_from_utf8())
		if parsed is Dictionary:
			settings = parsed


func get_value(key: String, default: Variant = null) -> Variant:
	return settings.get(key, default)


func set_value(key: String, value: Variant) -> void:
	settings[key] = value
	_dirty = true
	_flush_t = 0.5


func _process(delta: float) -> void:
	if _dirty:
		_flush_t -= delta
		if _flush_t <= 0.0:
			flush_settings()
	if not get_tree().paused and Game.in_run:
		state.playtime = float(state.get("playtime", 0.0)) + delta


func flush_settings() -> void:
	_dirty = false
	backend.write_bytes(SETTINGS_PATH, JSON.stringify(settings, "\t").to_utf8_buffer())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _dirty:
			flush_settings()


# =========================================================================
# game state
# =========================================================================

func fresh_state(difficulty: String, ngplus: int) -> Dictionary:
	return {
		"chapter": "Prologue",
		"location": "The church of Santa Maria Assunta",
		# Shown in save metadata. Placeholder until docs/design/12-liturgical-calendar.md fixes the
		# definitive date; levels overwrite it from LevelData.date_label.
		"date_label": "Holy Week, 1300",
		"playtime": 0.0,
		"difficulty": difficulty,
		"ngplus": ngplus,
		"progression": {"stats": {"max_hp": 6, "max_flasks": 3}, "skills": [], "weapons": ["staff"], "armour": [], "upgrades": [], "codex": []},
		"checkpoint": {},
		"story": {},
	}


func new_game(slot: int, difficulty: String) -> void:
	active_slot = clampi(slot, 1, SLOT_COUNT)
	state = fresh_state(difficulty, 0)
	StoryState.reset()


## Starts NG+ from a finished state: carries the data-driven key list, bumps the tier.
## Story state (flags, deaths, endings seen) does NOT carry unless listed in the carry file.
func new_game_plus(from_state: Dictionary, slot: int, difficulty: String) -> void:
	var tier := int(from_state.get("ngplus", 0)) + 1
	var next := fresh_state(difficulty, tier)
	for path in carry_list():
		var v = get_path_value(from_state, path)
		if v != null:
			set_path_value(next, path, v.duplicate(true) if (v is Dictionary or v is Array) else v)
	active_slot = clampi(slot, 1, SLOT_COUNT)
	state = next
	StoryState.reset()
	if next.story is Dictionary and not next.story.is_empty():
		StoryState.from_dict(next.story)


func carry_list() -> PackedStringArray:
	var out: PackedStringArray = []
	if FileAccess.file_exists(CARRY_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(CARRY_PATH))
		if parsed is Dictionary:
			for p in parsed.get("carry", []):
				out.append(str(p))
	return out


static func get_path_value(d: Dictionary, path: String):
	var cur = d
	for part in path.split("."):
		if cur is Dictionary and cur.has(part):
			cur = cur[part]
		else:
			return null
	return cur


static func set_path_value(d: Dictionary, path: String, v) -> void:
	var parts := path.split(".")
	var cur: Dictionary = d
	for i in parts.size() - 1:
		if not cur.has(parts[i]) or not (cur[parts[i]] is Dictionary):
			cur[parts[i]] = {}
		cur = cur[parts[i]]
	cur[parts[parts.size() - 1]] = v


# =========================================================================
# slots
# =========================================================================

func slot_dir(slot: int) -> String:
	return "%s/slot_%02d" % [save_root, slot]


func slot_path(slot: int, kind: String) -> String:
	return "%s/%s.json" % [slot_dir(slot), kind]


func build_meta() -> Dictionary:
	var k := StoryState.karma
	return {
		"chapter": state.get("chapter", ""), "location": state.get("location", ""), "date_label": state.get("date_label", ""),
		"playtime": state.get("playtime", 0.0), "difficulty": state.get("difficulty", "normal"), "ngplus": state.get("ngplus", 0),
		"karma": {"mercy": int(k.get("mercy", 0)), "exec": int(k.get("exec", 0))},
		"saved_unix": Time.get_unix_time_from_system(), "saved_text": Time.get_datetime_string_from_system(false, true),
	}


## kind = "auto" | "manual". thumbnail: optional Image (captured from the viewport before menus draw).
func save_slot(slot: int, kind: String, thumbnail: Image = null) -> bool:
	slot = clampi(slot, 1, SLOT_COUNT)
	state["story"] = StoryState.to_dict()
	var doc := {"version": FORMAT_VERSION, "meta": build_meta(), "state": state}
	var ok := backend.write_bytes(slot_path(slot, kind), JSON.stringify(doc, "\t").to_utf8_buffer())
	if ok and thumbnail:
		var img := thumbnail.duplicate() as Image
		img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
		backend.write_bytes("%s/%s.png" % [slot_dir(slot), kind], img.save_png_to_buffer())
	if ok:
		saved.emit(slot, kind)
	return ok


func read_doc(slot: int, kind: String) -> Dictionary:
	var path := slot_path(slot, kind)
	for p in [path, path + ".bak"]: # fall back to the backup copy if the main file is damaged
		var bytes := backend.read_bytes(p)
		if bytes.is_empty():
			continue
		var parsed = JSON.parse_string(bytes.get_string_from_utf8())
		if parsed is Dictionary and parsed.has("state"):
			return migrate(parsed)
	return {}


func load_slot(slot: int, kind: String) -> bool:
	var doc := read_doc(slot, kind)
	if doc.is_empty():
		return false
	var base := fresh_state(doc.state.get("difficulty", "normal"), int(doc.state.get("ngplus", 0)))
	base.merge(doc.state, true)
	state = base
	active_slot = slot
	StoryState.reset()
	if state.story is Dictionary:
		StoryState.from_dict(state.story)
	loaded.emit(slot, kind)
	return true


func slot_thumbnail(slot: int, kind: String) -> Texture2D:
	var bytes := backend.read_bytes("%s/%s.png" % [slot_dir(slot), kind])
	if bytes.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	return ImageTexture.create_from_image(img)


## Metadata for the load screen: [{slot, auto: meta|null, manual: meta|null}] x 20
func list_slots() -> Array:
	var out: Array = []
	for i in range(1, SLOT_COUNT + 1):
		var e := {"slot": i, "auto": null, "manual": null}
		for kind in ["auto", "manual"]:
			var d := read_doc(i, kind)
			if not d.is_empty():
				e[kind] = d.meta
		out.append(e)
	return out


## Most recent save across all slots (Continue): {slot, kind} or {}.
func latest() -> Dictionary:
	var best := {}
	var best_t := -1.0
	for e in list_slots():
		for kind in ["auto", "manual"]:
			if e[kind] and float(e[kind].get("saved_unix", 0)) > best_t:
				best_t = float(e[kind].saved_unix)
				best = {"slot": e.slot, "kind": kind}
	return best


func delete_slot(slot: int) -> void:
	for kind in ["auto", "manual"]:
		backend.remove(slot_path(slot, kind))
		backend.remove("%s/%s.png" % [slot_dir(slot), kind])


## Shrine / wayside cross: store the respawn point and autosave the active slot.
func checkpoint(level_id: String, branch: String, s: float, name: String, thumbnail: Image = null) -> void:
	state["checkpoint"] = {"level": level_id, "branch": branch, "s": s, "name": name}
	save_slot(active_slot, "auto", thumbnail)


## Version upgrades. v1 = the prototype-style flat file (karma at top level, no meta).
static func migrate(doc: Dictionary) -> Dictionary:
	var v := int(doc.get("version", 1))
	if v < 2:
		var st: Dictionary = doc.get("state", {})
		var story: Dictionary = st.get("story", {})
		if doc.has("karma") and not story.has("karma"):
			story["karma"] = doc.karma
		if st.has("karma") and not story.has("karma"):
			story["karma"] = st.karma
			st.erase("karma")
		st["story"] = story
		doc["state"] = st
		if not doc.has("meta"):
			doc["meta"] = {"chapter": st.get("chapter", "?"), "playtime": st.get("playtime", 0.0), "saved_unix": 0}
		doc["version"] = 2
	return doc
