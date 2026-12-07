class_name MercyUI
extends RefCounted
## Shared look for every MERCY screen: a Sienese c.1300 illuminated-manuscript palette (gold leaf,
## ultramarine/lapis, vermilion, parchment, iron-gall ink), the three OFL type families and the
## ornament drawing kit (tapered pen strokes, gilded rules, filigree corners, a plain Latin cross,
## quatrefoils, ribbons). Method follows Belmont's Curse (thin gilded line-work over dark painted
## panels, small-caps serif names, ribbon banners); every shape here is original.

# ---------------------------------------------------------------- palette
const GOLD := Color("d9b25a")
const GOLD_HI := Color("f7e3a3")
const GOLD_DK := Color("8a5f24")
const GOLD_DEEP := Color("3d2710")
const ULTRA := Color("1f3f94")
const ULTRA_HI := Color("5b8be0")
const ULTRA_DK := Color("0d1c4a")
const VERMILION := Color("c3341f")
const VERM_HI := Color("ef6a43")
const VERM_DK := Color("5e1209")
const PARCHMENT := Color("e9d7b0")
const PARCH_DK := Color("b99c6c")
const INK := Color("24170e")
const UMBER := Color("1b130d")
const CREAM := Color("f0e4c6")
const SHADOW := Color(0, 0, 0, 0.55)



## Sanitize tiny animated geometry before either native renderer sees it.
static func safe_polygon(points: PackedVector2Array) -> PackedVector2Array:
	var cleaned := PackedVector2Array()
	for point in points:
		if not point.is_finite():
			return PackedVector2Array()
		if cleaned.is_empty() or point.distance_squared_to(cleaned[-1]) > 0.0001:
			cleaned.append(point)
	if cleaned.size() > 2 and cleaned[0].distance_squared_to(cleaned[-1]) < 0.0001:
		cleaned.remove_at(cleaned.size() - 1)
	if cleaned.size() < 3:
		return PackedVector2Array()
	if Geometry2D.is_polygon_clockwise(cleaned):
		cleaned.reverse()
	if Geometry2D.triangulate_polygon(cleaned).is_empty():
		return PackedVector2Array()
	return cleaned

static func fill_polygon(ci: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	var cleaned := safe_polygon(points)
	if not cleaned.is_empty():
		ci.draw_colored_polygon(cleaned, color)

# ---------------------------------------------------------------- type
## display: Grenze Gotisch (a textura-derived Gothic, OFL); body: Alegreya (calligraphic serif, OFL);
## names/tabs: Alegreya SC (true small capitals, OFL). Credits in godot/CREDITS.md.
static var _fonts := {}

static func font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var f: Font
	match kind:
		"display":
			var v := FontVariation.new()
			v.base_font = load("res://assets/fonts/title.ttf")
			v.variation_opentype = {"wght": 640}
			f = v
		"body":
			var v2 := FontVariation.new()
			v2.base_font = load("res://assets/fonts/Alegreya-Variable.ttf")
			v2.variation_opentype = {"wght": 470}
			f = v2
		"italic":
			var v3 := FontVariation.new()
			v3.base_font = load("res://assets/fonts/Alegreya-Italic-Variable.ttf")
			v3.variation_opentype = {"wght": 450}
			f = v3
		"sc":
			f = load("res://assets/fonts/AlegreyaSC-Bold.ttf")
		"sc_medium":
			f = load("res://assets/fonts/AlegreyaSC-Medium.ttf")
		"fraktur":
			f = load("res://assets/fonts/UnifrakturMaguntia-Book.ttf")
		_:
			f = ThemeDB.fallback_font
	_fonts[kind] = f
	return f


static func label(text: String, kind := "body", size := 28, color := CREAM, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.85))
		l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------------------------------------------------------------- easing helpers
static func ease_out_back(t: float, s := 1.5) -> float:
	t -= 1.0
	return t * t * ((s + 1.0) * t + s) + 1.0


static func ease_out_cubic(t: float) -> float:
	t = clampf(t, 0.0, 1.0) - 1.0
	return t * t * t + 1.0


