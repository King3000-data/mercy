extends TestCase
## SaveSystem: 20 slots, auto/manual, metadata, thumbnail, atomic write + backup, migration,
## checkpoint, NG+ carry-over, story serialized in saves.

const ROOT := "user://test_saves"


func before_each() -> void:
	_wipe(ROOT)
	SaveSystem.save_root = ROOT
	SaveSystem.new_game(1, "normal")


func after_each() -> void:
	_wipe(ROOT)
	SaveSystem.save_root = SaveSystem.SAVE_ROOT


func _wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_wipe(dir + "/" + sub)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)


func test_slot_paths() -> void:
	eq(SaveSystem.slot_path(7, "auto"), ROOT + "/slot_07/auto.json")
	eq(SaveSystem.SLOT_COUNT, 20)


func test_save_load_roundtrip_with_meta_and_thumb() -> void:
	SaveSystem.state.chapter = "Act I"
	SaveSystem.state.playtime = 3725.0
	StoryState.record_mercy("s1", "soldier", "", "road", "spared")
	StoryState.kill("tomas", "slain")
	var img := Image.create(64, 36, false, Image.FORMAT_RGB8)
	img.fill(Color(0.2, 0.3, 0.5))
	check(SaveSystem.save_slot(3, "manual", img), "save ok")
	check(FileAccess.file_exists(ROOT + "/slot_03/manual.png"), "thumbnail written")
	check(not FileAccess.file_exists(ROOT + "/slot_03/manual.json.tmp"), "no temp left")
	SaveSystem.new_game(1, "pilgrim")
	check(StoryState.alive("tomas"))
	check(SaveSystem.load_slot(3, "manual"))
	eq(SaveSystem.state.chapter, "Act I")
	check(StoryState.dead("tomas"), "story restored")
	eq(int(StoryState.karma.mercy), 1)
	var meta: Dictionary = SaveSystem.list_slots()[2].manual
	eq(meta.chapter, "Act I")
	eq(int(meta.karma.mercy), 1)
	check(meta.has("date_label") and meta.has("difficulty") and meta.has("ngplus") and meta.has("playtime"))
	var tex := SaveSystem.slot_thumbnail(3, "manual")
	check(tex != null and tex.get_width() == 320, "thumb 320 wide")


func test_backup_and_corruption_fallback() -> void:
	SaveSystem.state.chapter = "first"
	SaveSystem.save_slot(2, "auto")
	SaveSystem.state.chapter = "second"
	SaveSystem.save_slot(2, "auto")
	check(FileAccess.file_exists(ROOT + "/slot_02/auto.json.bak"), "backup kept")
	var f := FileAccess.open(ROOT + "/slot_02/auto.json", FileAccess.WRITE)
	f.store_string("{ corrupted")
	f.close()
	check(SaveSystem.load_slot(2, "auto"), "falls back to .bak")
	eq(SaveSystem.state.chapter, "first")


func test_latest_and_delete() -> void:
	SaveSystem.save_slot(5, "manual")
	await get_tree().create_timer(1.1).timeout
	SaveSystem.save_slot(9, "auto")
	var l := SaveSystem.latest()
	eq(int(l.slot), 9)
	eq(l.kind, "auto")
	SaveSystem.delete_slot(9)
	eq(int(SaveSystem.latest().slot), 5)


func test_checkpoint_autosaves() -> void:
	SaveSystem.active_slot = 4
	SaveSystem.checkpoint("act1", "road", 12.5, "Wayside cross")
	check(SaveSystem.load_slot(4, "auto"))
	eq(SaveSystem.state.checkpoint.branch, "road")
	near(float(SaveSystem.state.checkpoint.s), 12.5, 0.001)


func test_migration_v1() -> void:
	var d := SaveSystem.migrate({"karma": {"mercy": 2, "exec": 1}, "state": {"chapter": "Prologue"}})
	eq(int(d.version), 2)
	eq(int(d.state.story.karma.mercy), 2)
	check(d.has("meta"))


func test_ngplus_carry() -> void:
	SaveSystem.state.progression.weapons = ["staff", "sword"]
	SaveSystem.state.progression.codex = ["santa_maria_assunta"]
	StoryState.kill("tomas", "slain")
	var finished := SaveSystem.state.duplicate(true)
	SaveSystem.new_game_plus(finished, 6, "penitent")
	eq(int(SaveSystem.state.ngplus), 1)
	eq(SaveSystem.state.difficulty, "penitent")
	eq(SaveSystem.state.progression.weapons, ["staff", "sword"])
	eq(SaveSystem.state.progression.codex, ["santa_maria_assunta"])
	check(StoryState.alive("tomas"), "story does not carry by default")
	SaveSystem.new_game_plus(SaveSystem.state.duplicate(true), 6, "normal")
	eq(int(SaveSystem.state.ngplus), 2, "tier counter")
	check(SaveSystem.carry_list().size() >= 6, "carry list from data")


func test_settings_store() -> void:
	SaveSystem.set_value("test.key", 42)
	eq(SaveSystem.get_value("test.key"), 42)
	SaveSystem.settings.erase("test.key")
