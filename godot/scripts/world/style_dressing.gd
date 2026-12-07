extends Node3D
## Original MERCY dressing, metre-scaled and seeded. Does not alter OSM footprints/collision.
const Style = preload("res://scripts/world/style_world.gd")
var rail: Rail
var env: Node
var rng := RandomNumberGenerator.new()
var batches := {}
var meshes := {}

func build(lvl: Node, layout: Dictionary) -> void:
	name = "PaintedDressing"
	rail = lvl.rail
	env = lvl.env
	rng.seed = 13000310
	var leaf := SphereMesh.new()
	leaf.radius = 1.0
	leaf.height = 2.0
	leaf.radial_segments = 12
	leaf.rings = 6
	leaf.material = Style.material("foliage")
	meshes["canopy"] = leaf
	var foreground := leaf.duplicate() as SphereMesh
	foreground.material = Style.material("foliage")
	foreground.material.set_shader_parameter("pigment",Color("273b34"))
	meshes["foreground_leaves"] = foreground
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.7
	trunk.bottom_radius = 1.0
	trunk.height = 1.0
	trunk.radial_segments = 7
	trunk.rings = 1
	trunk.material = Style.material("wood")
	meshes["trunk"] = trunk
	var rock := SphereMesh.new()
	rock.radius = 1.0
	rock.height = 2.0
	rock.radial_segments = 6
	rock.rings = 3
	rock.material = Style.material("stone")
	meshes["verge_stone"] = rock
	meshes["grass"] = _grass_mesh()
	var flowers := SphereMesh.new()
	flowers.radius = 0.025
	flowers.height = 0.025
	flowers.radial_segments = 5
	flowers.rings = 2
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("dac8df")
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flowers.material = fm
	meshes["flowers"] = flowers
	var count := 0
	var candidates: Array = []
	for v in layout.vegetation:
		var p := Vector3(v.pos[0], v.pos[1], v.pos[2])
		var u := _nearest(p)
		v["distance_to_lane"] = p.distance_squared_to(rail.pos(u))
		candidates.append(v)
	candidates.sort_custom(func(a,b): return a.distance_to_lane < b.distance_to_lane)
	for v in candidates:
		if v.sp not in ["olive", "cypress", "holm_oak"]: continue
		var p := Vector3(v.pos[0], v.pos[1], v.pos[2])
		var u := _nearest(p)
		var distance := p.distance_to(rail.pos(u))
		if distance < 4.5 or distance > 100.0: continue
		if count > 140: break
		_tree(p, str(v.sp), float(v.s))
		count += 1
	# Irregular, low verges: leave the central 3m gameplay corridor clear.
	for i in 1800:
		var u := rng.randf_range(0, 222)
		var side := -1.0 if i % 2 == 0 else 1.0
		var lateral := side * rng.randf_range(2.2, 5.6)
		var p := rail.pos(u, lateral)
		p.y = env.height_at(p.x,p.z)
		var s := rng.randf_range(0.16, 0.42)
		_put("grass", p, Vector3(s,s,s), rng.randf()*TAU)
		if i % 3 == 0:
			_put("flowers",p+Vector3(0,s*0.5,0),Vector3.ONE,rng.randf()*TAU)
		if i % 8 == 0:
			_put("verge_stone",p,Vector3(s*0.55,s*0.3,s*0.4),rng.randf()*TAU)
	# Modest roadside carts at authored interpretive locations, never across the rail.
	for u in [25.0, 82.0, 143.0, 202.0]:
		_cart(u)
	for piece in layout.pieces:
		if piece.piece == "monteriggioni_garden":
			_tree(Vector3(piece.pos[0],piece.pos[1],piece.pos[2]),"olive",1.0)
	# Close dark planting masks the broad terrain without masking the central walkable strip.
	for i in 120:
		var u := float(i)*1.85
		var p := rail.pos(u,7.7+rng.randf_range(-0.4,0.4))
		p.y = env.height_at(p.x,p.z)+1.3
		for j in 3:
			_put("foreground_leaves",p+Vector3(rng.randf_range(-0.6,0.6),rng.randf_range(-0.15,0.15),rng.randf_range(-0.4,0.4)),Vector3(0.9,0.95,0.75),rng.randf()*TAU)
	_flush()
	print("STYLE_DRESSING trees=",count," batches=",batches.size())

