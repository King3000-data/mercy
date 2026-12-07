extends "res://scripts/ui/tools/ui_capture.gd"
## UI QA in the REAL level. Fresh in-memory state; does not save, warp a user's save, or export.
func run() -> void:
	out = "res://docs/shots/ui_live"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	SaveSystem.new_game(1, "normal")
	StoryState.set_flag("slice_intro_seen")
	StoryState.set_flag("slice_tomas_done")
	var level := preload("res://scenes/slice/slice_level.tscn").instantiate()
	add_child(level)
	level.busy = true
	level.player.set_cutscene(true)
	level.player.u = 69.0
	level.player.y = level.ground_at(69.0, 0, 0)
	level.player._place()
	level.cam_u = 69.0
	level.clock.set_meta("frozen", true)
	hud = level.hud
	dialogue = level.dialogue
	await delay(1.5)
	await shot("hud_world")
	hud._on_toast("{move} walk    {jump} jump    {attack} strike    {roll} evade", 8.0)
	await delay(1.0)
	for i in 120:
		if hud.tutorial.modulate.a >= 0.99 or not hud.tutorial.visible: break
		await get_tree().process_frame
	print("TUTORIAL alpha=", hud.tutorial.modulate, " row=", hud.tutorial.row.modulate, " elapsed=", hud.tutorial._age, " scale=", Engine.time_scale)
	await shot("tutorial_world")
	dialogue.play_scene("act1.tomas_sword")
	await delay(2.0)
	dialogue.advance()
	await delay(0.2)
	print("NAME alpha=", dialogue.name_lbl.modulate, " ribbon=", dialogue.name_ribbon.modulate, " ink=", dialogue.name_ribbon.amount, " panel=", dialogue.panel.modulate)
	await shot("tomas_dialogue_world")
	for i in 8:
		dialogue.advance()
		await delay(0.3)
		if dialogue.typing: dialogue.advance()
		await delay(0.1)
	await dialogue.close()
	var menu := hud.pause_root as ManuscriptMenu
	menu.present(level)
	await delay(0.5)
	await shot("map_world")
	menu.hide()
	# Capture close as well as open: persistent letterbox/prompt leakage is a regression.
	await delay(0.3)
	await shot("after_dialogue_world")
	Game.in_run = false
	Game.player = null
	Game.level = null
	Game.camera = null
	level.queue_free()
	for i in 4: await get_tree().process_frame
	print("UI_LIVE_DONE")
	get_tree().quit()
