extends TestCase
func test_wallwalk_branches_without_a_spawn_gap() -> void:
	var path := "res://scripts/level/style_fork.gd"
	check(ResourceLoader.exists(path),"wall-walk route exists")
	if not ResourceLoader.exists(path):return
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SliceLevel.LAYOUT))
	var points:=PackedVector3Array()
	for p in d.main_lane.points:points.append(Vector3(p[0],p[1],p[2]))
	var main:=Rail.new(points)
	var fork:Rail=load(path).route(main)
	near(fork.pos(0).distance_to(main.pos(48.0)),0.0,0.001,"continuous junction")
	check(fork.ground(fork.length)>fork.ground(0)+6.0,"route reaches real wall height")
	for i in range(1,int(fork.length)):
		check(absf(fork.ground(i)-fork.ground(i-1))<0.65,"walkable ramp gradient")
