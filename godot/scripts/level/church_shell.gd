extends RefCounted
## Real end closures, camera-facing half cut away. Coordinates in the church rail's world space.
## West portal faces +X; east apse is a semicylinder and a quarter sphere, not a framed backdrop.
static func mesh(parent: Node, title: String, verts: Array, uv: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in verts.size():
		st.set_uv(uv[i])
		st.add_vertex(verts[i])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = title
	m.mesh = st.commit()
	m.material_override = mat
	parent.add_child(m)
	return m

static func quad(v: Array, uv: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ta := Vector2.ZERO, tb := Vector2.RIGHT, tc := Vector2.ONE, td := Vector2.DOWN) -> void:
	v.append_array([a,b,c,a,c,d,d,c,b,d,b,a]) # inner and outer faces of cutaway masonry
	uv.append_array([ta,tb,tc,ta,tc,td,td,tc,tb,td,tb,ta])

static func build(L: Node, root: Node, stone: Material, plaster: Material, wood: Material, iron: Material) -> void:
	var shell := Node3D.new()
	shell.name = "ChurchEndArchitecture"
	root.add_child(shell)
	# West front: stone piers, thick reveal, round-headed portal. No camera-side opaque wall.
	L._box(shell, Vector3(0.7, 8.0, 1.2), Vector3(-0.1, 4.0, -3.4), stone)
	L._box(shell, Vector3(0.7, 8.0, 0.8), Vector3(-0.1, 4.0, -0.4), stone)
	L._box(shell, Vector3(0.7, 4.4, 2.0), Vector3(-0.1, 5.8, -1.8), plaster)
	arch(L, shell, Vector3(0.3, 2.6, -1.8), 1.0, 0.3, 0.65, stone, "WestPortalArch")
	for z in [-2.95, -0.65]:
		L._box(shell, Vector3(0.85, 2.6, 0.3), Vector3(0.22, 1.3, z), stone)
		L._box(shell, Vector3(0.95, 0.16, 0.42), Vector3(0.22, 2.58, z), stone)
	L._box(shell, Vector3(1.0, 0.08, 2.6), Vector3(0.35, 0.04, -1.8), stone)
	# Door hierarchy preserves the drama's WestDoor/Leaf contract; frame is NOT animated.
	var door := Node3D.new()
	door.name = "WestDoor"
	door.position = Vector3(0.1, 0, -1.8)
	door.rotation.y = PI * 0.5
	root.add_child(door)
	L._box(door, Vector3(2.02, 2.65, 0.15), Vector3(0, 1.325, -0.18), wood)
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	door.add_child(leaf)
	for j in 8:
		L._box(leaf, Vector3(0.238, 2.56, 0.14), Vector3(-0.875 + j * 0.25, 1.3, 0), wood)
	for y in [0.6, 1.8, 2.4]:
		for sign_ in [-1.0, 1.0]:
			L._box(leaf, Vector3(0.85, 0.065, 0.035), Vector3(sign_ * 0.5, y, 0.09), iron)
	for sign_ in [-1.0, 1.0]:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.05
		tor.outer_radius = 0.075
		ring.mesh = tor
		ring.material_override = iron
		ring.position = Vector3(sign_ * 0.16, 1.25, 0.12)
		ring.rotation.x = PI * 0.5
		leaf.add_child(ring)
	# Curved apse axis runs east (+X). Retain northern/back half only, so +Z camera sees inside.
	var cx := 33.0
	var cz := -0.5
	var radius := 3.5
	var spring := 3.15
	var v: Array = []
	var uv: Array = []
	for j in 32:
		var a := -PI * 0.5 + PI * 0.5 * j / 32.0
		var b := -PI * 0.5 + PI * 0.5 * (j + 1) / 32.0
		var p := Vector3(cx + radius * cos(a), 0.18, cz + radius * sin(a))
		var q := Vector3(cx + radius * cos(b), 0.18, cz + radius * sin(b))
		quad(v, uv, p, q, Vector3(q.x, spring, q.z), Vector3(p.x, spring, p.z))
	mesh(shell, "ApseCurvedWall", v, uv, plaster)
	v = []; uv = []
	for j in 32:
		for k in 16:
			var points: Array = []
			var tex: Array = []
			for ij in [Vector2(j,k),Vector2(j+1,k),Vector2(j+1,k+1),Vector2(j,k+1)]:
				var az: float = -PI * 0.5 + PI * 0.5 * ij.x / 32.0
				var el: float = PI * 0.5 * ij.y / 16.0
				points.append(Vector3(cx + radius * cos(az) * cos(el), spring + radius * sin(el), cz + radius * sin(az) * cos(el)))
				tex.append(Vector2(ij.x / 32.0, 1.0 - ij.y / 16.0))
			quad(v, uv, points[0],points[1],points[2],points[3],tex[0],tex[1],tex[2],tex[3])
	var fresco := StandardMaterial3D.new()
	fresco.albedo_texture = L._tex("apse_fresco.png")
	fresco.roughness = 1.0
	fresco.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh(shell, "ApseFrescoConch", v, uv, fresco)
	arch(L, shell, Vector3(cx, spring, cz), radius, 0.28, 0.4, stone, "ApseArch", true)
	L._box(shell, Vector3(0.5, spring, 0.42), Vector3(cx, spring * 0.5, cz-radius-0.1), stone)
	# Low camera-side cut edge: floor continues to the enclosing wall rather than a floating slab.
	L._box(shell, Vector3(4.2, 0.18, 4.2), Vector3(34.9, 0.09, -1.8), stone)

static func arch(_L: Node, root: Node, at: Vector3, radius: float, width: float, depth: float, stone: Material, title: String, half := false) -> void:
	var v: Array = []
	var uv: Array = []
	var steps := 24
	for j in steps:
		var a := PI * j / steps
		var b := PI * (j + 1) / steps
		if half and a < PI * 0.5:
			continue
		var points: Array = []
		for x in [-depth * 0.5, depth * 0.5]:
			for ar in [Vector2(a,radius),Vector2(b,radius),Vector2(b,radius+width),Vector2(a,radius+width)]:
				points.append(at + Vector3(x, sin(ar.x)*ar.y, cos(ar.x)*ar.y))
		for f in [[0,1,2,3],[7,6,5,4],[0,4,5,1],[3,2,6,7],[0,3,7,4],[1,5,6,2]]:
			quad(v,uv,points[f[0]],points[f[1]],points[f[2]],points[f[3]])
	mesh(root,title,v,uv,stone)
