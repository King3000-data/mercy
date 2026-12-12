shader_type spatial;
// MERCY finished-prop material (env-assets pass, 11 Dec 2026). Hand-painted albedo (Meshy/Codex art)
// lit with the same soft three-value painted ramp and colour-script shadow tint as painted_world, plus
// the global mood rim, so props sit in the town/church paint instead of looking like PBR models.
render_mode diffuse_lambert, specular_disabled;
global uniform vec4 mercy_shadow_tint;
global uniform vec4 mercy_rim_color;
global uniform float mercy_rim_strength;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float saturation = 0.92;   // Meshy bakes run hot under dusk light: calm them a touch
uniform float value = 0.95;
uniform float mip_bias = -0.5;
uniform float emission_from_albedo = 0.0;   // embers, glowing coals (masked by warmth)
uniform float fade_alpha = 1.0;

void fragment() {
	vec3 c = texture(albedo_tex, UV, mip_bias).rgb * tint.rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation) * value;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if (emission_from_albedo > 0.0) {
		float warm = smoothstep(0.25, 0.6, c.r - c.b) * smoothstep(0.45, 0.8, c.r);
		EMISSION = c * warm * emission_from_albedo;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += mercy_rim_color.rgb * rim * mercy_rim_strength * 0.35 * c;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float lv = min(nl, ATTENUATION * 2.0 - 1.0);
	float lit = smoothstep(0.22, 0.46, lv);
	float mid = smoothstep(-0.22, 0.02, lv);
	vec3 sh = mix(vec3(0.38, 0.35, 0.43), mercy_shadow_tint.rgb * 0.70, 0.45) * 1.0;
	vec3 md = mix(vec3(0.64), mercy_shadow_tint.rgb * 0.96, 0.21);
	vec3 v = mix(mix(sh, md, mid), vec3(1.0), lit);
	// directional key/fill: painted ramp everywhere (coloured shadow band, like painted_world);
	// omni fire/candle light: same ramp but faded by distance so pools stay local
	float fall = LIGHT_IS_DIRECTIONAL ? 1.0 : clamp(ATTENUATION * 3.0, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * v * fall;
}
