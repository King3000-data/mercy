class_name TutorialPlaque
extends PanelContainer
## Fading manuscript instruction card. Caller text may carry semantic tokens or legacy [glyphs].
var row: PromptRow
var _age := 0.0
var _hold := 4.0
var _started_usec := 0
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.045, 0.028, 0.94)
	box.border_color = MercyUI.GOLD
	box.set_border_width_all(1)
	box.content_margin_left = 32
	box.content_margin_right = 32
	box.content_margin_top = 20
	box.content_margin_bottom = 20
	add_theme_stylebox_override("panel", box)
	row = PromptRow.new()
	row.font_size = 28
	row.glyph_px = 36.0
	add_child(row)
	visible = false
func present(text: String, seconds := 4.0) -> void:
	row.set_text(text, false)
	visible = true
	_age = 0.0
	_started_usec = Time.get_ticks_usec()
	_hold = maxf(seconds, 1.0)
	modulate.a = 0.0
	scale = Vector2(0.98, 0.85)
	pivot_offset = Vector2(size.x * 0.5, size.y)
	set_process(true)

func _process(_delta: float) -> void:
	if not visible: return
	_age = float(Time.get_ticks_usec() - _started_usec) / 1000000.0
	var entering := clampf(_age / 0.22, 0.0, 1.0)
	var leaving := clampf((_age - 0.3 - _hold) / 0.35, 0.0, 1.0)
	modulate.a = entering * (1.0 - leaving)
	scale = Vector2(0.98, 0.85).lerp(Vector2.ONE, MercyUI.ease_out_cubic(clampf(_age / 0.3, 0.0, 1.0)))
	if leaving >= 1.0:
		hide()
		set_process(false)

