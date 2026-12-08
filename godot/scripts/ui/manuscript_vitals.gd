class_name ManuscriptVitals
extends Control
## Gameplay vitals (Belmont's Curse method: a framed character medallion anchoring long gilded bars
## with pointed caps; MERCY dress: gilded rosette, ultramarine ground, plain Latin cross crest, lead
## pilgrim ampullae). Animated: damage = white flash + shake + a pale "drain" segment that catches up
## after a beat; heal = gold leading-edge glow filling forward; low health = slow vermilion pulse;
## the medallion face follows Elias's health tier and moral look (EliasFaces: hud/<path>/<tier>.png,
## cross-faded ~0.25 s) and flashes the tier's _ouch frame for ~0.35 s on every hit (shake + red tint fade).
## No numbers on screen. API kept: set_values(hp, max_hp, stamina, flasks, max_flasks).

const BAR_X := 168.0
const HP_Y := 52.0
const HP_H := 26.0
const ST_Y := 92.0
const ST_H := 13.0
const MEDAL_C := Vector2(96, 92)
const MEDAL_R := 66.0

var hp := 1.0
var hp_max := 100.0
var hp_drain := 1.0        ## pale segment that lags behind damage
var hp_fill := 1.0         ## displayed fill (rises smoothly on heal)
var stamina := 1.0
var stamina_shown := 1.0
var flasks := 3
var max_flasks := 3
var font: Font             ## legacy (SliceHud sets it); unused
var flash := 0.0
var heal_glow := 0.0
var shake := 0.0
var flask_pop := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _drain_wait := 0.0
var _t := 0.0
var _seen := false
var face: TextureRect      ## front face layer (fades in on a change)
var face_b: TextureRect    ## previous face, under `face` while cross-fading
var over: Control
var path_override := ""    ## tests / photo mode: force a moral look ("light", "neutral", "dark", "penitent")
var face_path := ""        ## resource path of the face currently shown
var _face_key := ""         ## avoid resource filesystem probes every HUD frame
var face_tier := "healthy"
var face_look := "neutral"
var _ouch_t := 0.0
var _ouch_new := false
var _tint := 0.0
var _xfade := 1.0
var _look_poll := 0.0
var _tex_cache := {}
var _health_source: Node


func bind_health_source(source: Node) -> void:
	if source == _health_source:
		return
	if is_instance_valid(_health_source) and _health_source.is_connected("hp_changed", _on_hp_changed):
		_health_source.disconnect("hp_changed", _on_hp_changed)
	_health_source = source
	if is_instance_valid(source) and source.has_signal("hp_changed"):
		source.connect("hp_changed", _on_hp_changed)
		_on_hp_changed(float(source.get("hp")), float(source.get("max_hp")))


func _on_hp_changed(value: float, maximum: float) -> void:
	set_values(value, maximum, stamina, flasks, max_flasks)

const OUCH_TIME := 0.35
const XFADE_TIME := 0.25
const TINT_TIME := 0.5

const CIRCLE_SHADER := """
shader_type canvas_item;
uniform float hurt = 0.0;
uniform float fade = 1.0;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float r = length(d);
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, vec3(1.0, 0.35, 0.25), hurt * 0.35);
	float vign = smoothstep(0.5, 0.28, r);
	c.rgb *= mix(0.55, 1.0, vign);
	vec3 ground = mix(vec3(0.05, 0.09, 0.22), vec3(0.02, 0.03, 0.08), r * 2.0);
	c.rgb = mix(ground, c.rgb, c.a);
	COLOR = vec4(c.rgb, smoothstep(0.5, 0.485, r) * fade);
}
"""


func _init() -> void:
	custom_minimum_size = Vector2(640, 190)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var sh := Shader.new()
	sh.code = CIRCLE_SHADER
	face_b = _face_rect(sh)
	face = _face_rect(sh)
	face_b.visible = false
	_update_face(0.0, true)
	over = _Over.new()
	over.vitals = self
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(over)     # bars + rosette drawn here (under the face)
	add_child(face_b)
	add_child(face)
	var ring := _Ring.new()
	ring.vitals = self
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ring)     # ring + crest drawn over the face


func _face_rect(sh: Shader) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.size = Vector2(MEDAL_R, MEDAL_R) * 2.0 * 0.86
	r.position = MEDAL_C - r.size * 0.5
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = sh
	r.material = sm
	return r


