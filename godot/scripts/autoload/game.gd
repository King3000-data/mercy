extends Node
## Game (autoload): shared runtime services for gameplay code.
## - hit-stop (real-time freeze of Engine.time_scale), camera shake requests
## - attack tokens: at most MAX_ATTACKERS enemies may be in wind-up/attack on the player at once
## - (per-NPC consequences, karma and branching live in the StoryState autoload)
## - pause state, current level / player references, music priority resolution each frame

signal shake_requested(amount: float)
signal hitstop_started(seconds: float)
signal paused_changed(paused: bool)
signal toast(text: String, seconds: float)

const MAX_ATTACKERS := 2

var player: Node3D = null
var level: Node = null
var camera: Node = null
var paused := false
## Room key-light direction on screen (x right, y up), set per level; DRAW's drawn_cel rim reads it
## (draw-to-fix-handoff §2). Church: windows upper left.
var key_dir_screen := Vector2(-0.6, 0.8)
## true while a run is being played (playtime counts); false in menus / lab
var in_run := false

var _hitstop_left := 0.0
var _tokens: Array = [] # enemies currently holding an attack token


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	# hit-stop runs on real (unscaled) time
	if _hitstop_left > 0.0:
		_hitstop_left -= delta / maxf(Engine.time_scale, 0.0001) if Engine.time_scale > 0.0 else delta
		if _hitstop_left <= 0.0:
			Engine.time_scale = 1.0
	_tokens = _tokens.filter(func(e): return is_instance_valid(e) and e.is_inside_tree())
	if in_run and not get_tree().paused:
		StoryState.rep.advance(delta)
	Music.resolve()
	Music.clear_requests()


# ---- feel ---------------------------------------------------------------

## Freezes gameplay for `seconds` of real time (55 ms light, 80 ms heavy in the prototype).
func hitstop(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_hitstop_left = maxf(_hitstop_left, seconds)
	Engine.time_scale = 0.02
	hitstop_started.emit(seconds)


func in_hitstop() -> bool:
	return _hitstop_left > 0.0


func shake(amount: float) -> void:
	shake_requested.emit(amount)


func show_toast(text: String, seconds := 1.6) -> void:
	toast.emit(text, seconds)


func set_paused(p: bool) -> void:
	paused = p
	get_tree().paused = p
	Music.duck = 0.4 if p else 1.0
	paused_changed.emit(p)


# ---- attack tokens ------------------------------------------------------

func request_token(enemy: Node) -> bool:
	if enemy in _tokens:
		return true
	if _tokens.size() >= MAX_ATTACKERS:
		return false
	_tokens.append(enemy)
	return true


func release_token(enemy: Node) -> void:
	_tokens.erase(enemy)


func token_count() -> int:
	return _tokens.size()
