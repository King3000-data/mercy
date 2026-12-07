extends RefCounted
## Design 09 §2a.3: deterministic, ordered, all facts recorded before state changes.
const TAGS := ["threat_active", "defending_innocent", "yielded", "disarmed", "fleeing", "wounded_helpless", "under_lawful_authority", "provoked_by_elias", "possessed", "demon", "vengeance", "no_nonlethal_option", "will_bring_harm", "verbal_escalation", "sacramental"]
const GRAVE := ["killing_victim", "murder_helpless", "killing_fleeing", "vengeance", "unjust_aggression", "unlawful_killing"]

static func context(values: Dictionary) -> Dictionary:
	var out := {}
	for tag in TAGS:
		out[tag] = bool(values.get(tag, false))
	out["deliberate"] = bool(values.get("deliberate", true))
	return out

static func classify(values: Dictionary) -> String:
	var c := context(values)
	if c.demon: return "banishing"
	if c.possessed and c.threat_active and c.no_nonlethal_option: return "tragic_defence"
	if c.possessed: return "killing_victim"
	if c.yielded or c.disarmed or c.wounded_helpless: return "murder_helpless"
	if c.fleeing and not c.will_bring_harm: return "killing_fleeing"
	if c.vengeance: return "vengeance"
	if c.provoked_by_elias and c.threat_active: return "unjust_aggression"
	if c.threat_active and c.defending_innocent: return "defence_innocent"
	if c.threat_active and c.under_lawful_authority: return "lawful_combat"
	if c.threat_active: return "self_defence"
	return "unlawful_killing"

static func record(who: String, kind: String, personality: String, where: String, values: Dictionary, witnesses: Array = []) -> String:
	var c := context(values)
	var result := classify(c)
	StoryState.log_consequence("lethal_context", who, result, where, {"context": c, "witnesses": witnesses.duplicate(true)})
	if result != "banishing":
		StoryState.kill(who, result, where)
	if result in GRAVE:
		var venial: bool = (result == "killing_victim" and not c.deliberate) or (result == "unjust_aggression" and c.verbal_escalation)
		if venial:
			StoryState.add_vice(4.0)
		else:
			StoryState.fall_from_grace(result, where)
			StoryState.add_vice(15.0)
		if result == "murder_helpless":
			StoryState.record_execution(who, kind, personality, where)
			var v: Dictionary = StoryState.soul.get("vices", {})
			v["wrath"] = float(v.get("wrath", 0)) + 15.0
			v["cruelty"] = float(v.get("cruelty", 0)) + 10.0
			StoryState.soul["vices"] = v
	elif result == "defence_innocent":
		StoryState.add_virtue("fortitude", 4.0)
		StoryState.add_virtue("charity", 2.0)
	elif result == "banishing" and c.sacramental:
		StoryState.add_virtue("faith", 1.0)
	for witness in witnesses:
		var judgement := perceive(result, c, witness)
		StoryState.log_consequence("witness", str(witness.get("id", "")), judgement.perceived, where, judgement)
		var event := "executed" if judgement.perceived in GRAVE else "helped"
		StoryState.rep.report(event, [str(witness.get("id", ""))], "")
	return result

static func perceive(result: String, c: Dictionary, witness: Dictionary) -> Dictionary:
	var mode := str(witness.get("mode", "saw_whole"))
	var perceived := result
	if mode == "arrived_late" and (c.get("yielded", false) or c.get("wounded_helpless", false)):
		perceived = "murder_helpless"
	elif mode == "heard_only":
		perceived = str(witness.get("heard_class", "unknown"))
	var kin := bool(witness.get("kin", false)) and result != "banishing"
	return {"perceived": perceived, "mode": mode, "kin": kin, "resentment": kin, "hunt": kin and (result in GRAVE or bool(witness.get("lied_to", false))), "arrived_at": witness.get("arrived_at", 0.0)}
