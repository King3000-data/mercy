extends TestCase
## Reputation layer: temperament-shaped attitudes, forgiveness, community standing, rumours
## (delay, falloff, distortion, determinism), conditions, serialization.

var R: Reputation


func before_each() -> void:
	StoryState.reset()
	R = StoryState.rep


func test_event_applies_temperament_gains() -> void:
	R.apply_event("mira", "helped")   # warm: gratitude_gain 1.4
	R.apply_event("widow", "helped")  # fearful: gratitude_gain 1.0
	near(R.get_value("mira", "gratitude"), 21.0, 0.01)
	near(R.get_value("widow", "gratitude"), 15.0, 0.01)
	R.apply_event("widow", "threatened")
	near(R.get_value("widow", "fear"), 24.0, 0.01, "fearful fear_gain 1.6")
	check(R.net("mira") > 0)


func test_community_standing() -> void:
	R.apply_event("mira", "helped")
	near(R.standing("village"), 3.0, 0.01)
	R.apply_event("widow", "stole")
	near(R.standing("village"), -1.0, 0.01)
	check(StoryState.check("standing(village) < 0"))


func test_forgiveness_by_temperament() -> void:
	R.apply_event("mira", "harmed")
	check(R.can_forgive("mira"), "warm forgives moderate harm")
	check(R.forgive("mira"))
	eq(R.get_value("mira", "resentment"), 0.0)
	# vengeful + unforgivable act latches
	R.npcs["tomas"].temperament = "vengeful"
	R.apply_event("tomas", "killed_kin")
	check(not R.can_forgive("tomas"))
	check(not R.forgive("tomas"))
	R.apply_event("tomas", "amends")
	check(R.get_value("tomas", "resentment") > 50.0, "amends cannot soften an unforgiving heart")
	R.npcs["tomas"].temperament = "steady"


func test_resentment_cools_over_time() -> void:
	R.apply_event("mira", "harmed")
	var r0 := R.get_value("mira", "resentment")
	R.advance(600.0) # 10 minutes, warm decay 2/min
	near(R.get_value("mira", "resentment"), maxf(0.0, r0 - 20.0), 0.01)


func test_rumour_spreads_with_delay_and_falloff() -> void:
	R.cfg.rumour.distort_chance = 0.0
	for t in R.cfg.temperaments:
		R.cfg.temperaments[t].gossip = 1.0
	var id := R.report("spared", ["widow"], "spared_raider")
	check(R.has_heard("widow", id), "witness knows at once")
	check(not R.has_heard("anselm", id), "neighbour not yet")
	R.advance(30.0)
	check(not R.has_heard("anselm", id), "still travelling")
	R.advance(31.0)
	check(R.has_heard("anselm", id), "arrived after one hop delay")
	check(R.has_heard("mira", id), "community member hears too")
	check(R.get_value("anselm", "gratitude") < R.get_value("widow", "gratitude"), "weaker second-hand")
	R.advance(200.0)
	check(R.has_heard("tomas", id), "second hop")
	eq(int(R.heard["tomas"][id].hop) >= 1, true)
	check(StoryState.check("heard(anselm, spared_raider) and gratitude(widow) > 0"))


func test_rumour_distortion() -> void:
	R.cfg.rumour.distort_chance = 1.0
	for t in R.cfg.temperaments:
		R.cfg.temperaments[t].gossip = 1.0
	var id := R.report("executed", ["widow"])
	R.advance(61.0)
	eq(R.heard_kind("anselm", id), "butchered", "retold worse")
	check(R.heard["anselm"][id].distorted)
	eq(R.heard_kind("widow", id), "executed", "witness saw the truth")


func test_rumours_deterministic_with_seed() -> void:
	var a := _run_seeded()
	var b := _run_seeded()
	eq(a, b, "same seed same spread")


func _run_seeded() -> String:
	StoryState.reset()
	StoryState.rep.report("executed", ["widow"], "x")
	StoryState.rep.advance(500.0)
	return JSON.stringify(StoryState.rep.heard)


func test_conditions_multi_arg_and_quoting() -> void:
	R.apply_event("mira", "helped")
	check(StoryState.check("trust(mira) > 10 and attitude(mira) > 0 and can_forgive(mira)"))
	check(StoryState.check("not heard(mira, nothing) and fear(mira) == 0"))


func test_serialization_including_pending() -> void:
	R.cfg.rumour.distort_chance = 0.0
	for t in R.cfg.temperaments:
		R.cfg.temperaments[t].gossip = 1.0
	R.apply_event("mira", "harmed")
	R.report("helped", ["widow"], "h1")
	var json := JSON.stringify(StoryState.to_dict())
	StoryState.reset()
	eq(StoryState.rep.pending.size(), 0)
	StoryState.from_dict(JSON.parse_string(json))
	check(StoryState.rep.pending.size() > 0, "rumours in transit survive save/load")
	check(StoryState.resentment("mira") > 0.0)
	StoryState.rep.advance(61.0)
	check(StoryState.heard("anselm", "h1"), "delivered after load")
	StoryState._load_registries()
