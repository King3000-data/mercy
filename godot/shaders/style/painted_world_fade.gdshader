shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_prepass_alpha;
#define PAINTED_FADE
#include "res://shaders/style/painted_core.gdshaderinc"
