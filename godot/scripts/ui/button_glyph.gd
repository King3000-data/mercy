class_name ButtonGlyph
extends Control
## Device-adaptive button badge drawn in code (no platform logo art): keyboard keycap, Xbox / PlayStation /
## Switch face buttons, shoulders, triggers, sticks, and touch buttons. Follows Devices.device live.
## `spec(action, device)` is pure data so prompt mapping is unit-tested.

const XBOX_COLORS := {"A": Color("5fb33a"), "B": Color("d6402e"), "X": Color("3b78d8"), "Y": Color("e8b923")}
const PS_SHAPES := {"✕": "cross", "○": "circle", "□": "square", "△": "triangle"}
const PS_COLORS := {"cross": Color("8fb2ee"), "circle": Color("e8675b"), "square": Color("dc93cf"), "triangle": Color("4cc7a2")}

var action := ""        ## InputMap action / Devices alias, e.g. "pray"
var literal := ""       ## or a label already produced by Devices.glyph ("E", "RT", "✕")
var device_override := ""
var px := 34.0          ## badge height
var pressed_flash := 0.0
var progress := -1.0    ## optional hold ring 0..1 (drawn around the badge)
var _spec := {}


static func make(p_action: String, height := 34.0) -> ButtonGlyph:
	var g := ButtonGlyph.new()
	g.action = p_action
	g.px = height
	return g


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dev := _devices()
	if dev and not dev.device_changed.is_connected(_on_device):
		dev.device_changed.connect(_on_device)
	refresh()


func _devices() -> Node:
	return get_node_or_null("/root/Devices")


func _on_device(_d: String) -> void:
	refresh()


func refresh() -> void:
	var dev := _devices()
	var d: String = device_override if device_override != "" else (str(dev.get("device")) if dev else "keyboard")
	if literal != "":
		_spec = spec_from_label(literal, d)
	else:
		_spec = spec(action, d, dev)
	var w := px if _spec.shape in ["face", "ps", "stick"] else maxf(px * 1.05, _text_w(_spec.text) + px * 0.62)
	custom_minimum_size = Vector2(w + 4, px + 4)
	size = custom_minimum_size
	queue_redraw()


func _text_w(t: String) -> float:
	return MercyUI.font("sc").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * 0.5)).x


## Pure mapping: what to draw for `action` on `device`.
static func spec(p_action: String, device: String, devices: Node = null) -> Dictionary:
	var label := ""
	if device == "keyboard":
		label = _fallback_label(p_action, device)
	elif devices and devices.has_method("glyph"):
		label = devices.glyph(p_action, device)
	else:
		label = _fallback_label(p_action, device)
	return spec_from_label(label, device)


static func _fallback_label(p_action: String, device: String) -> String:
	var dv := preload("res://scripts/autoload/devices.gd")
	var a: String = dv.ALIAS.get(p_action, p_action)
	if device == "keyboard":
		if a in ["move", "path"]:
			return "A/D" if a == "move" else "W/S"
		if InputMap.has_action(a):
			for ev in InputMap.action_get_events(a):
				if ev is InputEventKey:
					var key: int = ev.physical_keycode if ev.physical_keycode else ev.keycode
					if ev.physical_keycode and DisplayServer.get_name() != "headless":
						key = DisplayServer.keyboard_get_label_from_physical(key)
					return OS.get_keycode_string(key)
				if ev is InputEventMouseButton:
					return {1: "LMB", 2: "RMB", 3: "MMB"}.get(ev.button_index, "Mouse")
		return a
	return dv.GLYPHS.get(device, dv.GLYPHS["xbox"]).get(a, a)


static func spec_from_label(label: String, device: String) -> Dictionary:
	var t := label.split(" / ")[0].strip_edges()
	match device:
		"xbox":
			if XBOX_COLORS.has(t):
				return {"shape": "face", "text": t, "color": XBOX_COLORS[t], "device": device}
		"playstation":
			if PS_SHAPES.has(t):
				return {"shape": "ps", "text": t, "icon": PS_SHAPES[t], "color": PS_COLORS[PS_SHAPES[t]], "device": device}
		"switch":
			if t in ["A", "B", "X", "Y"]:
				return {"shape": "face", "text": t, "color": Color("d9d4c8"), "device": device}
		"touch":
			return {"shape": "touch", "text": t, "color": MercyUI.GOLD, "device": device}
	if t in ["LB", "RB", "L1", "R1", "L", "R"]:
		return {"shape": "shoulder", "text": t, "color": Color("d9d4c8"), "device": device}
	if t in ["LT", "RT", "L2", "R2", "ZL", "ZR"]:
		return {"shape": "trigger", "text": t, "color": Color("d9d4c8"), "device": device}
	if t in ["L3", "R3"]:
		return {"shape": "stick", "text": t, "color": Color("d9d4c8"), "device": device}
	if t.ends_with("-stick press"):
		return {"shape": "stick", "text": t[0] + "3", "color": Color("d9d4c8"), "device": device}
	if t.begins_with("L-stick") or t.begins_with("R-stick"):
		return {"shape": "stick", "text": t[0], "color": Color("d9d4c8"), "device": device}
	if device in ["xbox", "playstation", "switch"]:
		return {"shape": "menu", "text": t, "color": Color("d9d4c8"), "device": device}
	return {"shape": "key", "text": t, "color": MercyUI.CREAM, "device": device}


func flash() -> void:
	pressed_flash = 1.0


func _process(delta: float) -> void:
	if pressed_flash > 0.0:
		pressed_flash = maxf(0.0, pressed_flash - delta * 4.0)
		queue_redraw()


