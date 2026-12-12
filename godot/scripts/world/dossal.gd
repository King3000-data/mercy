class_name Dossal
extends RefCounted
## 13th-c. Sienese gabled altar dossal: Vigoroso da Siena, "Dossale di Santa Giuliana", 1291
## (Perugia, Galleria Nazionale dell'Umbria; photo Sailko, CC BY 3.0 - see CREDITS.md).
## A real 3D poplar panel: the silhouette (five gables: Christ blessing over the centre, four angels)
## is traced from the photo (mercy-workfiles/envassets/dossal_cut.py) and extruded 4.5 cm, with the
## painted face on the front, raw poplar on back and edges, and a projecting base moulding.
##   Dossal.make(parent, Vector3(ALTAR_U-ish, mensa_top, z_back_edge), yaw_deg, width_m)
## Origin = bottom-centre of the panel's FRONT face; the panel extends behind -Z (local), so stand it
## on the mensa's back edge with local +Z facing the nave.

const TEX := "res://assets/env/church/dossal_vigoroso_1291.jpg"
const ASPECT := 1.5341
const DEPTH := 0.045
# normalised top silhouette, 241 samples left -> right, height / panel height
const PROFILE: PackedFloat32Array = [
	0.5776, 0.5776, 0.5780, 0.5780, 0.5780, 0.5776, 0.5771, 0.5767, 0.5767, 0.5767, 0.5804, 0.5804,
	0.5959, 0.6069, 0.6163, 0.6163, 0.6261, 0.6367, 0.6461, 0.6563, 0.6661, 0.6763, 0.6869, 0.6955,
	0.7057, 0.7163, 0.7253, 0.7363, 0.7437, 0.7547, 0.7620, 0.7620, 0.7620, 0.7494, 0.7359, 0.7282,
	0.7135, 0.7024, 0.6902, 0.6812, 0.6682, 0.6592, 0.6473, 0.6355, 0.6245, 0.6143, 0.6106, 0.6008,
	0.5939, 0.5796, 0.5759, 0.5759, 0.5759, 0.5841, 0.5886, 0.6045, 0.6078, 0.6192, 0.6282, 0.6392,
	0.6486, 0.6580, 0.6673, 0.6788, 0.6935, 0.7033, 0.7090, 0.7196, 0.7294, 0.7388, 0.7482, 0.7584,
	0.7584, 0.7584, 0.7478, 0.7371, 0.7257, 0.7143, 0.7037, 0.6931, 0.6816, 0.6722, 0.6612, 0.6502,
	0.6396, 0.6286, 0.6212, 0.6171, 0.5967, 0.5967, 0.5967, 0.6743, 0.7649, 0.7694, 0.7780, 0.7869,
	0.7963, 0.8049, 0.8155, 0.8245, 0.8384, 0.8441, 0.8514, 0.8653, 0.8739, 0.8837, 0.8873, 0.9020,
	0.9057, 0.9200, 0.9290, 0.9376, 0.9457, 0.9551, 0.9649, 0.9739, 0.9824, 0.9922, 1.0000, 1.0000,
	1.0000, 0.9906, 0.9824, 0.9735, 0.9649, 0.9567, 0.9482, 0.9318, 0.9245, 0.9216, 0.9127, 0.9045,
	0.8955, 0.8869, 0.8710, 0.8616, 0.8531, 0.8445, 0.8359, 0.8269, 0.8184, 0.8090, 0.8000, 0.7918,
	0.7829, 0.7747, 0.7649, 0.7555, 0.7241, 0.6204, 0.6122, 0.6122, 0.6122, 0.6241, 0.6359, 0.6465,
	0.6571, 0.6686, 0.6796, 0.6906, 0.7041, 0.7139, 0.7241, 0.7355, 0.7469, 0.7584, 0.7584, 0.7584,
	0.7527, 0.7445, 0.7343, 0.7257, 0.7167, 0.7069, 0.6976, 0.6922, 0.6841, 0.6743, 0.6624, 0.6510,
	0.6457, 0.6363, 0.6273, 0.6171, 0.6069, 0.5976, 0.5878, 0.5792, 0.5788, 0.5788, 0.5792, 0.5833,
	0.5906, 0.6020, 0.6139, 0.6265, 0.6355, 0.6457, 0.6596, 0.6678, 0.6800, 0.6894, 0.6992, 0.7114,
	0.7204, 0.7310, 0.7441, 0.7563, 0.7620, 0.7620, 0.7620, 0.7535, 0.7433, 0.7343, 0.7245, 0.7147,
	0.7045, 0.6947, 0.6857, 0.6755, 0.6665, 0.6563, 0.6469, 0.6376, 0.6278, 0.6180, 0.6180, 0.6086,
	0.5992, 0.5865, 0.5845, 0.5845, 0.5845, 0.5845, 0.5845, 0.5816, 0.5816, 0.5816, 0.5816, 0.5816,
	0.5816,
]


