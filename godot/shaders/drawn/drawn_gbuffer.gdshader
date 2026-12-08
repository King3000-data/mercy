shader_type spatial;
// DRAW portrait studio: auxiliary passes for the finishing pass's line extraction (lines come from the render's
// own normals / depth / part ids, not from hand-drawn shapes). Unshaded; values are written so the saved PNG holds
// them exactly (the inverse sRGB curve cancels the output transfer).
//   mode 0: rgb = view-space normal * 0.5 + 0.5
//   mode 1: r = linear depth mapped to [near, far], g = part id (0..1), b = 1 (coverage)
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
#include "res://shaders/drawn/drawn_drape.gdshaderinc"

uniform int mode = 0;
uniform float near_d = 1.0;
uniform float far_d = 4.0;
uniform float part_id = 0.0;
uniform bool cutout = false;
uniform float cutout_threshold = 0.45;
uniform sampler2D alpha_tex : source_color, filter_linear_mipmap, repeat_enable;

varying float v_depth;

vec3 lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	drawn_drape(VERTEX, NORMAL, TIME);
	v_depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	if (cutout && texture(alpha_tex, UV).a < cutout_threshold) {
		discard;
	}
	vec3 c;
	if (mode == 0) {
		vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
		c = n * 0.5 + 0.5;
	} else {
		c = vec3(clamp((v_depth - near_d) / (far_d - near_d), 0.0, 1.0), part_id, 1.0);
	}
	ALBEDO = lin(c);
}
