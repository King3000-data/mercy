extends Node
var level: Node
func _ready() -> void:
	level=get_parent();run.call_deferred()
func walk(action: String, target: float) -> bool:
	Input.action_press(action)
	var until:=Time.get_ticks_msec()+25000
	while Time.get_ticks_msec()<until:
		await get_tree().physics_frame
		if absf(level.player.u-target)<0.5:break
	Input.action_release(action)
	var passed:bool=absf(level.player.u-target)<0.5
	print("FORK_LEG action=",action," passed=",passed," u=",level.player.u," pos=",level.player.position)
	if not passed:
		for i in level.player.get_slide_collision_count():
			var c:KinematicCollision3D=level.player.get_slide_collision(i)
			print("FORK_BLOCKER ",c.get_collider().get_path()," normal=",c.get_normal())
	return passed
func run() -> void:
	level.busy=false
	level.player.set_cutscene(false)
	StoryState.set_flag("slice_intro_seen");StoryState.set_flag("slice_tomas_done")
	level.player.u=48.0;level.player.y=level.rail.ground(48);level.player._place()
	await get_tree().create_timer(0.5).timeout
	var before:Vector3=level.player.position
	Input.action_press("path_up")
	for i in 3:await get_tree().physics_frame
	Input.action_release("path_up")
	var entered:bool=level.style_fork.active
	print("FORK_INPUT_ENTER ",entered)
	# helper #5: verify the wall-walk music cue ("ridge" on the zone layer while the fork is active)
	await get_tree().create_timer(2.5).timeout
	print("FORK_MUSIC on_wall target=",Music.target," zone_req=",Music._requests.get("zone","")," fork_active=",level.style_fork.active)
	var continuous:=before.distance_to(level.rail.pos(0))<0.15
	var ascent:=await walk("move_right",level.u_max)
	var descent:=await walk("move_left",0)
	Input.action_press("path_down")
	for i in 3:await get_tree().physics_frame
	Input.action_release("path_down")
	var returned:bool=not level.style_fork.active
	print("FORK_INPUT_RETURN ",returned)
	await get_tree().create_timer(2.5).timeout
	print("FORK_MUSIC back_on_street target=",Music.target," zone_req=",Music._requests.get("zone",""))
	print("FORK_COMPLETE continuous=",continuous," ascent=",ascent," descent=",descent," main_u=",level.player.u)
	get_tree().quit(0 if entered and returned and continuous and ascent and descent else 2)
