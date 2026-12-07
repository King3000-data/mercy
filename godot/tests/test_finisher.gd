extends TestCase
class Harness extends Node:
	var executions := 0
	func execute_enemy(_enemy: Enemy) -> void:
		executions += 1
func test_combo_tail_cannot_execute_yielded_man() -> void:
	var h := Harness.new()
	var e := Enemy.new()
	e.level = h
	e.state = "yield"
	e.take_damage(10.0, 1.0, 6.0, true)
	eq(h.executions, 0, "Heavy damage callback is not deliberate Strike authorization")
	e.free()
	h.free()

func test_strike_lock_hold_and_release() -> void:
	var e := Enemy.new()
	check(e.has_method("strike_gate"), "Deliberate Strike gate exists")
	if not e.has_method("strike_gate"):
		e.free()
		return
	e.state = "yield"
	e.st_t = 0.5
	check(not e.call("strike_gate", false, 0.1))
	check(not e.call("strike_gate", true, 0.5), "Locked for first second")
	e.st_t = 1.1
	check(not e.call("strike_gate", true, 0.5), "Held before lock expiry cannot execute")
	e.call("strike_gate", false, 0.01)
	check(not e.call("strike_gate", true, 0.2), "Must hold for 0.3 s")
	check(e.call("strike_gate", true, 0.11), "Fresh deliberate hold is accepted")
	check(not e.call("strike_gate", true, 0.5), "Cannot repeat while held")
	e.free()