func _tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


func showing_ouch() -> bool:
	return _ouch_t > 0.0


## Picks the face for the current tier / look / hit state. Ouch frames snap in (a hit is instant);
## tier and look changes, and the return from an ouch, cross-fade over XFADE_TIME.
func _update_face(delta: float, force_look := false) -> void:
	if face == null:
		return
	_look_poll -= delta
	if force_look or _look_poll <= 0.0 or path_override != "":
		_look_poll = 0.5
		face_look = path_override if path_override != "" else EliasFaces.current_path()
	if _ouch_t > 0.0 and not _ouch_new:
		_ouch_t = maxf(0.0, _ouch_t - delta)
	face_tier = EliasFaces.tier_for(hp)
	var key := "%s|%s|%s|%s" % [EliasFaces.root, face_look, face_tier, _ouch_t > 0.0]
	var want := face_path
	if key != _face_key:
		_face_key = key
		want = EliasFaces.resolve(face_look, face_tier, _ouch_t > 0.0)
	if want != face_path:
		var snap := _ouch_new
		face_b.texture = face.texture
		face.texture = _tex(want)
		face_path = want
		_xfade = 1.0 if (snap or face_b.texture == null) else 0.0
	_ouch_new = false
	_xfade = minf(1.0, _xfade + delta / XFADE_TIME) if delta > 0.0 else _xfade
	face_b.visible = _xfade < 1.0 and face_b.texture != null
	var tint := maxf(flash, _tint * 0.6)
	for r in [face, face_b]:
		r.position = MEDAL_C - r.size * 0.5 + _shake_off()
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("hurt", tint)
		m.set_shader_parameter("fade", _xfade if r == face else 1.0)


func set_values(p_hp: float, p_max: float, p_stam: float, p_flasks: int, p_max_flasks: int) -> void:
	hp_max = maxf(p_max, 1.0)
	var nh := clampf(p_hp / hp_max, 0.0, 1.0)
	if _seen:
		if nh < hp - 0.001:
			damage_fx(hp - nh)
		elif nh > hp + 0.001:
			heal_glow = 1.0
	else:
		hp_drain = nh
		hp_fill = nh
	_seen = true
	hp = nh
	stamina = clampf(p_stam / 100.0 if p_stam > 1.0 else p_stam, 0.0, 1.0)
	if p_flasks < flasks and p_flasks >= 0 and p_flasks < flask_pop.size():
		flask_pop[p_flasks] = 1.0
	flasks = p_flasks
	max_flasks = p_max_flasks
	_update_face(0.0)


func damage_fx(amount: float) -> void:
	flash = 1.0
	shake = clampf(0.35 + amount * 4.0, 0.35, 1.0)
	_drain_wait = 0.45
	_ouch_t = OUCH_TIME
	_ouch_new = true
	_tint = 1.0


func _process(delta: float) -> void:
	_t += delta
	flash = maxf(0.0, flash - delta * 5.0)
	heal_glow = maxf(0.0, heal_glow - delta * 1.4)
	shake = maxf(0.0, shake - delta * 3.0)
	for i in flask_pop.size():
		flask_pop[i] = maxf(0.0, flask_pop[i] - delta * 2.2)
	if hp_fill > hp:
		hp_fill = hp
	elif hp_fill < hp:
		hp_fill = move_toward(hp_fill, hp, delta * 0.7)
	if _drain_wait > 0.0:
		_drain_wait -= delta
	elif hp_drain > hp_fill:
		hp_drain = move_toward(hp_drain, hp_fill, delta * (0.25 + (hp_drain - hp_fill) * 1.5))
	if hp_drain < hp_fill:
		hp_drain = hp_fill
	stamina_shown = move_toward(stamina_shown, stamina, delta * 2.5)
	_tint = maxf(0.0, _tint - delta / TINT_TIME)
	_update_face(delta)
	for c in get_children():
		if c is _Over or c is _Ring:
			c.queue_redraw()


func _shake_off() -> Vector2:
	return Vector2(sin(_t * 71.0), cos(_t * 53.0)) * 5.0 * shake


class _Over:
	extends Control
	var vitals: ManuscriptVitals

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if vitals:
			vitals.draw_bars(self)


