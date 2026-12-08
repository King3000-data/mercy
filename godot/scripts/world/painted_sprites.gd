## v0.4 painted foliage sprites: hand-painted plant paintings (AI-generated with ChatGPT image
## generation, edited: magenta keyed to alpha, split, trimmed) as camera-facing billboard quads
## (shaders/style/foliage_sprite.gdshader). Species and sizes follow March 1300 Tuscany.
extends RefCounted

const DIR := "res://assets/environment/vegetation/painted/"
const SHADER := preload("res://shaders/style/foliage_sprite.gdshader")
const TREES := ["olive", "holm_oak", "cypress", "almond"]
## dressing mesh key -> sprite name (small plants)
const SMALL := {"shrub": "broom", "flowers": "flowers"}
## sprite -> base height (m) before the instance scale; variants add +-8 %
const HEIGHT := {"olive": 4.4, "holm_oak": 6.6, "cypress": 10.0, "almond": 3.6,
	"broom": 1.25, "flowers": 0.5, "grass_tall": 0.8, "young_oak": 3.2}

static var _mats := {}

## drop static material refs once the dressing holds them (avoids "resources still in use" at exit)
static func clear_cache() -> void:
	_mats.clear()

static func sprite(name: String, variant: int) -> ArrayMesh:
	var path := DIR + name + ".png"
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var h: float = HEIGHT.get(name, 2.0) * (1.0 + 0.08 * float(variant - 1))
	var w := h * float(tex.get_width()) / float(tex.get_height())
	if not _mats.has(name):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.resource_name = "foliage_sprite_" + name
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("sink", 0.04 if h < 1.5 else 0.18)
		m.set_shader_parameter("sway", 0.0 if name == "cypress" else 0.035)
		_mats[name] = m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := [Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0, 0), Vector3(w * 0.5, h, 0), Vector3(-w * 0.5, h, 0)]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.BACK)
		st.set_uv(uv[i])
		st.add_vertex(c[i])
	st.set_material(_mats[name])
	var mesh := st.commit()
	# billboard: vertices turn toward the camera in the shader; cull with a yaw-safe box
	var r := w * 0.5 + 0.5
	mesh.custom_aabb = AABB(Vector3(-r, -0.5, -r), Vector3(r * 2.0, h + 1.0, r * 2.0))
	return mesh
