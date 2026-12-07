extends Node
## Devices (autoload): InputMap binding table, active-device tracking, prompt glyphs, rumble.
##
## The InputMap actions are the only way gameplay reads input (console-friendly, remappable):
##   move_left move_right path_up path_down jump attack heavy guard roll pray holy_water
##   prayer_1 prayer_2 prayer_3 devotion pause
##   ("devotion" opens the prayer-beads/devotions menu; named neutrally because the Rosary in its later
##    form is anachronistic for 1300 — see docs/design/13-liturgy-and-orthodoxy.md)  (+ ui_* built-ins for menus)
## `ensure_actions()` registers the defaults at runtime if project.godot lacks them; the tool
## script res://scripts/tools/bootstrap.gd writes the same table into project.godot.
##
## Active device: "keyboard" | "xbox" | "playstation" | "switch" | "touch". It switches live on
## the last real input and emits `device_changed`. `glyph(action)` returns a short prompt label for
## the active device; `hint("Hold {pray} to pray")` substitutes tokens.

signal device_changed(device: String)

const KEYBOARD := "keyboard"
const XBOX := "xbox"
const PLAYSTATION := "playstation"
const SWITCH := "switch"
const TOUCH := "touch"

## action -> {keys: [Key...], mouse: [MouseButton...], pad: [JoyButton...], axis: [[JoyAxis, sign]...]}
## Same scheme as the prototype (input.js): one clean left-hand + right-hand PC layout; standard pad layout.
const BINDINGS := {
	"move_left":  {"keys": [KEY_A, KEY_LEFT], "pad": [JOY_BUTTON_DPAD_LEFT], "axis": [[JOY_AXIS_LEFT_X, -1.0]]},
	"move_right": {"keys": [KEY_D, KEY_RIGHT], "pad": [JOY_BUTTON_DPAD_RIGHT], "axis": [[JOY_AXIS_LEFT_X, 1.0]]},
	"path_up":    {"keys": [KEY_W, KEY_UP], "pad": [JOY_BUTTON_DPAD_UP], "axis": [[JOY_AXIS_LEFT_Y, -1.0]]},
	"path_down":  {"keys": [KEY_S, KEY_DOWN], "pad": [JOY_BUTTON_DPAD_DOWN], "axis": [[JOY_AXIS_LEFT_Y, 1.0]]},
	"jump":       {"keys": [KEY_SPACE], "pad": [JOY_BUTTON_A]},
	"attack":     {"keys": [KEY_J], "mouse": [MOUSE_BUTTON_LEFT], "pad": [JOY_BUTTON_X]},
	"heavy":      {"keys": [KEY_K], "mouse": [MOUSE_BUTTON_MIDDLE], "pad": [JOY_BUTTON_Y]},
	"guard":      {"keys": [KEY_I], "mouse": [MOUSE_BUTTON_RIGHT], "pad": [JOY_BUTTON_LEFT_SHOULDER]},
	"roll":       {"keys": [KEY_L, KEY_SHIFT], "pad": [JOY_BUTTON_B]},
	"interact":   {"keys": [KEY_F], "pad": [JOY_BUTTON_LEFT_STICK]},
	"pray":       {"keys": [KEY_E], "axis": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]]},
	"holy_water": {"keys": [KEY_Q], "pad": [JOY_BUTTON_RIGHT_SHOULDER]},
	"prayer_1":   {"keys": [KEY_R, KEY_1], "axis": [[JOY_AXIS_TRIGGER_LEFT, 1.0]]},
	"prayer_2":   {"keys": [KEY_2], "pad": [JOY_BUTTON_LEFT_STICK]},
	"prayer_3":   {"keys": [KEY_3], "pad": [JOY_BUTTON_RIGHT_STICK]},
	"devotion":   {"keys": [KEY_TAB], "pad": [JOY_BUTTON_BACK]},
	"pause":      {"keys": [KEY_ESCAPE, KEY_P], "pad": [JOY_BUTTON_START]},
}

## Glyph labels per device. Pads use positional names (SDL layout: "A" = bottom face button).
const GLYPHS := {
	XBOX: {"jump": "A", "roll": "B", "attack": "X", "heavy": "Y", "guard": "LB", "holy_water": "RB", "prayer_1": "LT",
		"interact": "L3", "pray": "RT", "prayer_2": "L3", "prayer_3": "R3", "devotion": "View", "pause": "Menu", "move": "L-stick", "path": "L-stick ↑/↓"},
	PLAYSTATION: {"jump": "✕", "roll": "○", "attack": "□", "heavy": "△", "guard": "L1", "holy_water": "R1", "prayer_1": "L2",
		"interact": "L3", "pray": "R2", "prayer_2": "L3", "prayer_3": "R3", "devotion": "Create", "pause": "Options", "move": "L-stick", "path": "L-stick ↑/↓"},
	SWITCH: {"jump": "B", "roll": "A", "attack": "Y", "heavy": "X", "guard": "L", "holy_water": "R", "prayer_1": "ZL",
		"interact": "L-stick press", "pray": "ZR", "prayer_2": "L-stick press", "prayer_3": "R-stick press", "devotion": "−", "pause": "+", "move": "L-stick", "path": "L-stick ↑/↓"},
	TOUCH: {"jump": "Jump", "roll": "Roll", "attack": "Strike", "heavy": "Heavy", "guard": "Guard", "holy_water": "Water",
		"interact": "Bind", "pray": "Pray", "prayer_1": "Pulse", "prayer_2": "Ward", "prayer_3": "Michael", "devotion": "Beads", "pause": "☰", "move": "stick", "path": "stick ↑/↓"},
}

