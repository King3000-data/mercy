extends Node
## Off-screen real-render UI QA. A neutral test stage, NOT a gameplay/export screenshot.
## All panels/animations are production components. Never persists save changes.
var hud: SliceHud
var dialogue: DialogueBox
var out := "res://docs/shots/ui_round1"
func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): out = arg.trim_prefix("--shots=")
	run.call_deferred()
func delay(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(out.path_join(name + ".png"))
	print("UI_CAPTURE ", name, " result=", get_viewport().get_texture().get_image().save_png(path))
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var bg := ColorRect.new()
	bg.color = Color("45454c")
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var caption := MercyUI.label("MERCY · UI motion study · neutral test stage", "sc_medium", 22, Color("a6a2a0"))
	caption.position = Vector2(670, 485)
	add_child(caption)
	hud = SliceHud.new()
	add_child(hud)
	hud.vitals.set_values(6, 6, 0.72, 3, 3)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	await delay(0.3)
	print("UI_RECTS root=", dialogue.root.get_rect(), " panel=", dialogue.panel.get_rect(), " portrait=", dialogue.portrait_holder.get_rect())
	await shot("hud")
	hud._on_toast("{move} walk    {jump} jump    {attack} strike    {roll} evade", 4.0)
	await delay(0.4)
	await shot("tutorial")
	hud.vitals.set_values(3, 6, 0.5, 2, 3)
	await delay(0.09)
	await shot("hud_damage")
	await delay(0.7)
	hud.vitals.set_values(5, 6, 0.9, 2, 3)
	await delay(0.25)
	await shot("hud_heal")
	hud.show_area("Monteriggioni", "Castle of the Commune of Siena", 0.8)
	await delay(0.9)
	await shot("banner")
	await delay(2.0)
	hud.show_area("Porta Fiorentina", "The northern gate", 0.6)
	await delay(0.85)
	await shot("banner_gate")
	await delay(2.0)
	hud.show_area("Pieve di Santa Maria", "Monteriggioni", 0.6)
	await delay(0.85)
	await shot("banner_church")
	await delay(2.0)
	hud.mercy_hint(true)
	await delay(0.4)
	await shot("mercy_choices")
	hud.mercy_hint(false)
	dialogue.play([{"speaker":"tomas", "name":"Tomas", "text":"The road is not safe, pilgrim. Take this sword; use it to defend those who cannot defend themselves.", "emotion":"resolve"}])
	for i in 8:
		await delay(0.12)
		await shot("anim_%02d" % i)
	await delay(0.5)
	dialogue.advance()
	await delay(0.2)
	await shot("dialogue")
	print("UI_RECTS active panel=", dialogue.panel.get_rect(), " portrait=", dialogue.portrait_holder.get_rect())
	dialogue.advance()
	await delay(0.6)
	var menu := hud.pause_root as ManuscriptMenu
	menu.present()
	for i in ManuscriptMenu.TABS.size():
		menu.select_tab(i)
		await delay(0.4)
		await shot("menu_%02d_%s" % [i, ManuscriptMenu.TABS[i].to_snake_case()])
	menu.visible = false
	for who in ["elias", "tomas", "mira", "anselm", "corrado", "remnant"]:
		await dialogue.open(false)
		dialogue.say({"speaker":who, "name":who.capitalize(), "text":"The road to Rome lies before us.", "emotion":"neutral"})
		await delay(0.65)
		dialogue.advance()
		await delay(0.1)
		await shot("portrait_" + who)
		await dialogue.close()
	print("UI_QA_DONE")
	get_tree().quit()