class _Ring:
	extends Control
	var vitals: ManuscriptVitals

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if vitals:
			vitals.draw_ring(self)


func hp_len() -> float:
	return 380.0 + clampf(hp_max - 100.0, 0.0, 200.0) * 0.8


func draw_bars(ci: CanvasItem) -> void:
	var low := hp < 0.3
	var pulse := (0.5 + 0.5 * sin(_t * 5.0)) if low else 0.0
	var hb := Rect2(BAR_X, HP_Y, hp_len(), HP_H)
	_bar_frame(ci, hb, 1.0)
	MercyUI.vgrad(ci, hb, Color(0.16, 0.04, 0.03), Color(0.08, 0.02, 0.015))
	if hp_drain > hp_fill:
		ci.draw_rect(Rect2(hb.position.x + hb.size.x * hp_fill, hb.position.y, hb.size.x * (hp_drain - hp_fill), hb.size.y), Color(0.98, 0.86, 0.62, 0.92))
	var fw := hb.size.x * hp_fill
	if fw > 0.5:
		var top := MercyUI.VERMILION.lerp(MercyUI.VERM_HI, 0.35 + 0.35 * pulse)
		MercyUI.vgrad(ci, Rect2(hb.position, Vector2(fw, hb.size.y)), top, MercyUI.VERM_DK)
		ci.draw_rect(Rect2(hb.position + Vector2(0, 3), Vector2(fw, 3)), Color(1, 0.72, 0.55, 0.55))
		if heal_glow > 0.0:
			var gx := hb.position.x + fw
			for k in 6:
				ci.draw_rect(Rect2(gx - 4 - k * 6, hb.position.y, 6, hb.size.y), Color(MercyUI.GOLD_HI, heal_glow * (0.8 - k * 0.12)))
	if flash > 0.0:
		ci.draw_rect(hb, Color(1, 1, 1, flash * 0.75))
	_pen_ticks(ci, hb)
	MercyUI.finial(ci, Vector2(hb.end.x + 4, hb.get_center().y), HP_H * 1.25, 1.0 + flash)
	var sb := Rect2(BAR_X + 10, ST_Y, hp_len() * 0.78, ST_H)
	_bar_frame(ci, sb, 0.7)
	ci.draw_rect(sb, Color(0.03, 0.05, 0.12))
	var sw := sb.size.x * stamina_shown
	if sw > 0.5:
		MercyUI.vgrad(ci, Rect2(sb.position, Vector2(sw, sb.size.y)), MercyUI.ULTRA_HI, MercyUI.ULTRA_DK)
		ci.draw_rect(Rect2(sb.position + Vector2(0, 2), Vector2(sw, 2)), Color(0.8, 0.9, 1.0, 0.45))
	MercyUI.finial(ci, Vector2(sb.end.x + 4, sb.get_center().y), ST_H * 1.5)
	for i in max_flasks:
		var p := Vector2(BAR_X + 34 + i * 48, 146)
		var pop: float = flask_pop[i] if i < flask_pop.size() else 0.0
		_ampulla(ci, p + Vector2(0, -6.0 * pop), i < flasks, pop)
	# collar joining medallion and bars, then the rosette lobes behind the ring
	var c := MEDAL_C + _shake_off()
	var col := Rect2(MEDAL_C.x + MEDAL_R - 4, HP_Y - 7, BAR_X - (MEDAL_C.x + MEDAL_R - 4) + 4, ST_Y + ST_H - HP_Y + 14)
	ci.draw_rect(col.grow(2), MercyUI.GOLD_DEEP)
	MercyUI.vgrad(ci, col, MercyUI.GOLD_HI, MercyUI.GOLD_DK)
	ci.draw_circle(c + Vector2(3, 5), MEDAL_R + 12, Color(0, 0, 0, 0.45))
	for k in 12:
		var a := TAU * k / 12.0
		var lp := c + Vector2(cos(a), sin(a)) * (MEDAL_R + 4)
		ci.draw_circle(lp, 10.5, MercyUI.GOLD_DEEP)
		ci.draw_circle(lp, 8.5, MercyUI.GOLD.lerp(MercyUI.GOLD_HI, 0.25 * (1.0 + sin(a + _t))))


