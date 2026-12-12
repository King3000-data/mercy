shader_type spatial;
// Cheap heat shimmer above braziers / burning houses: a Y-billboard quad that offsets the screen
// texture with scrolling noise, strongest just above the flames, zero at the quad edges.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float strength = 0.006;

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sc.x, 0.0), vec4(0.0, sc.y, 0.0, 0.0), vec4(fwd * sc.z, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float h = 1.0 - UV.y;
	float m = sin(UV.x * 3.14159) * smoothstep(0.0, 0.25, h) * (1.0 - smoothstep(0.55, 1.0, h));
	vec2 n = vec2(texture(noise_tex, UV * vec2(1.5, 1.0) + vec2(0.0, TIME * 0.6)).r,
				  texture(noise_tex, UV * vec2(1.1, 0.8) + vec2(0.37, TIME * 0.45)).r) - 0.5;
	ALBEDO = textureLod(screen_tex, SCREEN_UV + n * strength * m, 0.0).rgb;
	ALPHA = clamp(m * 1.5, 0.0, 1.0);   // transparent pass: screen copy exists, edges blend away
}
