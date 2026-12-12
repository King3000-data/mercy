shader_type spatial;
// Smooth moonlight shaft card (no froxels, no stepped shadow): soft edges across, long falloff
// along, faint drifting density. Additive, never above `strength`.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 col : source_color = vec3(0.55, 0.65, 0.95);
uniform float strength = 0.08;
uniform float soft_depth = 0.6;     // v0.5b: metres of fade where the card meets walls/floor
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;

float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = fract(sin(dot(i, vec2(12.9, 78.2))) * 43758.5);
	float b = fract(sin(dot(i + vec2(1, 0), vec2(12.9, 78.2))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(12.9, 78.2))) * 43758.5);
	float d = fract(sin(dot(i + vec2(1, 1), vec2(12.9, 78.2))) * 43758.5);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	// v0.5b (Jared: "ghostly vertical strips"): gaussian across with all four edges feathered,
	// soft depth fade into geometry, and fade out as the card turns edge-on to the camera
	float x = (UV.x - 0.5) * 2.0;
	float across = exp(-3.2 * x * x) * (1.0 - smoothstep(0.6, 1.0, abs(x)));
	float along = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.45, 1.0, UV.y));
	float dust = 0.85 + 0.15 * n2(vec2(UV.x * 3.0, UV.y * 5.0 - TIME * 0.04));
	float scene_z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_z, 1.0);
	float scene_d = -vp.z / vp.w;
	float soft = clamp((scene_d + VERTEX.z) / soft_depth, 0.0, 1.0);
	float facing = abs(dot(normalize(NORMAL), normalize(-VERTEX)));
	float view = smoothstep(0.25, 0.7, facing);
	ALBEDO = col * strength * across * along * dust * soft * view;
}
