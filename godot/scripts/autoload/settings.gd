extends Node
## Settings (autoload): scalable quality presets with auto-detect.
## Every preset keeps 60 fps as the target; there is no 30 fps mode. Presets trade resolution
## (Scaling 3D / FSR), shadows, SSAO/SSIL, volumetric fog, glow, LOD bias and shader tier.
## Levels call `apply_environment(env)` on their WorldEnvironment and `apply_light(light)` on
## shadow-casting lights; the viewport settings are applied here.

signal changed

enum Quality { LOW, MEDIUM, HIGH, ULTRA }

const PRESETS := {
	# v0.5 perf (Iris Xe, 1080p fullscreen, scale 0.77; FIX-V05-STATUS): Medium drops volumetric fog
	# (depth fog stays) and omni-light shadows; Low also drops sun shadows and glow.
	# TOWN-V06 perf (Jared: 60 fps on every platform, no 30 fps mode): the town is GPU-bound and the
	# perf breakdown showed pixel count is the lever (scale 0.5 saved 7-13 ms; lights/particles/fog
	# 1-3 ms each). Every preset renders below native with FSR 1 upscaling + sharpening; numbers per
	# preset in docs/TOWN-V06-STATUS.md. Ultra is for stronger GPUs than an Iris Xe.
	Quality.LOW: {
		"name": "Low", "grass": 0.45, "scale": 0.62, "fsr": true, "shadows": false, "omni_shadows": false, "shadow_size": 1024,
		"ssao": false, "ssil": false, "fog": false, "glow": false, "lod_bias": 0.5, "shader_tier": 0, "msaa": 0,
	},
	Quality.MEDIUM: {
		"name": "Medium", "grass": 0.6, "scale": 0.62, "fsr": true, "shadows": true, "omni_shadows": false, "shadow_size": 2048,
		"ssao": false, "ssil": false, "fog": false, "glow": true, "lod_bias": 0.75, "shader_tier": 1, "msaa": 0,
	},
	Quality.HIGH: {
		"name": "High", "grass": 0.8, "scale": 0.67, "fsr": true, "omni_shadows": false, "shadows": true, "shadow_size": 2048,
		"ssao": true, "ssil": false, "fog": true, "glow": true, "lod_bias": 1.0, "shader_tier": 2, "msaa": 0,
	},
	Quality.ULTRA: {
		"name": "Ultra", "label": "Ultra (stronger GPUs)", "grass": 1.0, "scale": 0.85, "fsr": true, "shadows": true, "shadow_size": 4096,
		"ssao": true, "ssil": true, "fog": true, "glow": true, "lod_bias": 1.5, "shader_tier": 2, "msaa": 2,
	},
}

var quality: int = Quality.HIGH
var renderer: String = "forward_plus"
var is_mobile_renderer := false
var is_compat_renderer := false
## 0 = cheapest painted shading (rim + grade only), 1 = + wrap/sheen, 2 = full (aniso hair, banding, edge darkening)
var shader_tier := 2


func _ready() -> void:
	renderer = str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))
	is_mobile_renderer = renderer == "mobile"
	is_compat_renderer = renderer == "gl_compatibility"
	Engine.max_fps = 0
	Engine.physics_ticks_per_second = 60
	var saved = SaveSystem.get_value("settings.quality", -1)
	set_quality(int(saved) if int(saved) >= 0 else auto_detect(), false)


## Picks a preset from the platform and renderer. Conservative on phones/web; desktop GPUs
## start at High. Players can override in the pause menu (saved).
func auto_detect() -> int:
	if OS.has_feature("web") or is_compat_renderer:
		return Quality.LOW
	if OS.has_feature("mobile") or is_mobile_renderer:
		var cores := OS.get_processor_count()
		return Quality.MEDIUM if cores >= 8 else Quality.LOW
	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	if adapter.contains("intel") and not adapter.contains("arc"):
		return Quality.MEDIUM
	return Quality.HIGH


## TOWN-V06 perf: grass/foreground-grass instances drawn on this preset (batches are pre-shuffled).
## TOWN-V06 perf: particle density for smoke columns (fire_fx).
func fx_density() -> float:
	return [0.5, 0.6, 0.8, 1.0][clampi(quality, 0, 3)]


func thin_count(full: int) -> int:
	return clampi(int(round(full * float(preset().get("grass", 1.0)))), 0, full)


func preset() -> Dictionary:
	return PRESETS[quality]


