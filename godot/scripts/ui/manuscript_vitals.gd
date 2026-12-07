class_name ManuscriptVitals
extends Control
## Round 2 HUD: an illuminated-manuscript vitals plate, drawn in code (original design).
## Vellum leaf with ruled margins and red/blue penwork filigree; a gilded historiated initial
## roundel (a cross pattée in burnished gold on lapis) anchors the left. Health is a vermilion
## band in a gilded frame with trefoil terminals; stamina is a thin ochre rule beneath; holy water
## is a row of lead pilgrim ampullae (filled = blue water, spent = empty outline).
const VELLUM := Color(0.90, 0.83, 0.68)
const VELLUM_DARK := Color(0.70, 0.58, 0.42)
const INK := Color(0.16, 0.10, 0.08)
const VERMILION := Color(0.74, 0.16, 0.10)
const LAPIS := Color(0.15, 0.24, 0.55)
const GOLD := Color(0.93, 0.74, 0.32)
const GOLD_DARK := Color(0.55, 0.38, 0.14)
var hp := 1.0
var hp_shown := 1.0
var hp_max := 100.0
var stamina := 1.0
var flasks := 3
var max_flasks := 3
var font: Font
var _t := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(560, 150)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_values(p_hp: float, p_max: float, p_stam: float, p_flasks: int, p_max_flasks: int) -> void:
	hp_max = maxf(p_max, 1.0)
	hp = clampf(p_hp / hp_max, 0.0, 1.0)
	stamina = clampf(p_stam / 100.0 if p_stam > 1.0 else p_stam, 0.0, 1.0)
	flasks = p_flasks
	max_flasks = p_max_flasks
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	var before := hp_shown
	hp_shown = move_toward(hp_shown, hp, delta * (0.35 if hp_shown > hp else 2.0))
	if before != hp_shown:
		queue_redraw()

