extends Node
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	var level=get_parent()
	level.busy=true;level.player.set_cutscene(true)
	var demon:=Enemy.new()
	level.add_child(demon)
	demon.setup_enemy(level,"larva",level.player.u+3.0)
	await get_tree().create_timer(2.0).timeout
	demon.banish()
	await get_tree().create_timer(3.0).timeout
	print("STYLE_BANISH_LIFECYCLE complete")
	get_tree().quit()
