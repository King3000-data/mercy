extends Node3D
## Interpretive timber access stair and optional wall-walk spur, not a claim about a surviving stair.
const ENTRY := 48.0
var level: Node
var main: Rail
var wall: Rail
var active := false
var cooldown := 0.0
static func route(street: Rail) -> Rail:
	return Rail.new(PackedVector3Array([street.pos(ENTRY),Vector3(34.0,1.6,14.0),Vector3(32.0,11.8,35.0),Vector3(33.0,11.6,38.2),Vector3(26.2,11.3,49.3),Vector3(21.0,11.0,54.4)]))
func build(lvl: Node) -> void:
	name="WallWalk_ground"
	level=lvl;main=lvl.rail;wall=route(main)
	var mat:=preload("res://scripts/world/style_world.gd").material("wood")
	for i in wall.pts.size()-1:
		var a:=wall.pts[i];var b:=wall.pts[i+1]
		var body:=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0
		add_child(body)
		body.position=(a+b)*0.5-Vector3.UP*0.12
		body.basis=Basis.looking_at((b-a).normalized(),Vector3.UP)
		var box:=BoxMesh.new();box.size=Vector3(1.9,0.24,a.distance_to(b)+0.05);box.material=mat
		var mi:=MeshInstance3D.new();mi.mesh=box;body.add_child(mi)
		var shape:=BoxShape3D.new();shape.size=box.size
		var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col)
		# Horizontal treads over the collision ramp.
		if b.y-a.y>2.0:
			var steps:=ceili((b.y-a.y)/0.22)
			for j in steps:
				var tread:=MeshInstance3D.new();var bm:=BoxMesh.new()
				bm.size=Vector3(1.9,0.08,0.42);bm.material=mat;tread.mesh=bm
				add_child(tread);tread.position=a.lerp(b,float(j)/steps)
				tread.rotation.y=atan2(b.x-a.x,b.z-a.z)
func update(delta: float) -> void:
	cooldown=maxf(0,cooldown-delta)
	if level.busy or level.active_enc>=0 or cooldown>0:return
	var p:Player=level.player
	if not active and absf(p.u-ENTRY)<0.65:
		level.hud.prompt_lbl.text=Devices.hint("path_up")+"  Wall-walk  ·  optional vista"
		if Input.is_action_just_pressed("path_up"):enter()
	elif active and p.u<0.7:
		level.hud.prompt_lbl.text=Devices.hint("path_down")+"  Return to the street"
		if Input.is_action_just_pressed("path_down"):leave()
	elif active:
		level.hud.prompt_lbl.text="Wall-walk  ·  turn back to return to the street"
func enter() -> void:
	active=true;cooldown=0.5
	level.rail=wall;level.u_max=wall.length-0.4
	level.player.u=0;level.player.lat=0;level.player.lat_target=0
	level.cam_u=0
func leave() -> void:
	active=false;cooldown=0.5
	level.rail=main;level.u_max=minf(main.length-2.0,219.0)
	level.player.u=ENTRY;level.player.lat=0;level.player.lat_target=0
	level.cam_u=ENTRY
	level.hud.prompt_lbl.text=""
