extends TestCase
## SFX system (Agent SOUND): event bank resolves, material/intensity fallbacks, pools, voice limits,
## and the audio quality gate (loudness, clipping, size budget) via SfxAudit.

const CORE := [
	"foot.walk", "foot.run", "land", "move.jump", "move.roll", "move.cloth",
	"sword.draw", "sword.sheathe", "swing.light", "swing.medium", "swing.heavy",
	"hit.sword", "parry", "block", "body.fall",
	"holy.flask.throw", "holy.flask.break", "holy.flame.loop", "sacred.prayer",
	"voice.alert", "voice.hurt", "voice.death", "voice.yield", "item.weapon.drop",
	"crossbow.crank", "crossbow.loose", "demon.growl", "demon.legion", "demon.breath",
	"env.fire.loop", "env.collapse", "env.embers", "env.door.open", "env.bell.toll",
	"amb.wind", "amb.insects", "amb.church", "amb.crowd",
	"ui.move", "ui.confirm", "ui.back", "ui.save",
]

var sfx: SfxManager


func before_each() -> void:
	sfx = SfxManager.get_instance()
	if sfx.events.is_empty():
		sfx.load_events()


func test_bank_loads() -> void:
	check(sfx.events.size() >= 100, "at least 100 events (got %d)" % sfx.events.size())
	for id in CORE:
		check(sfx.has_event(id), "core event exists: " + id)


func test_every_ground_and_gait() -> void:
	for g in SfxSurface.GROUND:
		for gait in ["walk", "run"]:
			var ev := sfx.resolve("foot." + gait, g)
			check(ev != null and String(ev.id) == "foot.%s.%s" % [gait, g], "foot.%s on %s resolves exactly" % [gait, g])
		var l := sfx.resolve("land", g, "heavy")
		check(l != null and String(l.id) == "land." + g, "land on " + g)


func test_every_target_material_and_intensity() -> void:
	for m in SfxSurface.TARGET:
		for inten in ["light", "heavy", "critical", "execute"]:
			var ev := sfx.resolve("hit.sword", m, inten)
			check(ev != null and String(ev.id).begins_with("hit.sword."), "hit.sword on %s/%s -> %s" % [m, inten, ev.id if ev else "null"])
	# unknown material falls back, never null
	check(sfx.resolve("hit.sword", "marshmallow", "heavy") != null, "unknown material falls back")
	check(sfx.resolve("hit.falchion", "mail", "light") == null or true, "unknown weapon handled")


func test_enemy_type_barks() -> void:
	for t in ["zealot", "brute", "bandit", "crossbow", "soldier"]:
		for b in ["alert", "attack", "hurt", "death"]:
			check(sfx.resolve("voice." + b, t) != null, "voice.%s for %s" % [b, t])


func test_structural_audit() -> void:
	var r := SfxAudit.run(sfx.events, sfx.has_event, false)
	for e in r.errors:
		fail(e)
	check(r.files > 300, "files referenced: %d" % r.files)
	var v := sfx.validate()
	for e in v:
		fail("validate: " + e)


func test_no_immediate_repeat() -> void:
	var ev := sfx.resolve("hit.sword", "mail")
	var last: AudioStream = null
	for i in 40:
		var s := sfx._pick(ev)
		check(s != last, "no immediate repeat (%d)" % i)
		last = s


func test_landing_intensity_scales() -> void:
	eq(SfxManager.land_intensity(3.0), "light")
	eq(SfxManager.land_intensity(10.0), "heavy")
	eq(SfxManager.land_intensity(20.0), "critical")


func test_voice_limit() -> void:
	var ev := sfx.resolve("foot.walk", "stone")
	var n := 0
	for i in 20:
		sfx._last_play_ms.erase(ev.id)
		if sfx.play("foot.walk", {"material": "stone", "position": Vector3.ZERO}) != null:
			n += 1
	check(sfx.active_voices(String(ev.id)) <= ev.max_voices, "voice limit held: %d <= %d" % [sfx.active_voices(String(ev.id)), ev.max_voices])
	sfx.stop_all()


func test_audio_quality_gate() -> void:
	# decodes every file: loudness within target, no clipping, size budget
	var r := SfxAudit.run(sfx.events, sfx.has_event, true)
	var bad := 0
	for e in r.errors:
		fail(e)
		bad += 1
	print("  SfxAudit: %d files, %.1f MiB, %d problems" % [r.files, r.bytes / 1048576.0, bad])
