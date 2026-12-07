class_name TestCase
extends Node
## Minimal built-in test framework (no add-on needed, runs on export templates too).
## A test file = res://tests/test_*.gd extending TestCase; every method named test_* runs in a
## fresh instance added to the tree (so autoloads, physics and frames are available).
## Methods may `await` (e.g. `await frames(10)` or `await physics_frames(30)`).
## Run: godot --headless --path godot res://tests/runner.tscn   (exit code = failures)

var _failures: PackedStringArray = []
var _asserts := 0


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func fail(msg: String) -> void:
	_failures.append(msg)


func check(cond: bool, msg := "expected true") -> void:
	_asserts += 1
	if not cond:
		fail(msg)


func eq(a: Variant, b: Variant, msg := "") -> void:
	_asserts += 1
	if not (typeof(a) == typeof(b) and a == b) and not (_num(a) and _num(b) and is_equal_approx(float(a), float(b))):
		fail("%s expected %s got %s" % [msg, var_to_str(b), var_to_str(a)])


func near(a: float, b: float, tol: float, msg := "") -> void:
	_asserts += 1
	if absf(a - b) > tol:
		fail("%s expected %.4f±%.4f got %.4f" % [msg, b, tol, a])


static func _num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func physics_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Simulates holding/releasing an InputMap action (goes through Input like real devices).
func press(action: String, strength := 1.0) -> void:
	Input.action_press(action, strength)


func release(action: String) -> void:
	Input.action_release(action)


func release_all() -> void:
	for a in InputMap.get_actions():
		if Input.is_action_pressed(a):
			Input.action_release(a)
