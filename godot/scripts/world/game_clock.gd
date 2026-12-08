class_name GameClock
extends Node
## Time of day for the world. Advances slowly (default 1 game hour per 6 real minutes) and drives the
## sun angle/colour, sky and ambient. Night is kept readable (the user's recurring note: scenes too dark):
## ambient and moonlight floors are high enough to read silhouettes and rim light.

signal hour_changed(hour: float)

@export var hour := 16.5
@export var game_hours_per_real_second := 1.0 / 360.0
var sun: DirectionalLight3D
var env: Environment
var sky: ProceduralSkyMaterial
var dim := 0.0
var _dim_target := 0.0
var _dim_speed := 1.0
var _last_emit := -1
## Per-area colour script (set by the level from the player's position): sun tint/energy,
## ambient (shadow) colour and sky mid colour. Keeps dusk, but with a real value range.
var palette := {"sun": Color(1.0, 0.74, 0.46), "energy": 2.3, "amb": Color(0.27, 0.29, 0.50), "sky": Color("c99a86")}


func bind(s: DirectionalLight3D, e: Environment, k: ProceduralSkyMaterial) -> void:
	sun = s
	env = e
	sky = k
	apply()


func _process(delta: float) -> void:
	if not get_meta("frozen", false) and not (is_instance_valid(Game.level) and Game.level.busy):
		hour = fposmod(hour + delta * game_hours_per_real_second, 24.0)
	dim = move_toward(dim, _dim_target, delta / maxf(_dim_speed, 0.01))
	# v0.3 perf: every sun/sky-parameter change re-bakes the sky radiance cubemap (~3 ms on an Iris
	# Xe). The clock moves 1 game hour per 6 real minutes, so re-apply only when the sun has moved a
	# visible amount (1 game minute = 6 s real, 0.15 deg) or the event dimming has changed.
	if absf(hour - _applied_hour) >= 1.0 / 60.0 or absf(dim - _applied_dim) >= 0.01 or (dim != _applied_dim and dim == _dim_target):
		apply()
	if int(hour * 4.0) != _last_emit:
		_last_emit = int(hour * 4.0)
		hour_changed.emit(hour)


## Temporary darkening for supernatural events (0 = none, 1 = strong); eases over `seconds`.
func dim_for_event(amount: float, seconds: float) -> void:
	_dim_target = amount
	_dim_speed = seconds


## 0 at night, 1 at noon (smooth).
static func daylight(h: float) -> float:
	var x := (h - 6.0) / 12.0 # 0 at 6:00, 1 at 18:00
	if x <= 0.0 or x >= 1.0:
		return 0.0
	return sin(x * PI)


static func sun_pitch(h: float) -> float:
	return -maxf(4.0, daylight(h) * 62.0)


var _applied_hour := -100.0
var _applied_dim := -1.0

func apply() -> void:
	if sun == null:
		return
	_applied_hour = hour
	_applied_dim = dim
	var d := daylight(hour)
	var dusk := clampf(1.0 - absf(d - 0.25) / 0.38, 0.0, 1.0) # warm band near sunrise/sunset
	var is_day := d > 0.02
	sun.rotation_degrees = Vector3(sun_pitch(hour) if is_day else -48.0, -40.0 + (hour - 12.0) * 9.0 if is_day else 150.0, 0.0)
	var day_col := Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.77, 0.53), dusk)
	var night_col := Color(0.55, 0.65, 1.0)
	sun.light_color = day_col if is_day else night_col
	sun.light_energy = (lerpf(1.0, 1.8, d) if is_day else 0.5) * (1.0 - dim * 0.6)
	if env and env.has_meta("painted_style"):
		var p: Dictionary = palette
		sun.light_color = (p.sun as Color).lerp(night_col, 1.0 - minf(1.0, d * 4.0))
		sun.light_energy = (float(p.energy) if is_day else 0.6) * (1.0 - dim * 0.6)
		env.ambient_light_color = (p.amb as Color).lerp(Color(0.12, 0.13, 0.26), 1.0 - minf(1.0, d * 4.0)).lerp(Color(0.10, 0.06, 0.10), dim * 0.5)
	if env:
		# v0.5: painted style gets more fill so the town sits in the sky's value range
		env.ambient_light_energy = lerpf(0.65, 0.95, d) * (1.0 - dim * 0.4) * (1.55 if env.has_meta("painted_style") else 1.0)
		env.fog_light_color = Color(0.62, 0.66, 0.74).lerp(Color(0.75, 0.5, 0.35), dusk).lerp(Color(0.12, 0.13, 0.2), 1.0 - minf(1.0, d * 4.0))
	if env and env.sky and env.sky.sky_material is ShaderMaterial:
		var paint := env.sky.sky_material as ShaderMaterial
		var night := clampf(1.0-d*4.0,0.0,1.0)
		paint.set_shader_parameter("mid_col",(palette.sky as Color).lerp(Color("242b52"),maxf(night,dim*0.8)))
		paint.set_shader_parameter("energy",1.0-maxf(night,dim)*0.6)
	if sky:
		var top := Color(0.34, 0.48, 0.72).lerp(Color(0.22, 0.24, 0.42), dusk).lerp(Color(0.04, 0.05, 0.11), 1.0 - minf(1.0, d * 4.0))
		var hor := Color(0.70, 0.72, 0.74).lerp(Color(0.95, 0.55, 0.3), dusk).lerp(Color(0.2, 0.12, 0.1), 1.0 - minf(1.0, d * 4.0))
		sky.sky_top_color = top.lerp(Color(0.06, 0.03, 0.05), dim)
		sky.sky_horizon_color = hor.lerp(Color(0.12, 0.05, 0.05), dim)
		sky.ground_horizon_color = hor * 0.6
