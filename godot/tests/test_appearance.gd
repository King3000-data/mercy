extends TestCase

func test_appearance_hook_exists() -> void:
	check(ResourceLoader.exists("res://scripts/actors/appearance.gd"), "Appearance hook must exist")

func test_moral_appearance_and_serialization() -> void:
	var light := Appearance.moral_state(0.8, 30.0)
	var dark := Appearance.moral_state(-0.8, -30.0)
	var penitent := Appearance.moral_state(-0.8, -30.0, true)
	eq(light.variant, "light")
	eq(dark.variant, "dark")
	eq(penitent.variant, "penitent")
	check(dark.dirt > light.dirt and dark.hardness > light.hardness)
	var a := Appearance.new()
	a.from_dict({"equipped": {"weapon": "sword", "armour": 2}, "variant": "penitent", "posture": "bowed"})
	var b := Appearance.new()
	b.from_dict(a.to_dict())
	eq(b.to_dict(), a.to_dict(), "Slot appearance roundtrip")
	eq(b.equipped.weapon, "sword")
	eq(Appearance.SOCKETS.keys().size(), 4)
	a.free()
	b.free()

func test_clock_pauses_in_dialogue() -> void:
	var c := GameClock.new()
	c.hour = 12.0
	c.game_hours_per_real_second = 1.0
	add_child(c)
	c.set_meta("frozen", true)
	c._process(1.0)
	eq(c.hour, 12.0, "Frozen world time must not advance")
	c.free()