func _draw() -> void:
	var w := size.x
	# vellum leaf with a soft deckled shadow
	draw_rect(Rect2(6, 8, w - 6, 140), Color(0, 0, 0, 0.35))
	var leaf := PackedVector2Array([Vector2(60, 2), Vector2(w - 8, 6), Vector2(w - 2, 70), Vector2(w - 10, 136), Vector2(64, 140), Vector2(58, 72)])
	draw_colored_polygon(leaf, VELLUM)
	for i in 6:   # foxing / age
		draw_circle(Vector2(90 + i * 78, 20 + (i * 37) % 100), 9 + (i % 3) * 5, Color(VELLUM_DARK, 0.10))
	draw_polyline(leaf + PackedVector2Array([leaf[0]]), Color(VELLUM_DARK, 0.9), 2.0)
	# ruled margins in red ink
	draw_line(Vector2(140, 14), Vector2(w - 18, 14), Color(VERMILION, 0.55), 1.0)
	draw_line(Vector2(140, 126), Vector2(w - 18, 126), Color(VERMILION, 0.55), 1.0)
	# penwork filigree: alternating red and blue flourishes along the bottom margin
	var x := 150.0
	var k := 0
	while x < w - 30:
		var c := VERMILION if k % 2 == 0 else LAPIS
		_flourish(Vector2(x, 131), c)
		x += 26
		k += 1
	# health band
	var hb := Rect2(150, 30, w - 190, 30)
	draw_rect(hb.grow(5), GOLD_DARK)
	draw_rect(hb.grow(3), GOLD)
	draw_rect(hb.grow(1), INK)
	draw_rect(hb, Color(0.22, 0.08, 0.07))
	if hp_shown > hp:
		draw_rect(Rect2(hb.position, Vector2(hb.size.x * hp_shown, hb.size.y)), Color(0.95, 0.78, 0.55))
	var fill := Rect2(hb.position, Vector2(hb.size.x * hp, hb.size.y))
	draw_rect(fill, VERMILION)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, 8)), Color(0.92, 0.36, 0.24))   # lit upper stroke
	for i in range(1, 10):   # diaper pattern ticks, like a pen-ruled border
		var tx := hb.position.x + hb.size.x * i / 10.0
		draw_line(Vector2(tx, hb.position.y + 2), Vector2(tx, hb.end.y - 2), Color(INK, 0.35), 1.0)
	_trefoil(Vector2(hb.end.x + 14, hb.get_center().y), GOLD)
	# stamina: ochre rule
	var sb := Rect2(150, 70, (w - 190) * 0.8, 7)
	draw_rect(sb.grow(2), Color(INK, 0.7))
	draw_rect(Rect2(sb.position, Vector2(sb.size.x * stamina, sb.size.y)), Color(0.80, 0.62, 0.26))
	# holy water ampullae
	for i in max_flasks:
		_ampulla(Vector2(166 + i * 42, 106), i < flasks)
	if font:
		draw_string(font, Vector2(170 + max_flasks * 42, 114), "Aqua benedicta", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
		draw_string(font, Vector2(w - 120, 92), "%d / %d" % [roundi(hp * hp_max), roundi(hp_max)], HORIZONTAL_ALIGNMENT_RIGHT, 90, 20, Color(INK, 0.85))
	# gilded roundel with a cross pattée (left anchor)
	var cc := Vector2(72, 72)
	draw_circle(cc + Vector2(3, 4), 64, Color(0, 0, 0, 0.4))
	draw_circle(cc, 64, GOLD_DARK)
	draw_circle(cc, 60, GOLD)
	draw_circle(cc, 52, LAPIS)
	for i in 12:   # white penwork dots on the lapis
		var a := TAU * i / 12.0 + 0.26
		draw_circle(cc + Vector2(cos(a), sin(a)) * 45, 2.2, Color(0.92, 0.9, 0.82))
	var glint := 0.85 + 0.15 * sin(_t * 1.7)
	for r in 4:
		var a := PI * 0.5 * r
		var dir := Vector2(cos(a), sin(a))
		var perp := Vector2(-dir.y, dir.x)
		var arm := PackedVector2Array([cc + perp * 6, cc + dir * 38 + perp * 17, cc + dir * 38 - perp * 17, cc - perp * 6])
		draw_colored_polygon(arm, GOLD * Color(glint, glint, glint))
		draw_polyline(arm + PackedVector2Array([arm[0]]), GOLD_DARK, 1.5)
	draw_circle(cc, 7, VERMILION)
	draw_arc(cc, 60, 0, TAU, 48, INK, 2.0)

func _flourish(p: Vector2, c: Color) -> void:
	draw_arc(p + Vector2(0, -3), 6, PI * 0.1, PI * 1.1, 8, c, 1.4)
	draw_arc(p + Vector2(10, 3), 6, PI * 1.1, PI * 2.1, 8, c, 1.4)
	draw_circle(p + Vector2(5, 0), 1.6, c)

func _trefoil(p: Vector2, c: Color) -> void:
	for i in 3:
		var a := -PI * 0.5 + TAU * i / 3.0
		draw_circle(p + Vector2(cos(a), sin(a)) * 7, 7, GOLD_DARK)
		draw_circle(p + Vector2(cos(a), sin(a)) * 7, 5.5, c)
	draw_circle(p, 4, VERMILION)

func _ampulla(p: Vector2, full: bool) -> void:
	# lead pilgrim flask: round body, neck, two little handles
	var body := 13.0
	draw_circle(p + Vector2(0, 4), body + 2, INK)
	draw_circle(p + Vector2(0, 4), body, Color(0.55, 0.56, 0.58) if full else VELLUM)
	if full:
		draw_circle(p + Vector2(0, 6), body - 4, Color(0.30, 0.52, 0.86))
		draw_circle(p + Vector2(-4, 2), 3, Color(0.85, 0.93, 1.0))
	draw_rect(Rect2(p + Vector2(-4, -18), Vector2(8, 10)), INK)
	draw_rect(Rect2(p + Vector2(-3, -17), Vector2(6, 9)), Color(0.55, 0.56, 0.58) if full else VELLUM)
	draw_arc(p + Vector2(-9, -8), 5, PI * 0.5, PI * 1.5, 6, INK, 2.0)
	draw_arc(p + Vector2(9, -8), 5, -PI * 0.5, PI * 0.5, 6, INK, 2.0)
	# tiny incised cross on the body
	draw_line(p + Vector2(0, -1), p + Vector2(0, 9), INK, 1.5)
	draw_line(p + Vector2(-4, 4), p + Vector2(4, 4), INK, 1.5)