static func ease_in_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# ---------------------------------------------------------------- ornament kit
## Tapered pen stroke: polygon strip from width w0 to w1 along pts (like a quill's swelling line).
static func stroke(ci: CanvasItem, pts: PackedVector2Array, w0: float, w1: float, col: Color) -> void:
	var n := pts.size()
	if n < 2:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		var t := float(i) / float(n - 1)
		var w := lerpf(w0, w1, t) * 0.5
		var d: Vector2
		if i == 0:
			d = pts[1] - pts[0]
		elif i == n - 1:
			d = pts[i] - pts[i - 1]
		else:
			d = pts[i + 1] - pts[i - 1]
		var nrm := d.normalized().orthogonal() * w
		left.append(pts[i] + nrm)
		right.append(pts[i] - nrm)
	right.reverse()
	var poly := left + right
	if Geometry2D.triangulate_polygon(poly).is_empty():
		ci.draw_polyline(pts, col, maxf(w0, w1), true)
		return
	fill_polygon(ci, poly, col)


## Three-pass gilding of a stroke: dark bole under, gold body, pale burnish on the upper side.
static func gild(ci: CanvasItem, pts: PackedVector2Array, w0: float, w1: float, glow := 1.0) -> void:
	stroke(ci, _offset(pts, Vector2(0, 1.5)), w0 + 2.2, w1 + 2.2, Color(GOLD_DEEP, 0.9))
	stroke(ci, pts, w0, w1, GOLD.lerp(GOLD_HI, 0.15 * glow))
	if maxf(w0, w1) > 2.2:
		stroke(ci, _offset(pts, Vector2(-0.4, -0.6)), w0 * 0.35, w1 * 0.35, Color(GOLD_HI, 0.75 * glow))


static func _offset(pts: PackedVector2Array, o: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + o)
	return out


## Archimedean curl (used for penwork tendrils): from angle a0 turning `turns`, radius r0 -> r1.
static func curl(c: Vector2, r0: float, r1: float, a0: float, turns: float, steps := 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var a := a0 + TAU * turns * t
		var r := lerpf(r0, r1, t)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, steps := 18) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var u := 1.0 - t
		pts.append(a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t)
	return pts


## Gilded straight rule with a hair-line shadow.
static func rule(ci: CanvasItem, a: Vector2, b: Vector2, w := 2.0, col := GOLD) -> void:
	ci.draw_line(a + Vector2(0, 1.5), b + Vector2(0, 1.5), Color(GOLD_DEEP, 0.85), w + 1.5, true)
	ci.draw_line(a, b, col, w, true)


## Filigree corner: two penwork tendrils curling into the corner plus a trefoil bud. `sx`,`sy` = ±1
## orient it (1,1 = top-left corner, tendrils running right and down).
static func corner(ci: CanvasItem, p: Vector2, s: float, sx := 1.0, sy := 1.0, glow := 1.0) -> void:
	var m := func(v: Vector2) -> Vector2: return p + Vector2(v.x * sx, v.y * sy) * s
	var arm_h := PackedVector2Array()
	for q in bezier(Vector2(10, 4), Vector2(40, 2), Vector2(70, 10), Vector2(96, 4)):
		arm_h.append(m.call(q))
	var arm_v := PackedVector2Array()
	for q in bezier(Vector2(4, 10), Vector2(2, 40), Vector2(10, 70), Vector2(4, 96)):
		arm_v.append(m.call(q))
	gild(ci, arm_h, 3.4 * s, 0.6 * s, glow)
	gild(ci, arm_v, 3.4 * s, 0.6 * s, glow)
	var c1 := PackedVector2Array()
	for q in curl(Vector2(22, 22), 14, 3, PI * 1.25, 0.95):
		c1.append(m.call(q))
	gild(ci, c1, 2.6 * s, 0.8 * s, glow)
	var c2 := PackedVector2Array()
	for q in curl(Vector2(46, 14), 8, 2, PI * 0.9, -0.8, 20):
		c2.append(m.call(q))
	gild(ci, c2, 1.8 * s, 0.6 * s, glow)
	var c3 := PackedVector2Array()
	for q in curl(Vector2(14, 46), 8, 2, PI * 1.6, 0.8, 20):
		c3.append(m.call(q))
	gild(ci, c3, 1.8 * s, 0.6 * s, glow)
	# trefoil bud and a lapis dot in the eye of the curl
	for k in 3:
		var a := PI * 0.25 + (k - 1) * 0.8
		ci.draw_circle(m.call(Vector2(22, 22) + Vector2(cos(a), sin(a)) * 4.5), 3.0 * s, GOLD_DK)
	ci.draw_circle(m.call(Vector2(22, 22)), 2.6 * s, ULTRA_HI.lerp(ULTRA, 0.4))


