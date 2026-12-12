class_name FireLight
extends OmniLight3D
## Warm flickering fire light: layered noise on energy plus a few-mm wobble of the light position,
## so shadows and pools breathe like a real flame. Cheap (no per-frame allocations).
@export var base_energy := 1.6
var _t := 0.0
var _seed := 0.0
var _origin := Vector3.ZERO

func _ready() -> void:
	_seed = randf() * 100.0
	_origin = position
	light_energy = base_energy

func _process(delta: float) -> void:
	_t += delta
	var t := _t + _seed
	var f := 0.82 + 0.10 * sin(t * 7.1) + 0.06 * sin(t * 13.7 + 1.3) + 0.04 * sin(t * 23.1 + 0.4)
	light_energy = base_energy * f
	position = _origin + Vector3(sin(t * 5.3) * 0.015, sin(t * 6.1 + 2.0) * 0.012, 0.0)
