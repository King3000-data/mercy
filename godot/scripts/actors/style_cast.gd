extends RefCounted
## Period kit on the existing CC0 human base; no UAL mannequin geometry.
static func dress(visual: CharacterModel, kind: String) -> void:
	var look := EliasLook.new()
	look.character = visual.model
	look.armour = EliasLook.Armour.MAIL if kind == "corrado" else EliasLook.Armour.GAMBESON
	look.over = EliasLook.Over.CLOAK if kind == "larva" else EliasLook.Over.NONE
	look.coif = kind != "larva"
	look.hood = false
	look.boots = true
	look.morality = -0.25
	look.blood_override = 0.0
	look.sword_belt = kind == "corrado"
	visual.add_child(look)
	look._show(["paternoster", "badge", "cross", "satchel", "satchel_strap"], false)
	var head := visual._socket("head", "Head")
	if head == null:return
	var rest := Node3D.new()
	head.add_child(rest)
	# Imported humanoid rest bases can carry scale: never invert that scale onto a prop.
	rest.basis = visual.skel.get_bone_global_rest(head.bone_idx).basis.orthonormalized().inverse()
	rest.position = Vector3(0,0.16,0)
	rest.scale = Vector3.ONE*0.78
	var mat := preload("res://scripts/world/style_world.gd").material("iron")
	mat.set_shader_parameter("pigment",Color("454957"))
	if kind == "larva":
		for side in [-1.0,1.0]:
			var horn := MeshInstance3D.new()
			horn.name = "ManifestationHorn"
			horn.mesh = _horn(side)
			horn.material_override = mat
			rest.add_child(horn)
	else:
		var cap := SphereMesh.new()
		cap.radius = 0.15;cap.height = 0.15;cap.is_hemisphere = true
		cap.radial_segments = 20;cap.rings = 8;cap.material = mat
		var n := MeshInstance3D.new();n.mesh=cap;n.position.y=0.015;rest.add_child(n)
		var brim := CylinderMesh.new()
		brim.top_radius=0.24;brim.bottom_radius=0.255;brim.height=0.025
		brim.radial_segments=24;brim.material=mat
		var b:=MeshInstance3D.new();b.mesh=brim;b.position.y=0.01;rest.add_child(b)
		for m in look._cloth_mats:
			if "gambeson" in m.resource_name:
				m.set_shader_parameter("dye",Color("843b38") if kind != "crossbow" else Color("646c66"))

static func _horn(side: float) -> ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 8:
		var t0:=float(j)/8.0;var t1:=float(j+1)/8.0
		var centers: Array[Vector3]=[]
		for t in [t0,t1]:centers.append(Vector3(side*(0.1+sin(t*2.1)*0.23),0.1+t*0.43,-0.05-t*t*0.15))
		for k in 8:
			var vs: Array[Vector3]=[]
			for q in [[0,k],[0,k+1],[1,k+1],[1,k]]:
				var t:=t0 if q[0]==0 else t1
				var angle:=float(q[1])*TAU/8.0
				vs.append(centers[q[0]]+Vector3(cos(angle),0,sin(angle))*0.07*(1.0-t))
			for idx in [0,1,2,0,2,3]:st.add_vertex(vs[idx])
	st.generate_normals();return st.commit()
