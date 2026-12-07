class_name AreaBanner
extends Control
## Area-title banner (Belmont's Curse method: a painted scroll with gilded edges and filigree,
## small-caps serif title, unrolling in and rolling away). MERCY dress: an ultramarine scroll with
## gold-leaf edges, a textura display title, an italic subtitle, gilded rules that draw outward,
## and plain penwork corners. show_area("Monteriggioni", "Castle of the Commune of Siena").

signal finished

var title := ""
var subtitle := ""
var unroll := 0.0          ## 0..1 scroll width
var rules := 0.0           ## 0..1 rule draw-on
var text_a := 0.0
var glint := -1.0          ## travelling gold glint across the scroll (0..1, <0 off)
var body := MercyUI.ULTRA
var _tw: Tween

const W := 860.0
const H := 104.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	size = Vector2(W + 300, H + 110)
	position = Vector2(-size.x * 0.5, 96)
	visible = false


## Unroll, hold, roll away. Awaitable.
func show_area(p_title: String, p_sub := "", hold := 2.6, color := MercyUI.ULTRA) -> void:
	title = p_title
	subtitle = p_sub
	body = color
	visible = true
	unroll = 0.0
	rules = 0.0
	text_a = 0.0
	glint = -1.0
	modulate.a = 1.0
	if _tw:
		_tw.kill()
	_tw = create_tween().set_ignore_time_scale(true)
	_tw.tween_method(_set_unroll, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_method(_set_rules, 0.0, 1.0, 0.7).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_method(_set_text, 0.0, 1.0, 0.4).set_delay(0.38)
	_tw.tween_method(_set_glint, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_interval(maxf(0.2, hold - 0.9))
	_tw.tween_method(_set_text, 1.0, 0.0, 0.22)
	_tw.parallel().tween_method(_set_rules, 1.0, 0.0, 0.3)
	_tw.tween_method(_set_unroll, 1.0, 0.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func(): visible = false; finished.emit())
	await _tw.finished


## Static pose for captures/tests.
func pose(u: float, r: float, t: float) -> void:
	visible = true
	unroll = u
	rules = r
	text_a = t
	queue_redraw()


func _set_unroll(v: float) -> void:
	unroll = v
	queue_redraw()


func _set_rules(v: float) -> void:
	rules = v
	queue_redraw()


func _set_text(v: float) -> void:
	text_a = v
	queue_redraw()


func _set_glint(v: float) -> void:
	glint = v if v < 0.999 else -1.0
	queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.5
	var top := 34.0
	MercyUI.dusk_band(self, Rect2(cx - W * 0.75, top - 30, W * 1.5, H + 70), 0.45 * unroll)
	var u := clampf(unroll, 0.0, 1.1)
	var hw := W * 0.5 * u
	var r := Rect2(cx - hw, top, hw * 2.0, H)
	if hw > 4.0:
		# scroll body: ultramarine with a lighter centre band, gold-leaf edges, faint diaper pattern
		draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.45))
		MercyUI.vgrad(self, Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), body.darkened(0.35), body.lightened(0.08))
		MercyUI.vgrad(self, Rect2(r.position + Vector2(0, r.size.y * 0.5), Vector2(r.size.x, r.size.y * 0.5)), body.lightened(0.08), body.darkened(0.45))
		var step := 26.0
		var x := cx - floorf(hw / step) * step
		while x < cx + hw - 2:
			for yy in [top + 26.0, top + H - 26.0]:
				draw_circle(Vector2(x, yy), 1.6, Color(MercyUI.GOLD, 0.35))
			x += step
		for y in [top + 4.0, top + H - 4.0]:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), MercyUI.GOLD_DEEP, 7.0)
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), MercyUI.GOLD, 4.0)
			draw_line(Vector2(r.position.x, y - 1), Vector2(r.end.x, y - 1), Color(MercyUI.GOLD_HI, 0.8), 1.0)
		draw_line(Vector2(r.position.x, top + 12), Vector2(r.end.x, top + 12), Color(MercyUI.GOLD, 0.5), 1.0)
		draw_line(Vector2(r.position.x, top + H - 12), Vector2(r.end.x, top + H - 12), Color(MercyUI.GOLD, 0.5), 1.0)
		# travelling glint
		if glint >= 0.0:
			var gx := r.position.x + r.size.x * glint
			for k in 8:
				var a := 0.18 * (1.0 - k / 8.0)
				draw_line(Vector2(gx - k * 5, top + 2), Vector2(gx - k * 5 - 30, top + H - 2), Color(1, 0.95, 0.75, a), 5.0)
		# rolled ends (wooden-cored rolls with gilded caps)
		for s in [-1.0, 1.0]:
			var ex: float = cx + s * hw
			var roll := Rect2(ex - 13, top - 12, 26, H + 24)
			draw_rect(Rect2(roll.position + Vector2(3, 6), roll.size), Color(0, 0, 0, 0.4))
			MercyUI.vgrad(self, roll, body.darkened(0.15), body.darkened(0.6))
			draw_rect(Rect2(roll.position.x + 4, roll.position.y, 5, roll.size.y), Color(body.lightened(0.35), 0.7))
			draw_rect(roll, MercyUI.GOLD_DEEP, false, 2.0)
			for cy in [roll.position.y - 6, roll.end.y + 6]:
				draw_circle(Vector2(ex, cy), 9, MercyUI.GOLD_DEEP)
				draw_circle(Vector2(ex, cy), 7, MercyUI.GOLD)
				draw_circle(Vector2(ex - 2, cy - 2), 2.5, MercyUI.GOLD_HI)
	# filigree corners just outside the scroll, scaled by the unroll
	if u > 0.6:
		var k := clampf((u - 0.6) / 0.4, 0.0, 1.0)
		var s := 0.62 * k
		MercyUI.corner(self, Vector2(r.position.x - 28, top - 28), s, 1, 1, k)
		MercyUI.corner(self, Vector2(r.end.x + 28, top - 28), s, -1, 1, k)
		MercyUI.corner(self, Vector2(r.position.x - 28, top + H + 28), s, 1, -1, k)
		MercyUI.corner(self, Vector2(r.end.x + 28, top + H + 28), s, -1, -1, k)
	# title + subtitle
	if text_a > 0.01:
		var f := MercyUI.font("display")
		var fs := 62
		var ts := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var ty := top + H * 0.5 + fs * 0.32
		var spread := (1.0 - text_a) * 14.0
		draw_string(f, Vector2(cx - ts.x * 0.5 + 2, ty + 3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6 * text_a))
		draw_string_outline(f, Vector2(cx - ts.x * 0.5, ty - spread), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(MercyUI.GOLD_DEEP, text_a))
		draw_string(f, Vector2(cx - ts.x * 0.5, ty - spread), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(MercyUI.GOLD_HI.lerp(MercyUI.GOLD, 0.35), text_a))
		if subtitle != "":
			var fi := MercyUI.font("italic")
			var ss := fi.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
			var sy := top + H + 52
			draw_string(fi, Vector2(cx - ss.x * 0.5 + 1, sy + 2), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0, 0, 0, 0.7 * text_a))
			draw_string(fi, Vector2(cx - ss.x * 0.5, sy), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(MercyUI.CREAM, text_a))
	# gilded rules drawing outward from the subtitle
	if rules > 0.01:
		var ry := top + H + 64
		var len := 300.0 * MercyUI.ease_out_cubic(rules)
		MercyUI.rule(self, Vector2(cx - 14, ry), Vector2(cx - 14 - len, ry), 1.6)
		MercyUI.rule(self, Vector2(cx + 14, ry), Vector2(cx + 14 + len, ry), 1.6)
		MercyUI.lozenge(self, Vector2(cx, ry), 7, 6, MercyUI.VERMILION, MercyUI.GOLD)