## A plain Latin cross (upright longer than the arms), gilded, outlined in dark bole.
static func cross(ci: CanvasItem, c: Vector2, h: float, col := GOLD, outline := GOLD_DEEP) -> void:
	var w := h * 0.16
	var arm := h * 0.62
	var top := c.y - h * 0.5
	var bar_y := top + h * 0.3
	var up := Rect2(c.x - w * 0.5, top, w, h)
	var bar := Rect2(c.x - arm * 0.5, bar_y - w * 0.5, arm, w)
	ci.draw_rect(up.grow(1.6), outline)
	ci.draw_rect(bar.grow(1.6), outline)
	ci.draw_rect(up, col)
	ci.draw_rect(bar, col)
	ci.draw_rect(Rect2(up.position, Vector2(w * 0.35, h)), Color(GOLD_HI, 0.55))
	ci.draw_rect(Rect2(bar.position, Vector2(arm, w * 0.35)), Color(GOLD_HI, 0.55))


## Gothic quatrefoil (four overlapping lobes), filled.
static func quatrefoil(ci: CanvasItem, c: Vector2, r: float, fill: Color, edge := GOLD) -> void:
	for k in 4:
		var a := PI * 0.5 * k
		ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.48, r * 0.56, edge)
	for k in 4:
		var a := PI * 0.5 * k
		ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.48, r * 0.44, fill)
	ci.draw_circle(c, r * 0.5, fill)


static func lozenge(ci: CanvasItem, c: Vector2, rx: float, ry: float, fill: Color, edge := GOLD_DEEP) -> void:
	var outer := PackedVector2Array([c + Vector2(0, -ry - 1.5), c + Vector2(rx + 1.5, 0), c + Vector2(0, ry + 1.5), c + Vector2(-rx - 1.5, 0)])
	var inner := PackedVector2Array([c + Vector2(0, -ry), c + Vector2(rx, 0), c + Vector2(0, ry), c + Vector2(-rx, 0)])
	fill_polygon(ci, outer, edge)
	fill_polygon(ci, inner, fill)


## Small centred clasp: rule - lozenge - quatrefoil - lozenge - rule (bottom of dialogue boxes, panels).
static func clasp(ci: CanvasItem, c: Vector2, half_w: float, glow := 1.0) -> void:
	rule(ci, c + Vector2(-half_w, 0), c + Vector2(-22, 0), 1.6)
	rule(ci, c + Vector2(22, 0), c + Vector2(half_w, 0), 1.6)
	lozenge(ci, c + Vector2(-30, 0), 5, 4, GOLD)
	lozenge(ci, c + Vector2(30, 0), 5, 4, GOLD)
	quatrefoil(ci, c, 13, VERM_DK, GOLD.lerp(GOLD_HI, 0.3 * glow))
	ci.draw_circle(c, 3.2, GOLD_HI)


