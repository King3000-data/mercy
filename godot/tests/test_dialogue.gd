extends TestCase

func test_stable_ids_are_unique() -> void:
	var seen := {}
	var count := 0
	for scene in ["act1.tomas_sword", "act1.corrado_gate"]:
		for line in DialogueBox.lines_for(scene):
			check(not seen.has(line.id), "Duplicate line id: " + line.id)
			check(line.id.begins_with(scene + "."), "Stable scene-qualified id")
			check(line.has("speaker") and line.has("emotion"), "Voice-ready metadata")
			seen[line.id] = true
			count += 1
	eq(count, 10, "All slice dialogue lines in data")

func test_voice_convention() -> void:
	eq(DialogueBox.voice_path("act1.tomas_sword.004", "it"), "res://assets/audio/vo/it/act1.tomas_sword.004.ogg")

func test_text_fallback() -> void:
	eq(DialogueBox.lines_for("act1.tomas_sword", "missing").size(), 8)
