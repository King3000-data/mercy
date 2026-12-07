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
	var Style=preload("res://scripts/world/style_world.gd")
	var wood:=Style.material("wood")
	var walk:=Style.material("piazza_walkway")
	var masonry:=Style.material("city_wall_masonry")
	for i in wall.pts.size()-1:
		var a:=wall.pts[i];var b:=wall.pts[i+1]
		var body:=StaticBody3D.new();body.collision_mask=0
		# v0.2c: a stair's smooth ramp is a capsule-only proxy (layer 64); the visible treads get exact
		# collision on the feet-only layer 32, so foot IK stands on the real treads (no sinking).
		body.collision_layer=64 if b.y-a.y>2.0 else 1
		add_child(body)
		body.position=(a+b)*0.5-Vector3.UP*0.12
		body.basis=Basis.looking_at((b-a).normalized(),Vector3.UP)
		var len:=a.distance_to(b)+0.05
		var shape:=BoxShape3D.new();shape.size=Vector3(1.9,0.24,len)
		var col:=CollisionShape3D.new();col.shape=shape;body.add_child(col)
		if b.y-a.y>2.0:
			_stair(a,b,wood)
		else:
			_wall_top(a,b,walk,masonry)
## Masonry wall top (Round 2): wall body reaching the ground, a stone-flagged walkway (cammino di
## ronda), a low camera-side parapet acting as the foreground lip and a crenellated outer parapet.
func _wall_top(a:Vector3,b:Vector3,walk:Material,masonry:Material) -> void:
	var dir:=(b-a).normalized();var len:=a.distance_to(b)
	var flat:=Vector3(dir.x,0,dir.z).normalized()
	var side:=flat.cross(Vector3.UP).normalized()
	var u0:=wall.closest_u(a,0.0);var cam:=wall.side(u0+0.1)
	if cam.dot(side)<0:side=-side
	var bas:=Basis.looking_at(dir,Vector3.UP)
	var env=level.env
	var lowest:=minf(a.y,b.y)
	for t: float in [0.0,0.25,0.5,0.75,1.0]:
		var q: Vector3=a.lerp(b,t)
		for o: float in [-1.4,0.0,1.4]:
			var w: Vector3=q+side*o
			if env.has_method("height_at"):lowest=minf(lowest,env.height_at(w.x,w.z))
	var top:=(a.y+b.y)*0.5
	_box((a+b)*0.5+Vector3.UP*((lowest-1.0-top)*0.5-0.2),Vector3(3.0,top-lowest+0.8,len+0.4),bas,masonry)
	# flagstones, each a slightly different slab
	var n:=maxi(1,int(len/0.7))
	for k in n:
		var q:=a.lerp(b,(k+0.5)/n)
		_box(q-Vector3.UP*0.05,Vector3(1.9,0.10,len/n-0.04),bas,walk)
	# low parapet on the camera side (the foreground ledge), with weathered coping
	_box((a+b)*0.5+side*1.25+Vector3.UP*0.22,Vector3(0.5,0.64,len+0.4),bas,masonry)
	_box((a+b)*0.5+side*1.25+Vector3.UP*0.58,Vector3(0.62,0.10,len+0.4),bas,walk)
	# outer parapet with merlons and crenels on the far side
	_box((a+b)*0.5-side*1.25+Vector3.UP*0.55,Vector3(0.55,1.3,len+0.4),bas,masonry)
	var m:=0.0
	while m<len-0.6:
		var q:=a.lerp(b,(m+0.6)/len)
		_box(q-side*1.25+Vector3.UP*1.75,Vector3(0.55,1.1,1.2),bas,masonry)
		_box(q-side*1.25+Vector3.UP*2.33,Vector3(0.65,0.08,1.3),bas,walk)
		m+=2.2
func _stair(a:Vector3,b:Vector3,wood:Material) -> void:
	# Interpretive timber access stair: treads, two stringers, and posts down to the ground.
	var steps:=ceili((b.y-a.y)/0.22)
	var yaw:=atan2(b.x-a.x,b.z-a.z)
	for j in steps:
		var tread:=MeshInstance3D.new();var bm:=BoxMesh.new()
		bm.size=Vector3(1.9,0.08,0.42);bm.material=wood;tread.mesh=bm
		add_child(tread);tread.position=a.lerp(b,float(j)/steps)
		tread.rotation.y=yaw
		var tb:=StaticBody3D.new();tb.collision_layer=32;tb.collision_mask=0
		var ts:=BoxShape3D.new();ts.size=bm.size
		var tc:=CollisionShape3D.new();tc.shape=ts;tb.add_child(tc)
		add_child(tb);tb.transform=tread.transform
	var dir:=(b-a).normalized();var side:=Vector3(dir.x,0,dir.z).normalized().cross(Vector3.UP).normalized()
	for s: float in [-1.0,1.0]:
		_box((a+b)*0.5+side*s*1.0-Vector3.UP*0.12,Vector3(0.12,0.32,a.distance_to(b)),Basis.looking_at(dir,Vector3.UP),wood)
	for k in range(1,6):
		var q:=a.lerp(b,k/6.0)
		for s: float in [-1.0,1.0]:
			var g:=q.y-0.3
			if level.env.has_method("height_at"):g=level.env.height_at(q.x,q.z)
			var h:=maxf(q.y-g,0.2)
			_box(Vector3(q.x,g+h*0.5-0.2,q.z)+side*s*1.0,Vector3(0.16,h,0.16),Basis(),wood)
func _box(p:Vector3,size:Vector3,b:Basis,m:Material) -> void:
	var mi:=MeshInstance3D.new();var bm:=BoxMesh.new();bm.size=size;bm.material=m;mi.mesh=bm
	add_child(mi);mi.transform=Transform3D(b,p)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