func _draw() -> void:
	if _spec.is_empty():
		return
	var h := px
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	var press := pressed_flash
	var lift := Vector2(0, -1.5 + press * 2.0)
	var fs := int(h * 0.5)
	var f := MercyUI.font("sc")
	match str(_spec.shape):
		"face":
			draw_circle(c + Vector2(0, 2), h * 0.5, Color(0, 0, 0, 0.55))
			draw_circle(c + lift, h * 0.5, Color("2a2622"))
			draw_arc(c + lift, h * 0.5 - 1, 0, TAU, 32, Color(MercyUI.GOLD, 0.7), 1.6, true)
			_text_c(f, _spec.text, c + lift, fs + 2, (_spec.color as Color).lerp(Color.WHITE, press * 0.6))
		"ps":
			draw_circle(c + Vector2(0, 2), h * 0.5, Color(0, 0, 0, 0.55))
			draw_circle(c + lift, h * 0.5, Color("24221f"))
			draw_arc(c + lift, h * 0.5 - 1, 0, TAU, 32, Color(MercyUI.GOLD, 0.7), 1.6, true)
			var col: Color = (_spec.color as Color).lerp(Color.WHITE, press * 0.6)
			var r := h * 0.22
			var o := c + lift
			match str(_spec.icon):
				"cross":
					draw_line(o + Vector2(-r, -r), o + Vector2(r, r), col, 2.6, true)
					draw_line(o + Vector2(-r, r), o + Vector2(r, -r), col, 2.6, true)
				"circle":
					draw_arc(o, r, 0, TAU, 28, col, 2.6, true)
				"square":
					draw_rect(Rect2(o - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), col, false, 2.4)
				"triangle":
					draw_polyline(PackedVector2Array([o + Vector2(0, -r), o + Vector2(r * 1.05, r * 0.75), o + Vector2(-r * 1.05, r * 0.75), o + Vector2(0, -r)]), col, 2.4, true)
		"shoulder", "trigger", "menu":
			var w := size.x - 4
			var rr := Rect2(Vector2(2, 2) + lift, Vector2(w, h))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("2a2622")
			sb.border_color = Color(MercyUI.GOLD, 0.7)
			sb.set_border_width_all(2)
			if _spec.shape == "trigger":
				sb.corner_radius_top_left = int(h * 0.5)
				sb.corner_radius_top_right = int(h * 0.5)
				sb.corner_radius_bottom_left = 5
				sb.corner_radius_bottom_right = 5
			elif _spec.shape == "shoulder":
				sb.set_corner_radius_all(6)
				sb.corner_radius_top_left = int(h * 0.4)
			else:
				sb.set_corner_radius_all(int(h * 0.5))
			sb.shadow_color = Color(0, 0, 0, 0.5)
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0, 2)
			draw_style_box(sb, rr)
			_text_c(f, _spec.text, rr.get_center(), fs, Color("e9e3d6").lerp(Color.WHITE, press))
		"stick":
			draw_circle(c + Vector2(0, 2), h * 0.5, Color(0, 0, 0, 0.55))
			draw_circle(c + lift, h * 0.5, Color("2a2622"))
			draw_arc(c + lift, h * 0.36, 0, TAU, 28, Color("8d877c"), 2.0, true)
			draw_arc(c + lift, h * 0.5 - 1, 0, TAU, 32, Color(MercyUI.GOLD, 0.7), 1.6, true)
			_text_c(f, str(_spec.text).substr(0, 2), c + lift, int(fs * 0.8), Color("e9e3d6"))
		"touch":
			var w2 := size.x - 4
			var rt := Rect2(Vector2(2, 2) + lift, Vector2(w2, h))
			var sbt := StyleBoxFlat.new()
			sbt.bg_color = Color(MercyUI.ULTRA_DK, 0.85)
			sbt.border_color = MercyUI.GOLD
			sbt.set_border_width_all(2)
			sbt.set_corner_radius_all(int(h * 0.5))
			draw_style_box(sbt, rt)
			_text_c(f, _spec.text, rt.get_center(), int(fs * 0.9), MercyUI.CREAM)
		_:
			# keyboard keycap: parchment key with a gilt edge and a thick lower lip
			var w3 := size.x - 4
			var base := Rect2(Vector2(2, 4), Vector2(w3, h - 2))
			var top := Rect2(Vector2(2, 1) + Vector2(0, press * 3.0), Vector2(w3, h - 5))
			var sk := StyleBoxFlat.new()
			sk.bg_color = Color("6e5a3c")
			sk.set_corner_radius_all(6)
			draw_style_box(sk, base)
			var st := StyleBoxFlat.new()
			st.bg_color = MercyUI.PARCHMENT.lerp(Color.WHITE, press * 0.4)
			st.border_color = MercyUI.GOLD_DK
			st.set_border_width_all(2)
			st.set_corner_radius_all(6)
			draw_style_box(st, top)
			_text_c(f, _spec.text, top.get_center(), fs, MercyUI.INK)
	if progress >= 0.0:
		var rad := maxf(size.x, size.y) * 0.5 + 4.0
		draw_arc(c, rad, 0, TAU, 40, Color(0, 0, 0, 0.5), 3.0, true)
		if progress > 0.0:
			draw_arc(c, rad, -PI * 0.5, -PI * 0.5 + TAU * clampf(progress, 0, 1), 40, MercyUI.GOLD_HI, 3.0, true)


func _text_c(f: Font, t: String, center: Vector2, fs: int, col: Color) -> void:
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var asc := f.get_ascent(fs)
	var desc := f.get_descent(fs)
	draw_string(f, Vector2(center.x - sz.x * 0.5, center.y + (asc - desc) * 0.5 - 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