func set_quality(q: int, save := true) -> void:
	quality = clampi(q, Quality.LOW, Quality.ULTRA)
	var p := preset()
	shader_tier = p.shader_tier
	if is_compat_renderer:
		shader_tier = 0
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if p.fsr and not is_compat_renderer else Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = p.scale
		# FSR 1 sharpening (0 = sharpest, Godot default 0.2): offsets the softer sub-native render
		vp.fsr_sharpness = 0.1
		vp.mesh_lod_threshold = 1.0 / maxf(p.lod_bias, 0.1)
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(p.msaa / 2, 0, 2)]
		vp.positional_shadow_atlas_size = p.shadow_size
		# demo-gaps 2026-12-11 (Jared: "stair-stepped square blocks of light"): the default quadrant
		# subdivisions (2/4/16/64) put most shadowed omnis/spots into 64-slot cells (~256 px cubes at
		# 4096), so their shadows render with huge texels. Use 1/1/4/16 instead: fewer, larger slots.
		# Only 1-2 key lights per scene may cast positional shadows (candles and small lamps never do).
		vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
		vp.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
		vp.positional_shadow_atlas_quad_2 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
		vp.positional_shadow_atlas_quad_3 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
		vp.positional_shadow_atlas_16_bits = true
		# v0.5: SMAA on High/Ultra; FXAA on Medium/Low (SMAA measured 2.2-2.5 ms GPU on Iris Xe at 1080p
		# vs ~0.4 ms FXAA, --gpu-profile, FIX-V05-STATUS perf)
		# TOWN-V06: SMAA measured 2.8 ms at High/u66 (scale 0.77): Ultra only now
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if quality >= Quality.ULTRA else Viewport.SCREEN_SPACE_AA_FXAA
	RenderingServer.directional_shadow_atlas_set_size(p.shadow_size, true)
	# demo-gaps 2026-12-11 (Jared: "lighting looks way off and blocky"): filtered PCF soft shadows on
	# every preset (stair-stepped edges came from hard / very-low filtering at 2048 texels), and a finer
	# volumetric-fog froxel grid with the 3D blur filter so light shafts don't step in blocks.
	# TOWN-V06: High 3 -> 2 (perf: sun light incl. shadows 7.4 ms at High/u66; 2 = SOFT_LOW still filters)
	var sf: int = [1, 2, 2, 4][quality]
	RenderingServer.directional_soft_shadow_filter_set_quality(sf)
	RenderingServer.positional_soft_shadow_filter_set_quality(sf)
	var fs: Array = [[64, 32], [96, 64], [128, 96], [160, 128]][quality]
	RenderingServer.environment_set_volumetric_fog_volume_size(fs[0], fs[1])
	RenderingServer.environment_set_volumetric_fog_filter_active(true)
	RenderingServer.global_shader_parameter_set("mercy_shader_tier", shader_tier)
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("density_grass"):
			if n is MultiMeshInstance3D and n.multimesh:
				n.multimesh.visible_instance_count = thin_count(int(n.get_meta("full_count", n.multimesh.instance_count)))
	if save:
		SaveSystem.set_value("settings.quality", quality)
	changed.emit()


## Applies the preset to a level's Environment (call again on `changed`).
func apply_environment(env: Environment) -> void:
	var p := preset()
	env.ssao_enabled = p.ssao and not is_mobile_renderer and not is_compat_renderer
	env.ssil_enabled = p.ssil and not is_mobile_renderer and not is_compat_renderer
	env.volumetric_fog_enabled = p.fog and not is_compat_renderer and not is_mobile_renderer
	if env.get_meta("painted_style", false):
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.volumetric_fog_enabled = false
	if env.volumetric_fog_enabled:
		env.volumetric_fog_temporal_reprojection_enabled = true   # smooths froxel stepping in shafts
		env.volumetric_fog_temporal_reprojection_amount = 0.9
	env.glow_enabled = p.glow
	# Mobile renderer has no volumetric fog: fall back to depth+height fog so the layers stay readable.
	env.fog_enabled = true


func apply_light(light: Light3D) -> void:
	var p := preset()
	light.shadow_enabled = p.shadows or light.is_in_group("always_shadow")
	# soft, slightly blurred penumbra (painted look; also hides atlas texel stepping on Medium)
	light.shadow_blur = maxf(light.shadow_blur, 1.5 if quality <= Quality.MEDIUM else 1.2)
	light.shadow_normal_bias = maxf(light.shadow_normal_bias, 1.2)
	if not (light is DirectionalLight3D) and not p.get("omni_shadows", true):
		light.shadow_enabled = false
