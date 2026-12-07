class_name MercyChoicePrompt
extends HBoxContainer
## Presentation only: gameplay still owns hold durations, cord checks, and consequences.
## No synthetic button presses, and opening this prompt cannot choose a moral action.
var plaques: Array[Control] = []
var glyphs: Array[ButtonGlyph] = []
var actions := ["pray", "interact", "heavy"]
var _fade: Tween

func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var plaque := DialogueBox.ChoicePlaque.new()
		plaque.custom_minimum_size = Vector2(280, 66)
		plaque.text = ["Spare · hold", "Bind · cord", "Strike · hold"][i]
		plaque.tone = ["mercy", "bind", "strike"][i]
		plaque.action = actions[i]
		add_child(plaque)
		plaques.append(plaque)
		var g := ButtonGlyph.make(actions[i], 32)
		g.position = Vector2(18, 16)
		plaque.add_child(g)
		glyphs.append(g)
	visible = false

func present(on: bool) -> void:
	if on == visible:
		return
	if _fade:
		_fade.kill()
	if not on:
		visible = false
		return
	visible = true
	modulate.a = 0.0
	_fade = create_tween().set_ignore_time_scale(true)
	_fade.tween_property(self, "modulate:a", 1.0, 0.28)

func _process(_delta: float) -> void:
	if not visible:
		return
	for i in glyphs.size():
		var down := Input.is_action_pressed(actions[i])
		plaques[i].focused = down
		if Input.is_action_just_pressed(actions[i]):
			glyphs[i].flash()
