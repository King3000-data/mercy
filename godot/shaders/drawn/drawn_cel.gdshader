shader_type spatial;
// Drawn-cel surface (opaque). Characters, buildings, ground, props. Outline = drawn_outline.gdshader next pass.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;
#include "res://shaders/drawn/drawn_cel.gdshaderinc"

uniform bool cutout = false;
uniform float cutout_threshold = 0.5;
/// optional separate alpha (e.g. hair cards keep their strand alpha, colour comes from the painted swatch)
uniform bool use_alpha_tex = false;
uniform sampler2D alpha_tex : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	float a;
	ALBEDO = drawn_albedo(UV, a);
	if (use_alpha_tex) {
		a = texture(alpha_tex, UV).a;
	}
	if (cutout && a < cutout_threshold) {
		discard;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = drawn_rim(NORMAL, VIEW) * ALBEDO * 0.6 + drawn_rim(NORMAL, VIEW) * 0.4;
}

void light() {
	// TOWN-V06: positional lights also run outside their range (cluster tiles); fade the shadow-band
	// floor with falloff or every omni paints square tiles on the character
	DIFFUSE_LIGHT += drawn_band(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR) * (LIGHT_IS_DIRECTIONAL ? 1.0 : clamp(ATTENUATION * 2.0, 0.0, 1.0));
}
