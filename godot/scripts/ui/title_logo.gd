class_name TitleLogo
extends TextureRect
## v0.5 bespoke MERCY logotype (AI-generated with ChatGPT image generation, edited; see CREDITS.md):
## gilded Textura/Lombardic letters with an integrated Latin cross, a slow fade-in and a gold shimmer.

const TEX := "res://assets/ui/title_logo.png"

var fade_s := 2.2
var delay_s := 0.25


static func available() -> bool:
	return ResourceLoader.exists(TEX)


func _init() -> void:
	texture = load(TEX)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ui/gilded_shimmer.gdshader")
	m.set_shader_parameter("fade", 0.0)
	material = m


func _ready() -> void:
	var tw := create_tween()
	tw.tween_interval(delay_s)
	tw.tween_method(func(v: float): (material as ShaderMaterial).set_shader_parameter("fade", v), 0.0, 1.0, fade_s) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## height for a given width, keeping the art's aspect
func height_for(w: float) -> float:
	return w * float(texture.get_height()) / float(texture.get_width())
