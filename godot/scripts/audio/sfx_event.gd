@tool
class_name SfxEvent
extends Resource
## One sound EVENT (not a raw file): a pool of variations + how to play them.
##
## Designers add sounds without code: duplicate any .tres under res://assets/audio/sfx/events/,
## change `id`, drop new .ogg files into `streams`. The bank picks it up on the next run.
##
## Ids are dotted paths. The runtime resolves the most specific event first, so
## `Sfx.play("hit.sword", {"material": "mail", "intensity": "heavy"})` tries
##   hit.sword.mail.heavy -> hit.sword.mail -> (material fallbacks, e.g. mail -> plate) -> hit.sword.heavy -> hit.sword
## Material fallbacks live in SfxSurface.FALLBACK.

enum Steal { OLDEST, QUIETEST, NONE }

@export var id: StringName = &""
## Loudness family (SfxAudit.TARGETS): ui, foley, swing, combat, impact, voice, creature, env,
## sacred, loop, ambience.
@export var category: String = "combat"
@export var streams: Array[AudioStream] = []

@export_group("Variation")
@export_range(-40.0, 12.0, 0.1) var volume_db: float = 0.0
## +/- random dB per play.
@export_range(0.0, 12.0, 0.1) var volume_jitter_db: float = 1.5
@export_range(0.25, 4.0, 0.01) var pitch_min: float = 0.94
@export_range(0.25, 4.0, 0.01) var pitch_max: float = 1.06
## Never play the same variation twice in a row (and avoid the last two when the pool has 4+).
@export var no_repeat: bool = true

@export_group("Routing")
## World (gets the per-space reverb), Voice (barks, also reverbed), UI (dry), Ambience (dry beds).
@export var bus: StringName = &"World"
@export var spatial: bool = true
@export var loop: bool = false
@export_range(1.0, 200.0, 0.5) var max_distance: float = 45.0
## Distance (m) at which the sound is at full volume (inverse-distance attenuation).
@export_range(0.1, 50.0, 0.1) var unit_size: float = 8.0
## Ray-cast occlusion (muffle + quieter when world geometry blocks the listener).
@export var occlusion: bool = true

@export_group("Limits")
@export_range(1, 32) var max_voices: int = 4
@export var steal: Steal = Steal.OLDEST
## Minimum seconds between two plays of this event (0 = none). Extra requests are dropped.
@export_range(0.0, 5.0, 0.005) var cooldown: float = 0.0
## Higher survives global voice stealing.
@export_range(0, 10) var priority: int = 5

@export_group("Layers")
## Other event ids fired together with this one (same position and options).
@export var layers: PackedStringArray = []
## Fired when the hit-stop ends (pass "hitstop" seconds in the play options); ring-outs, debris.
@export var tail_layers: PackedStringArray = []
## Extra layers by intensity: {"heavy": PackedStringArray([...]), "critical": ..., "execute": ...}
@export var intensity_layers: Dictionary = {}
## dB offset by intensity: {"light": -2.0, "heavy": 1.5, "critical": 3.0}
@export var intensity_volume_db: Dictionary = {}
@export_range(0.0, 3.0, 0.01) var delay: float = 0.0

@export_group("Mix")
## 0 = no ducking, 1 = full. Music (and ambience) dip under this event.
@export_range(0.0, 1.0, 0.01) var duck_music: float = 0.0
@export_range(0.0, 5.0, 0.01) var duck_time: float = 0.35

@export_group("Notes")
## Source/licence note (the authoritative list is godot/CREDITS.md).
@export_multiline var notes: String = ""


func is_valid() -> bool:
	if id == &"" or streams.is_empty():
		return false
	for s in streams:
		if s == null:
			return false
	return pitch_min <= pitch_max