## A painted ribbon band with forked (swallow-tail) ends. `reveal` 0..1 unrolls it from the centre.
static func ribbon(ci: CanvasItem, rect: Rect2, body: Color, reveal := 1.0, tail := 26.0, edge := GOLD) -> void:
	if rect.size.x * reveal <= 0.1 or rect.size.y <= 5.0:
		return
	var cx := rect.get_center().x
	var hw := rect.size.x * 0.5 * clampf(reveal, 0.0, 1.0)
	var y0 := rect.position.y
	var y1 := rect.end.y
	var ym := (y0 + y1) * 0.5
	var l := cx - hw
	var r := cx + hw
	# tails (behind, darker), only once mostly unrolled
	if reveal > 0.55:
		var ta := clampf((reveal - 0.55) / 0.45, 0.0, 1.0) * tail
		var dk := body.darkened(0.45)
		for side in [-1.0, 1.0]:
			var x := l if side < 0 else r
			var t := PackedVector2Array([Vector2(x - side * 4, y0 + 7), Vector2(x + side * ta, y0 + 7), Vector2(x + side * ta * 0.45, ym + 5), Vector2(x + side * ta, y1 + 7), Vector2(x - side * 4, y1 + 7)])
			fill_polygon(ci, t, Color(GOLD_DEEP, 0.95))
			var ti := PackedVector2Array()
			for q in t:
				ti.append(q + Vector2(side * -2.0, 0) * 0.0)
			fill_polygon(ci, _shrink(ti, 2.0), dk)
	var band := PackedVector2Array([Vector2(l, y0), Vector2(r, y0), Vector2(r, y1), Vector2(l, y1)])
	fill_polygon(ci, band, Color(GOLD_DEEP, 1.0))
	var inner := PackedVector2Array([Vector2(l, y0 + 2.5), Vector2(r, y0 + 2.5), Vector2(r, y1 - 2.5), Vector2(l, y1 - 2.5)])
	var cols := PackedColorArray([body.lightened(0.12), body.lightened(0.12), body.darkened(0.25), body.darkened(0.25)])
	ci.draw_polygon(inner, cols)
	ci.draw_line(Vector2(l, y0 + 3.5), Vector2(r, y0 + 3.5), edge, 1.6, true)
	ci.draw_line(Vector2(l, y1 - 3.5), Vector2(r, y1 - 3.5), Color(edge, 0.8), 1.2, true)


static func _shrink(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var r := Geometry2D.offset_polygon(poly, -d)
	return r[0] if r.size() > 0 else poly


## Soft horizontal dark band (behind floating text); fades out left and right.
static func dusk_band(ci: CanvasItem, rect: Rect2, alpha := 0.55) -> void:
	if rect.size.x <= 0.1 or rect.size.y <= 0.1:
		return
	var steps := 10
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		var a0 := alpha * sin(PI * t0)
		var a1 := alpha * sin(PI * t1)
		var x0 := rect.position.x + rect.size.x * t0
		var x1 := rect.position.x + rect.size.x * t1
		ci.draw_polygon(PackedVector2Array([Vector2(x0, rect.position.y), Vector2(x1, rect.position.y), Vector2(x1, rect.end.y), Vector2(x0, rect.end.y)]),
			PackedColorArray([Color(0, 0, 0, a0), Color(0, 0, 0, a1), Color(0, 0, 0, a1), Color(0, 0, 0, a0)]))


## Vertical gradient rectangle.
static func vgrad(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	if r.size.x <= 0.1 or r.size.y <= 0.1:
		return
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


## Pointed finial cap for HUD bars: a gilded spear-head lozenge with a small cross-bar (like a
## processional staff finial). Points to +x.
static func finial(ci: CanvasItem, p: Vector2, h: float, glow := 1.0) -> void:
	var s := h / 20.0
	var tip := PackedVector2Array([p + Vector2(0, -7) * s, p + Vector2(18, 0) * s, p + Vector2(0, 7) * s, p + Vector2(5, 0) * s])
	fill_polygon(ci, _grow(tip, 2.0), GOLD_DEEP)
	fill_polygon(ci, tip, GOLD.lerp(GOLD_HI, 0.2 * glow))
	ci.draw_line(p + Vector2(5, 0) * s, p + Vector2(18, 0) * s, Color(GOLD_HI, 0.8), 1.2, true)
	ci.draw_line(p + Vector2(-2, -9) * s, p + Vector2(-2, 9) * s, GOLD_DEEP, 4.0 * s, true)
	ci.draw_line(p + Vector2(-2, -8) * s, p + Vector2(-2, 8) * s, GOLD, 2.0 * s, true)
	ci.draw_circle(p + Vector2(24, 0) * s, 2.4 * s, GOLD)


static func _grow(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var r := Geometry2D.offset_polygon(poly, d)
	return r[0] if r.size() > 0 else poly


## Deterministic speckle for parchment / painted texture without loading images.
static func speckle(ci: CanvasItem, r: Rect2, count: int, col: Color, seed := 7, size := Vector2(1.0, 3.0)) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		ci.draw_circle(p, rng.randf_range(size.x, size.y), Color(col, col.a * rng.randf_range(0.3, 1.0)))