func _nearest(p: Vector3) -> float:
	var best := 0.0
	var dist := INF
	for u in range(0,223,4):
		var d := p.distance_squared_to(rail.pos(float(u)))
		if d < dist: dist=d; best=float(u)
	return best

func _put(key: String, p: Vector3, scale: Vector3, yaw: float) -> void:
	var span := 4.0 if key == "foreground_leaves" else 32.0
	var chunk := Vector2i(floori(p.x/span),floori(p.z/span))
	var id := key+str(chunk)
	if not batches.has(id): batches[id]={"key":key,"transforms":[]}
	batches[id].transforms.append(Transform3D(Basis(Vector3.UP,yaw).scaled(scale),p))

func _tree(p: Vector3, species: String, scale: float) -> void:
	var cypress := species == "cypress"
	var height := (11.5 if cypress else 5.2)*scale
	_put("trunk",p+Vector3.UP*height*0.3,Vector3(0.19,height*0.6,0.19),rng.randf()*TAU)
	if cypress:
		for j in 5:
			var t := float(j)/4.0
			_put("canopy",p+Vector3.UP*(height*(0.40+t*0.45)),Vector3(0.72*(1.0-t*0.65),height*0.22,0.72*(1.0-t*0.65)),rng.randf()*TAU)
	else:
		for j in 8:
			var a := j*TAU/8.0
			var at := p+Vector3(cos(a)*1.25,height*0.72+sin(a*3)*0.35,sin(a)*1.25)*scale
			_put("canopy",at,Vector3(1.4,0.9,1.2)*scale,rng.randf()*TAU)

func _flush() -> void:
	for id in batches:
		var b: Dictionary=batches[id]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[b.key]
		mm.instance_count=b.transforms.size()
		for i in mm.instance_count:mm.set_instance_transform(i,b.transforms[i])
		var n:=MultiMeshInstance3D.new()
		n.name=b.key
		n.multimesh=mm
		n.visibility_range_end=160.0 if b.key in ["canopy","trunk"] else 45.0
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _grass_mesh() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 9:
		var a:=j*2.399
		var side:=Vector3(cos(a),0,sin(a))*0.04
		var base:=Vector3(sin(a),0,cos(a))*0.11
		var middle:=base+Vector3(0,0.44+0.2*sin(j),0)+side
		var tip:=middle+Vector3(0,0.3,0)+side*2
		for tri in [[base-side,base+side,middle+side*0.5],[base-side,middle+side*0.5,middle-side*0.5],[middle-side*0.5,middle+side*0.5,tip]]:
			for p in tri:st.set_normal(Vector3.UP);st.add_vertex(p)
	var mesh:=st.commit()
	var m:=Style.material("foliage")
	m.set_shader_parameter("pigment",Color("6e7358"))
	mesh.surface_set_material(0,m)
	return mesh

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var n:=MeshInstance3D.new()
	var b:=BoxMesh.new()
	b.size=size
	b.material=material
	n.mesh=b;n.position=pos
	parent.add_child(n)

func _cart(u: float) -> void:
	var cart:=Node3D.new()
	cart.name="ForegroundCart"
	add_child(cart)
	cart.position=rail.pos(u,4.6)
	cart.position.y=env.height_at(cart.position.x,cart.position.z)
	cart.rotation.y=atan2(rail.tangent(u).x,rail.tangent(u).z)
	var wood:=Style.material("wood")
	wood.set_shader_parameter("pigment",Color("403345"))
	_box(cart,Vector3(0,0.62,0),Vector3(1.25,0.14,1.85),wood)
	for side in [-0.66,0.66]:
		for h in [0.78,0.98]:_box(cart,Vector3(side,h,0),Vector3(0.08,0.15,1.85),wood)
		var w:=MeshInstance3D.new()
		var torus:=TorusMesh.new()
		torus.inner_radius=0.34;torus.outer_radius=0.45
		torus.rings=16;torus.ring_segments=6;torus.material=wood
		w.mesh=torus;w.position=Vector3(side*1.2,0.45,0);w.rotation.z=PI/2
		cart.add_child(w)
		for j in 6:
			var spoke:=Node3D.new();cart.add_child(spoke)
			spoke.position=w.position;spoke.rotation.x=j*PI/3
			_box(spoke,Vector3.ZERO,Vector3(0.06,0.8,0.06),wood)