func draw_ring(ci: CanvasItem) -> void:
	var c := MEDAL_C + _shake_off()
	var low := hp < 0.3
	var pulse := (0.5 + 0.5 * sin(_t * 5.0)) if low else 0.0
	ci.draw_arc(c, MEDAL_R - 1, 0, TAU, 64, MercyUI.GOLD_DEEP, 10.0, true)
	ci.draw_arc(c, MEDAL_R - 1, 0, TAU, 64, MercyUI.GOLD, 6.0, true)
	ci.draw_arc(c, MEDAL_R - 2.5, PI * 1.05, PI * 1.75, 24, Color(MercyUI.GOLD_HI, 0.9), 2.0, true)
	ci.draw_arc(c, MEDAL_R - 7, 0, TAU, 64, Color(MercyUI.GOLD_DEEP, 0.8), 1.5, true)
	if low:
		ci.draw_arc(c, MEDAL_R + 15, 0, TAU, 64, Color(MercyUI.VERM_HI, 0.45 * pulse), 4.0, true)
	if flash > 0.0:
		ci.draw_arc(c, MEDAL_R - 10, 0, TAU, 64, Color(1, 1, 1, 0.5 * flash), 10.0, true)
	var crest := c + Vector2(0, -MEDAL_R - 10)
	MercyUI.lozenge(ci, crest, 17, 21, MercyUI.ULTRA, MercyUI.GOLD_DEEP)
	ci.draw_polyline(PackedVector2Array([crest + Vector2(0, -21), crest + Vector2(17, 0), crest + Vector2(0, 21), crest + Vector2(-17, 0), crest + Vector2(0, -21)]), MercyUI.GOLD, 2.0, true)
	MercyUI.cross(ci, crest, 26)


func _bar_frame(ci: CanvasItem, r: Rect2, weight: float) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.45))
	ci.draw_rect(r.grow(4.0 * weight), MercyUI.GOLD_DEEP)
	ci.draw_rect(r.grow(2.5 * weight), MercyUI.GOLD)
	ci.draw_line(Vector2(r.position.x - 2, r.position.y - 2.5 * weight), Vector2(r.end.x, r.position.y - 2.5 * weight), MercyUI.GOLD_HI, 1.2)
	ci.draw_rect(r.grow(1.0), MercyUI.INK)


func _pen_ticks(ci: CanvasItem, r: Rect2) -> void:
	var n := int(r.size.x / 38.0)
	for i in range(1, n):
		var x := r.position.x + r.size.x * i / n
		ci.draw_line(Vector2(x, r.position.y + 1), Vector2(x, r.end.y - 1), Color(0, 0, 0, 0.28), 1.0)


func _ampulla(ci: CanvasItem, p: Vector2, full: bool, pop: float) -> void:
	MercyUI.lozenge(ci, p + Vector2(0, 2), 21, 21, Color(0.07, 0.05, 0.04, 0.85), MercyUI.GOLD_DK)
	var lead := Color(0.62, 0.63, 0.66) if full else Color(0.25, 0.24, 0.24)
	ci.draw_circle(p + Vector2(0, 5), 11, MercyUI.INK)
	ci.draw_circle(p + Vector2(0, 5), 9.5, lead)
	if full:
		ci.draw_circle(p + Vector2(0, 7), 6.5, Color(0.32, 0.56, 0.92))
		ci.draw_circle(p + Vector2(-3, 3), 2.4, Color(0.9, 0.96, 1.0))
	ci.draw_rect(Rect2(p + Vector2(-3.5, -12), Vector2(7, 9)), MercyUI.INK)
	ci.draw_rect(Rect2(p + Vector2(-2.5, -11), Vector2(5, 8)), lead)
	ci.draw_arc(p + Vector2(-7.5, -4), 4, PI * 0.5, PI * 1.5, 6, MercyUI.INK, 1.8)
	ci.draw_arc(p + Vector2(7.5, -4), 4, -PI * 0.5, PI * 0.5, 6, MercyUI.INK, 1.8)
	ci.draw_line(p + Vector2(0, 1), p + Vector2(0, 10), MercyUI.INK, 1.3)
	ci.draw_line(p + Vector2(-3.5, 4.5), p + Vector2(3.5, 4.5), MercyUI.INK, 1.3)
	if pop > 0.0:
		ci.draw_circle(p, 22.0 + 14.0 * (1.0 - pop), Color(0.6, 0.85, 1.0, 0.45 * pop))
