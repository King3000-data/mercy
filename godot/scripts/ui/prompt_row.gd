class_name PromptRow
extends HBoxContainer
## A line of prompt text with live button badges: "Hold {pray} to pray" or the already-substituted
## Devices.hint() form "Hold [E] to pray". Re-renders when the device changes; fades/rises in.

var font_kind := "sc_medium"
var font_size := 26
var glyph_px := 34.0
var color := MercyUI.CREAM
var source := ""
var _tw: Tween

static var _re: RegEx


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var dev := get_node_or_null("/root/Devices")
	if dev:
		dev.device_changed.connect(func(_d): _build())


## Splits prompt text into [{"text": ..}|{"action": ..}|{"literal": ..}] segments (pure; unit-tested).
static func parse(t: String) -> Array:
	if _re == null:
		_re = RegEx.create_from_string("\\{(\\w+)\\}|\\[([^\\]]+)\\]")
	var out: Array = []
	var at := 0
	for m in _re.search_all(t):
		if m.get_start() > at:
			out.append({"text": t.substr(at, m.get_start() - at)})
		if m.get_string(1) != "":
			out.append({"action": m.get_string(1)})
		else:
			out.append({"literal": m.get_string(2)})
		at = m.get_end()
	if at < t.length():
		out.append({"text": t.substr(at)})
	return out


func set_text(t: String, animate := true) -> void:
	if t == source:
		return
	source = t
	_build()
	if animate and t != "":
		if _tw:
			_tw.kill()
		modulate.a = 0.0
		var y := position.y
		position.y = y + 10
		_tw = create_tween().set_ignore_time_scale(true).set_parallel()
		_tw.tween_property(self, "modulate:a", 1.0, 0.22)
		_tw.tween_property(self, "position:y", y, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	for seg in parse(source):
		if seg.has("text"):
			var s: String = str(seg.text).strip_edges()
			if s == "":
				continue
			for part in s.split("   "):
				if part.strip_edges() == "":
					var gap := Control.new()
					gap.custom_minimum_size = Vector2(18, 0)
					add_child(gap)
					continue
				add_child(MercyUI.label(part.strip_edges(), font_kind, font_size, color, 6))
		else:
			var g := ButtonGlyph.new()
			g.px = glyph_px
			if seg.has("action"):
				g.action = seg.action
			else:
				g.literal = seg.literal
			add_child(g)


func glyphs() -> Array:
	return get_children().filter(func(c): return c is ButtonGlyph)
