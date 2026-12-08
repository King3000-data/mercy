class_name StoryDates
extends RefCounted
## Data-driven story dates and ages (data/story/story_dates.json). Callers pass a fallback so a
## missing key never blanks a title card.

const PATH := "res://data/story/story_dates.json"
static var _d: Dictionary = {}


static func data() -> Dictionary:
	if _d.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_d = parsed if parsed is Dictionary else {"prologue": {}, "ages": {}}
	return _d


static func prologue(key: String, fallback := "") -> String:
	return str(data().get("prologue", {}).get(key, fallback))


static func age(who: String, fallback := 0) -> int:
	return int(data().get("ages", {}).get(who, fallback))


static func time_skip(key: String, fallback := "") -> String:
	data()
	return str((data().get("time_skip", {}) as Dictionary).get(key, fallback))
