extends TestCase
## Every speaker in every dialogue file resolves to a real painted portrait (neutral + blink) under
## res://assets/portraits/<who>/, never the black silhouette fallback. Narration ids (DialogueBox.NO_PORTRAIT)
## show an empty slot instead. Also covers role speakers that stage scripts may add (captain, rider).

const EXTRA_SPEAKERS := ["captain", "rider", "shepherd", "ugolino", "vieri", "cecco"]
const HELMED := ["captain", "rider"]

func _dialogue_lines() -> Array:
	var out: Array = []
	for lang in DirAccess.get_directories_at("res://data/dialogue"):
		var dir := "res://data/dialogue/%s" % lang
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".json"):
				continue
			var data = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + f))
			if not (data is Dictionary):
				continue
			for scene in data:
				for ln in data[scene]:
					if ln is Dictionary:
						out.append({"file": "%s/%s" % [lang, f], "scene": scene, "line": ln})
	return out


func _check_speaker(who: String, expr: String, where: String) -> void:
	var p := DialogueBox.portrait_path(who, expr)
	check(p != "", "%s: speaker '%s' (%s) has no portrait file" % [where, who, expr])
	if p == "":
		return
	check(p.begins_with("res://assets/portraits/"), "%s: '%s' resolves outside the painted set: %s" % [where, who, p])
	check(not p.contains("silhouette"), "%s: '%s' resolves to the silhouette" % [where, who])
	check(ResourceLoader.exists(p), "%s: missing resource %s" % [where, p])
	var tex = load(p)
	check(tex is Texture2D and tex.get_width() >= 512, "%s: '%s' portrait is not a full-size bust: %s" % [where, who, p])
	if not (DialogueBox.PORTRAIT_ALIAS.get(who, who) in HELMED):   # closed great helms have no eyes to blink
		check(DialogueBox.blink_path(who, expr) != "", "%s: '%s' has no blink frame" % [where, who])


func test_every_dialogue_speaker_has_a_real_portrait() -> void:
	var lines := _dialogue_lines()
	check(lines.size() > 100, "dialogue data found (%d lines)" % lines.size())
	var seen := {}
	for e in lines:
		var ln: Dictionary = e.line
		var who := str(ln.get("speaker", ln.get("who", "")))
		var expr := str(ln.get("emotion", ln.get("expr", "neutral")))
		if who in DialogueBox.NO_PORTRAIT:
			check(str(ln.get("name", "")) == "", "%s %s: narration line '%s' must not carry a speaker name" % [e.file, e.scene, ln.get("id", "")])
			continue
		var key := who + "/" + expr
		if seen.has(key):
			continue
		seen[key] = true
		_check_speaker(who, expr, "%s %s" % [e.file, e.scene])
	check(seen.size() >= 10, "speaker/expression pairs checked: %d" % seen.size())


func test_role_speakers_have_portraits() -> void:
	for who in EXTRA_SPEAKERS + DialogueBox.PORTRAIT_ALIAS.keys():
		for expr in ["neutral", "anger", "fear", "grief", "resolve", "prayer"]:
			_check_speaker(who, expr, "role")


func test_portrait_for_never_returns_silhouette() -> void:
	var box := DialogueBox.new()
	add_child(box)
	for who in EXTRA_SPEAKERS:
		var tex := box.portrait_for(who, "anger")
		check(tex != null and not tex.resource_path.contains("silhouette"), "%s -> %s" % [who, tex.resource_path if tex else "null"])
	check(box.portrait_for("narrator", "neutral") == null, "narrator shows an empty slot")
	box.queue_free()
