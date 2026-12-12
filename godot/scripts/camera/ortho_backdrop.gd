class_name OrthoBackdrop
extends Node
## v0.5 BC-style hybrid projection (docs/bc-style-research.md 3.5 / 4.1).
## The action band (the lane, characters, foreground) renders through the ORTHOGRAPHIC gameplay
## camera, so figures read flat and 2-D like BC. Everything well behind the lane (the town sky
## Jared loves, painted curtains, vista, far trees and walls) renders through a second PERSPECTIVE
## camera into a SubViewport that becomes the main camera's background canvas: the painted depth
## layers keep their natural parallax and scale instead of being flattened into giant blurs.
## The two cameras share the focus plane, so the lane lines up exactly.

const BG_BIT := 1 << 19          # render layer 20 = background (perspective)
const MAIN_BITS := 0xFFFFF & ~BG_BIT
const NEAR_BEHIND := 6.0         # metres behind the lane still drawn in ortho
const BIG := 60.0
const FRONT_KEEP := 3.5          # dressing nearer the camera than this is dropped in ortho (the
                                 # perspective framing props would wall off the parallel view)
const HIDDEN_BIT := 1 << 18                # horizontal extent above which a mesh (terrain) renders in both

var level
var main_cam: Camera3D
var bg_cam: Camera3D
var vp: SubViewport
var rect: TextureRect
var bg_env: Environment
var live_env: Environment
var stats := {"ortho": 0, "bg": 0, "both": 0, "front_cut": 0}
var scale := 0.75


func setup(p_level, cam: Camera3D, env: Environment) -> void:
	if env == null:
		push_warning("OrthoBackdrop: no environment")
		return
	level = p_level
	main_cam = cam
	name = "OrthoBackdrop"
	var q := 2
	if level.get_node_or_null("/root/Settings"):
		q = int(Settings.quality)
	# TOWN-V06 perf: the plate is a second full 3D render (not in the main viewport's GPU time); it
	# holds the soft painted sky, curtains and far town, so it runs below the main render scale
	scale = [0.42, 0.5, 0.6, 0.8][clampi(q, 0, 3)]
	vp = SubViewport.new()
	vp.world_3d = level.get_viewport().world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.positional_shadow_atlas_size = 0
	add_child(vp)
	bg_cam = Camera3D.new()
	bg_cam.cull_mask = BG_BIT
	bg_cam.current = true
	vp.add_child(bg_cam)
	var cl := CanvasLayer.new()
	cl.layer = -100
	add_child(cl)
	rect = TextureRect.new()
	rect.texture = vp.get_texture()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(rect)
	# The plate is HDR and left untonemapped; the main (live, mood-driven) environment shows it as
	# its canvas background and grades everything once. Fog/ambient are synced every frame.
	bg_env = env.duplicate() as Environment
	if OS.get_cmdline_user_args().has("bg_linear"):
		vp.use_hdr_2d = true
		bg_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		bg_env.adjustment_enabled = false
		bg_env.glow_enabled = false
	bg_env.ssao_enabled = false
	bg_env.ssr_enabled = false
	bg_cam.environment = bg_env
	live_env = env
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -100
	main_cam.cull_mask = MAIN_BITS
	_resize()
	level.get_viewport().size_changed.connect(_resize)
	classify(level)


func _resize() -> void:
	var s: Vector2 = level.get_viewport().get_visible_rect().size
	vp.size = Vector2i(maxi(64, int(s.x * scale)), maxi(36, int(s.y * scale)))


