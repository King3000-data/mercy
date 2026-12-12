extends SceneTree
## Music pass v0.6 probe (manual, not part of runner.tscn): plays every BEATS entry of the 1295 demo
## through the real Music autoload, with two FireFX fires near a camera, and logs the cue and the
## Music/Ambience bus peaks for each beat ([MUSIC] lines, also in user://music_cues.log).
##   Godot --path godot --position 10000,10000 -s res://tests/music_probe.gd -- secs=5

const ORDER := ["p2_vespers", "p2_aumbry", "p3_song", "p3_ave", "p3_knock", "p5_bell", "p6_shouts",
	"p6_consume", "p6_door_breaks", "p7_tomas_down", "p8_knock", "p9_ugolino", "p9_curse", "p10_appear",
	"p10_expelled", "p11_vieri", "p11_absolution", "p11_lamp_out", "p12_cecco", "p13_dawn", "p13_oath"]
const SLICE := [["zone", "road"], ["zone", "chase_town"], ["fight", "combat"], ["fight", "legion"],
	["fight", "demons"], ["scene", "act1.corrado_gate"], ["boss", "boss_captain"], ["scene", "act1.corrado_turn"],
	["zone", "gate"], ["beat", "endcard"]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var secs := 5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("secs="):
			secs = float(a.trim_prefix("secs="))
	var music: Node = root.get_node("Music")
	var world := Node3D.new()
	root.add_child(world)
	current_scene = world
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 1.6, 0)
	var house: Node3D = FireFX.make("house", false)
	world.add_child(house)
	house.position = Vector3(5, 0, -4)
	var torch: Node3D = FireFX.make("torch", false)
	world.add_child(torch)
	torch.position = Vector3(-1.5, 1.8, -1)
	await create_timer(1.0).timeout
	print("[PROBE] fire voices=%d" % FireAmbience.voices())
	for id in ORDER:
		music.beat(id)
		await _sample(music, id, secs)
	for s in SLICE:
		if s[0] == "scene":
			music.beat_for_scene(s[1])
			await _sample(music, s[1], secs)
		elif s[0] == "beat":
			music.beat(s[1])
			await _sample(music, s[1], secs)
		else:
			music.hold("beat", "")
			_pk.clear()
			var t := 0.0
			while t < secs:   # per-frame request, like slice_level._music()
				music.request(s[0], s[1])
				await process_frame
				t += root.get_process_delta_time()
				_peak(t)
			_report(music, "%s:%s" % s)
	print("[PROBE] done fire voices=%d" % FireAmbience.voices())
	quit()


var _pk := {}


func _sample(music: Node, label: String, secs: float) -> void:
	_pk.clear()
	var t := 0.0
	while t < secs:
		await process_frame
		t += root.get_process_delta_time()
		_peak(t)
	_report(music, label)


func _peak(t: float) -> void:
	if t > 2.5:   # after the crossfade
		for b in ["Music", "Ambience"]:
			var i := AudioServer.get_bus_index(b)
			_pk[b] = maxf(float(_pk.get(b, -200.0)), AudioServer.get_bus_peak_volume_left_db(i, 0))


func _report(music: Node, label: String) -> void:
	print("[PROBE] %-22s cue=%-12s music_peak=%6.1f dB  amb_peak=%6.1f dB" % [label, music.target if music.target != "" else "<silence>", _pk.get("Music", -200.0), _pk.get("Ambience", -200.0)])