static func make(parent: Node, pos: Vector3, yaw_deg := 0.0, width := 1.8) -> Node3D:
	var root := Node3D.new()
	root.name = "Dossal"
	parent.add_child(root)
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	var h := width / ASPECT
	var face := _face(width, h)
	var body := _body(width, h)
	var mi := MeshInstance3D.new()
	mi.name = "Panel"
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, face)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, body)
	var paint := StandardMaterial3D.new()
	var tex: Texture2D = load(TEX)
	paint.albedo_texture = tex
	paint.roughness = 0.62
	paint.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	paint.metallic_specular = 0.6
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	am.surface_set_material(0, paint)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.30, 0.20, 0.12)
	wood.roughness = 0.85
	am.surface_set_material(1, wood)
	mi.mesh = am
	root.add_child(mi)
	# projecting base moulding (predella ledge) the panel stands in, painted red like the frame
	var ledge := MeshInstance3D.new()
	ledge.name = "Moulding"
	var bm := BoxMesh.new()
	bm.size = Vector3(width + 0.04, 0.05, DEPTH + 0.04)
	ledge.mesh = bm
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.42, 0.10, 0.07)
	red.roughness = 0.7
	ledge.material_override = red
	ledge.position = Vector3(0, 0.025, -DEPTH * 0.5 + 0.005)
	root.add_child(ledge)
	return root


static func _top(i: int, h: float) -> float:
	return PROFILE[i] * h


static func _face(w: float, h: float) -> Array:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var count := PROFILE.size()
	for i in count - 1:
		var u0 := float(i) / (count - 1)
		var u1 := float(i + 1) / (count - 1)
		var x0 := (u0 - 0.5) * w
		var x1 := (u1 - 0.5) * w
		var t0 := _top(i, h)
		var t1 := _top(i + 1, h)
		# quad (x0,0)-(x1,0)-(x1,t1)-(x0,t0), front faces +Z (clockwise seen from +Z in Godot = front)
		var a := [Vector3(x0, 0, 0), Vector3(x1, t1, 0), Vector3(x1, 0, 0), Vector3(x0, 0, 0), Vector3(x0, t0, 0), Vector3(x1, t1, 0)]
		for p in a:
			v.append(p)
			uv.append(Vector2(p.x / w + 0.5, 1.0 - p.y / h))
			n.append(Vector3(0, 0, 1))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_NORMAL] = n
	return arr


static func _body(w: float, h: float) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := PROFILE.size()
	var d := -DEPTH
	for i in count - 1:
		var x0 := (float(i) / (count - 1) - 0.5) * w
		var x1 := (float(i + 1) / (count - 1) - 0.5) * w
		var t0 := _top(i, h)
		var t1 := _top(i + 1, h)
		# back face (faces -Z)
		_tri(st, Vector3(x0, 0, d), Vector3(x1, 0, d), Vector3(x1, t1, d))
		_tri(st, Vector3(x0, 0, d), Vector3(x1, t1, d), Vector3(x0, t0, d))
		# top edge strip along the silhouette
		_tri(st, Vector3(x0, t0, 0), Vector3(x0, t0, d), Vector3(x1, t1, d))
		_tri(st, Vector3(x0, t0, 0), Vector3(x1, t1, d), Vector3(x1, t1, 0))
	# left and right edges
	var tl := _top(0, h)
	var tr := _top(count - 1, h)
	var xl := -w * 0.5
	var xr := w * 0.5
	_tri(st, Vector3(xl, 0, 0), Vector3(xl, 0, d), Vector3(xl, tl, d))
	_tri(st, Vector3(xl, 0, 0), Vector3(xl, tl, d), Vector3(xl, tl, 0))
	_tri(st, Vector3(xr, 0, 0), Vector3(xr, tr, d), Vector3(xr, 0, d))
	_tri(st, Vector3(xr, 0, 0), Vector3(xr, tr, 0), Vector3(xr, tr, d))
	st.generate_normals()
	return st.commit_to_arrays()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
