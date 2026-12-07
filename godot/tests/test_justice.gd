extends TestCase
const Justice = preload("res://scripts/story/justice.gd")
func test_all_eleven_classes_first_match_wins() -> void:
	var cases := [
		[{"demon": true, "possessed": true, "yielded": true}, "banishing"],
		[{"possessed": true, "threat_active": true, "no_nonlethal_option": true}, "tragic_defence"],
		[{"possessed": true, "threat_active": true}, "killing_victim"],
		[{"yielded": true, "threat_active": true, "vengeance": true}, "murder_helpless"],
		[{"disarmed": true}, "murder_helpless"],
		[{"wounded_helpless": true}, "murder_helpless"],
		[{"fleeing": true, "threat_active": true}, "killing_fleeing"],
		[{"vengeance": true, "threat_active": true}, "vengeance"],
		[{"provoked_by_elias": true, "threat_active": true}, "unjust_aggression"],
		[{"defending_innocent": true, "threat_active": true, "under_lawful_authority": true}, "defence_innocent"],
		[{"under_lawful_authority": true, "threat_active": true}, "lawful_combat"],
		[{"threat_active": true}, "self_defence"],
		[{}, "unlawful_killing"],
	]
	for c in cases:
		eq(Justice.classify(c[0]), c[1], "First-match classification " + str(c[0]))

func test_witnesses_and_soul_are_separate() -> void:
	var snapshot: Dictionary = StoryState.to_dict().duplicate(true)
	StoryState.soul.grace = true
	var before: Dictionary = StoryState.soul.duplicate(true)
	Justice.record("justice_fixture", "spearman", "disciplined", "test", {"threat_active": true}, [])
	eq(StoryState.soul, before, "Self-defence does not alter the Soul")
	var kin := Justice.perceive("self_defence", {}, {"kin": true})
	check(kin.resentment and not kin.hunt, "Kin grieve, no automatic vendetta for defence")
	check(Justice.perceive("self_defence", {}, {"kin": true, "lied_to": true}).hunt)
	eq(Justice.perceive("self_defence", {"wounded_helpless": true}, {"mode": "arrived_late"}).perceived, "murder_helpless")
	eq(Justice.perceive("self_defence", {}, {"mode": "heard_only"}).perceived, "unknown")
	Justice.record("justice_fixture_yield", "spearman", "disciplined", "test", {"yielded": true}, [])
	check(not StoryState.soul.grace, "Deliberate killing of the helpless loses grace")
	StoryState.from_dict(snapshot)
