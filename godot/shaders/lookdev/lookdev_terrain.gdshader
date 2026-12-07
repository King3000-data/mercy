shader_type spatial;
// LOOKDEV terrain: spring meadow / dry earth / leaf litter blended by multi-scale noise and slope,
// with macro colour variation so the ground never reads as one flat green or tan patch.
uniform sampler2D grass_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass_fresh : source_color = vec3(0.30, 0.40, 0.14);
uniform vec3 grass_olive : source_color = vec3(0.36, 0.36, 0.17);
uniform vec3 grass_dry : source_color = vec3(0.50, 0.42, 0.24);
uniform vec3 dirt_tint : source_color = vec3(0.58, 0.44, 0.32);
uniform float tex_scale = 0.33;
uniform float dirt_amount = 0.35;
uniform float tex_contrast = 1.0;   // 0 = flat colour (painted looks), 1 = full texture detail
uniform float far_flatten = 120.0;  // metres: beyond this texture detail fades (no tiling in the distance)
varying vec3 wpos;
varying vec3 wnrm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.07; a *= 0.5; }
	return s;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = wpos.xz * tex_scale;
	vec2 uv2 = wpos.xz * tex_scale * 0.27 + vec2(0.37, 0.71);
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float detail = (1.0 - smoothstep(far_flatten * 0.5, far_flatten, dist)) * tex_contrast;
	float n1 = fbm(wpos.xz / 55.0);
	float n2 = fbm(wpos.xz / 11.0 + 4.0);
	float n3 = vnoise(wpos.xz / 2.3);
	float slope = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	// albedo: two scales of the meadow texture break the tiling
	vec3 ga = mix(texture(grass_alb, uv).rgb, texture(grass_alb, uv2).rgb, 0.45);
	float gl = dot(ga, vec3(0.333));
	vec3 gcol = mix(grass_fresh, grass_olive, smoothstep(0.35, 0.7, n1));
	gcol = mix(gcol, grass_dry, smoothstep(0.55, 0.85, n2) * 0.6);
	gcol *= mix(0.82, 1.12, n3);
	vec3 grass = gcol * mix(1.0, gl * 2.4, detail);
	vec3 da = texture(dirt_alb, uv * 0.8).rgb;
	vec3 la = texture(litter_alb, uv * 0.7).rgb;
	vec3 dirt = dirt_tint * mix(1.0, dot(mix(da, la, n3), vec3(0.333)) * 2.2, detail);
	float dm = smoothstep(0.62 - dirt_amount * 0.4, 0.8 - dirt_amount * 0.4, n2 * 0.6 + slope * 1.6 + (n1 - 0.5) * 0.4);
	ALBEDO = mix(grass, dirt, dm);
	vec3 nm = mix(texture(grass_nrm, uv).rgb, texture(dirt_nrm, uv * 0.8).rgb, dm);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nm, detail);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	AO = mix(1.0, 0.85 + 0.15 * n3, detail);
}