const ALIAS := {"strike": "attack", "thrust": "heavy", "execute": "heavy", "parry": "guard", "block": "guard", "dodge": "roll",
	"water": "holy_water", "spare": "pray", "use": "pray", "bind": "interact", "pulse": "prayer_1", "ward": "prayer_2", "michael": "prayer_3"}

var device: String = KEYBOARD
var last_joy := 0
var touch_capable := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_actions()
	touch_capable = DisplayServer.is_touchscreen_available()
	if OS.has_feature("mobile"):
		device = TOUCH
	elif Input.get_connected_joypads().size() > 0:
		device = pad_type(Input.get_joy_name(Input.get_connected_joypads()[0]))
	Input.joy_connection_changed.connect(_on_joy_connection)


## Registers every action from BINDINGS that the project file does not define yet.
func ensure_actions() -> void:
	for action in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.25)
		for ev in events_for(action):
			InputMap.action_add_event(action, ev)


static func events_for(action: String) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	var b: Dictionary = BINDINGS[action]
	for k in b.get("keys", []):
		var e := InputEventKey.new()
		e.physical_keycode = k
		out.append(e)
	for m in b.get("mouse", []):
		var e := InputEventMouseButton.new()
		e.button_index = m
		out.append(e)
	for p in b.get("pad", []):
		var e := InputEventJoypadButton.new()
		e.button_index = p
		e.device = -1
		out.append(e)
	for a in b.get("axis", []):
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		e.device = -1
		out.append(e)
	return out


static func pad_type(joy_name: String) -> String:
	var n := joy_name.to_lower()
	if n.contains("ps3") or n.contains("ps4") or n.contains("ps5") or n.contains("dualshock") or n.contains("dualsense") \
			or n.contains("playstation") or n.contains("sony") or n.contains("054c"):
		return PLAYSTATION
	if n.contains("nintendo") or n.contains("switch") or n.contains("joy-con") or n.contains("joycon") or n.contains("pro controller") or n.contains("057e"):
		return SWITCH
	return XBOX


func is_pad() -> bool:
	return device == XBOX or device == PLAYSTATION or device == SWITCH


func _set_device(d: String) -> void:
	if d == device:
		return
	device = d
	device_changed.emit(d)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		_set_device(KEYBOARD)
	elif event is InputEventMouseButton and event.pressed:
		_set_device(KEYBOARD)
	elif event is InputEventScreenTouch and event.pressed:
		_set_device(TOUCH)
	elif event is InputEventJoypadButton and event.pressed:
		last_joy = event.device
		_set_device(pad_type(Input.get_joy_name(event.device)))
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		last_joy = event.device
		_set_device(pad_type(Input.get_joy_name(event.device)))


func _on_joy_connection(id: int, connected: bool) -> void:
	if connected:
		last_joy = id


## Short label for an action on the active device: "E", "RT", "R2", "ZR", "Pray"…
func glyph(action: String, dev: String = "") -> String:
	var a: String = ALIAS.get(action, action)
	var d := dev if dev != "" else device
	if d == KEYBOARD:
		if a == "move":
			return "A/D"
		if a == "path":
			return "W/S"
		return _key_label(a)
	return GLYPHS.get(d, GLYPHS[XBOX]).get(a, a)


func _key_label(action: String) -> String:
	if not InputMap.has_action(action):
		return action
	var labels: PackedStringArray = []
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			labels.append(OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(code) if ev.physical_keycode != 0 else code))
		elif ev is InputEventMouseButton:
			labels.append({MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB"}.get(ev.button_index, "Mouse"))
		if labels.size() >= 2:
			break
	return " / ".join(labels) if labels.size() > 0 else action


## "Hold {pray} to spare" -> "Hold [RT] to spare"
func hint(text: String) -> String:
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	var out := text
	for m in re.search_all(text):
		out = out.replace(m.get_string(0), "[" + glyph(m.get_string(1)) + "]")
	return out


func rumble(weak: float, strong: float, seconds: float) -> void:
	if is_pad():
		Input.start_joy_vibration(last_joy, weak, strong, seconds)
	elif device == TOUCH and SaveSystem.get_value("input.haptics", true):
		Input.vibrate_handheld(int(seconds * 1000.0), clampf(strong, 0.0, 1.0))