## Re-run after more static dressing is built. Characters (default layer 1) stay ortho.
func classify(root: Node) -> void:
	var rail: Rail = level.rail
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g == null or g.has_meta("ortho_cls") or g is GPUParticles3D or g is Label3D:
			continue
		if g.get_parent() == main_cam or g.is_in_group("enemy") or _under_actor(g):
			continue
		g.set_meta("ortho_cls", true)
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			_cut_front_instances(rail, g as MultiMeshInstance3D)
		var ab := g.get_aabb()
		if ab.size == Vector3.ZERO:
			continue
		var gab: AABB = g.global_transform * ab
		var c := gab.get_center()
		var ext := maxf(gab.size.x, gab.size.z)
		var behind := _behind(rail, c)
		var reach := ext * 0.5
		if ext > BIG or g.extra_cull_margin > 500.0:
			if g.extra_cull_margin > 500.0:   # sky / curtains / vista: background only
				g.layers = BG_BIT
				stats.bg += 1
			else:
				g.layers = g.layers | BG_BIT
				stats.both += 1
		elif behind + reach < -FRONT_KEEP:
			g.layers = HIDDEN_BIT
			stats.front_cut += 1
		elif behind - reach > NEAR_BEHIND:
			g.layers = BG_BIT
			stats.bg += 1
		elif behind + reach > NEAR_BEHIND:
			g.layers = g.layers | BG_BIT
			stats.both += 1
		else:
			stats.ortho += 1


## Scattered groves/grass are single MultiMeshes spanning both sides of the lane: hide the
## instances standing between the lane and the camera (zero scale), keep the rest.
func _cut_front_instances(rail: Rail, mmi: MultiMeshInstance3D) -> void:
	var mm := mmi.multimesh
	if mm.transform_format != MultiMesh.TRANSFORM_3D:
		return
	var n := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	var cut := 0
	for i in n:
		var t := mm.get_instance_transform(i)
		var w := mmi.global_transform * t.origin
		if _behind(rail, w) < -FRONT_KEEP:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))
			cut += 1
	stats.front_cut += cut


func _under_actor(n: Node) -> bool:
	var p := n.get_parent()
	while p and p != level:
		if p is CharacterBody3D or p is CharacterModel:
			return true
		p = p.get_parent()
	return false


## Signed metres behind the lane (away from the camera side).
func _behind(rail: Rail, p: Vector3) -> float:
	var best := INF
	var bu := 0.0
	var flat := Vector3(p.x, 0, p.z)
	for i in rail.pts.size() - 1:
		var a := rail.pts[i]
		var b := rail.pts[i + 1]
		a.y = 0.0
		b.y = 0.0
		var t := clampf((flat - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0, 1)
		var d := flat.distance_squared_to(a.lerp(b, t))
		if d < best:
			best = d
			bu = lerpf(rail.cum[i], rail.cum[i + 1], t)
	var o := rail.pos(bu, 0.0)
	return -(Vector3(p.x - o.x, 0, p.z - o.z)).dot(rail.side(bu))


## Called by side_on_frame.apply every frame with the solved frame.
func follow(frame: Dictionary, ortho_size: float, shake: Vector2) -> void:
	var d: float = (frame.eye - frame.focus).length()
	bg_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	bg_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	# same visible height at the focus plane as the ortho camera, so the lane lines up
	bg_cam.fov = rad_to_deg(2.0 * atan(ortho_size * 0.5 / d))
	bg_cam.near = 0.1
	bg_cam.far = 20000.0
	bg_cam.global_position = frame.eye
	bg_cam.look_at(frame.focus, Vector3.UP)
	bg_cam.h_offset = main_cam.h_offset
	bg_cam.v_offset = main_cam.v_offset
	bg_cam.attributes = main_cam.attributes


func _process(_d: float) -> void:
	if live_env == null:
		return
	bg_env.fog_enabled = live_env.fog_enabled
	bg_env.fog_light_color = live_env.fog_light_color
	bg_env.fog_density = live_env.fog_density
	bg_env.fog_sky_affect = live_env.fog_sky_affect
	bg_env.ambient_light_color = live_env.ambient_light_color
	bg_env.ambient_light_energy = live_env.ambient_light_energy
	bg_env.ambient_light_sky_contribution = live_env.ambient_light_sky_contribution
	if bg_env.tonemap_mode != Environment.TONE_MAPPER_LINEAR:
		bg_env.tonemap_exposure = live_env.tonemap_exposure
		bg_env.adjustment_contrast = live_env.adjustment_contrast
		bg_env.adjustment_saturation = live_env.adjustment_saturation
		bg_env.adjustment_brightness = live_env.adjustment_brightness
		bg_env.glow_intensity = live_env.glow_intensity
	bg_cam.attributes = main_cam.attributes
