extends SceneTree
## Dev-only foot close-ups (before = FootIK measuring only / after = FootIK solving).
## Run windowed off-screen:
##   godot --path . --position 10000,10000 --resolution 1280x720 -s res://scripts/debug/foot_shots.gd -- --out=<dir>
## Reuses the foot-contact test's terrains and character builders so the shots show the tested cases.

var out_dir := "user://foot_shots"
const CASES := [
	["elias", "stairs", "Idle", 0.0],
	["elias", "slope25", "Idle", 0.0],
	["spearman", "cross_slope", "Idle", 0.0],
	["tomas", "slope15", "Walk", 0.35],
	["corrado", "stairs", "Idle", 0.0],
	["demon", "flat", "Idle", 0.0],
]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _visualise(n: Node) -> void:
	for c in n.get_children():
		_visualise(c)
	if n is CollisionShape3D and n.get_parent() is StaticBody3D:
		var sb: StaticBody3D = n.get_parent()
		if sb.collision_layer == 64:
			return  # capsule-only ramp: invisible in game too
		var mi := MeshInstance3D.new()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.5, 0.44)
		if n.shape is BoxShape3D:
			var bm := BoxMesh.new()
			bm.size = n.shape.size
			mi.mesh = bm
		elif n.shape is ConcavePolygonShape3D:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v in n.shape.get_faces():
				st.add_vertex(v)
			st.generate_normals()
			mi.mesh = st.commit()
		else:
			return
		mi.material_override = m
		n.add_child(mi)


func _run() -> void:
	FootIK.cull_enabled = false
	var T = load("res://tests/test_foot_contact.gd")
	var rig := Node3D.new()
	root.add_child(rig)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.74, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	rig.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	rig.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	rig.add_child(cam)
	cam.make_current()
	for c in CASES:
		for ik in [false, true]:
			# before = the shipped v0.2c-native path (old bake, no IK); after = this fix
			Retarget.contact_fix = ik
			Retarget._cache.clear()
			var t: Node = T.new()
			rig.add_child(t)
			var world = T.FootWorld.new()
			t.add_child(world)
			t._terrain(world, c[1])
			_visualise(world)
			var actor := Actor.new()
			actor.level = world
			world.add_child(actor)
			var cm: CharacterModel = t._make(c[0], actor)
			cm.foot.enabled_ik = ik
			var u0: float = 2.0 if c[1] in ["slope15", "slope25", "stairs"] else 1.0
			if c[1] == "stairs":
				u0 = 5.1
			actor.u = u0
			actor.y = world.rail.pos(u0).y + 0.3
			cm.play(c[2], 0.0)
			for f in 50:
				actor.physics_step(1.0 / 60.0)
				await physics_frame
			if c[3] > 0.0:
				cm.anim.seek(c[3], true)
				await process_frame
			var feet := actor.global_position
			var side: Vector3 = world.rail.side(actor.u)
			cam.global_position = feet + side * 2.4 + Vector3.UP * 0.35
			cam.look_at(feet + Vector3.UP * 0.25, Vector3.UP)
			for f in 4:
				await process_frame
			var img := root.get_viewport().get_texture().get_image()
			var p := "%s/feet_%s_%s_%s.png" % [out_dir, c[0], c[1], "after" if ik else "before"]
			img.save_png(p)
			print("SHOT ", p)
			t.queue_free()
			await process_frame
	Retarget._cache.clear()
	quit(0)
