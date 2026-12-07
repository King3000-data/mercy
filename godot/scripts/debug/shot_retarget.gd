extends SceneTree
var f := 0
var aps: Array = []
func _init() -> void:
	var root3 := Node3D.new()
	get_root().add_child.call_deferred(root3)
	var cam := Camera3D.new(); cam.position = Vector3(0, 1.0, 6.5); root3.add_child(cam)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); root3.add_child(sun)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.3,0.3,0.35); env.environment.ambient_light_color = Color(0.6,0.6,0.6); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; root3.add_child(env)
	var anims := ["Idle", "Jog_Fwd", "Sword_Attack", "Roll", "Jump", "Hit_Chest"]
	var times := [0.3, 0.3, 0.45, 0.4, 0.3, 0.2]
	for i in anims.size():
		var m: Node3D = (load("res://assets/characters/elias/elias.glb") as PackedScene).instantiate()
		root3.add_child(m)
		m.position = Vector3(-4.5 + i * 1.8, 0, 0)
		m.rotation_degrees.y = 60
		var skel: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var ap := AnimationPlayer.new(); m.add_child(ap)
		var lib := Retarget.library_for(m, skel, PackedStringArray([anims[i]]))
		ap.add_animation_library("", lib)
		ap.play(anims[i]); ap.seek(times[i] * ap.current_animation_length, true); ap.pause()
	print("built")
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		get_root().get_texture().get_image().save_png("C:/Users/Jared King/AppData/Local/hermes/cache/scratch/retarget.png")
		print("SAVED")
		return true
	return false
