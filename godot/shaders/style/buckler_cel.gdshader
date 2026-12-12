shader_type spatial;
// v0.5 buckler (MS I.33 sword-and-buckler, c.1300): drawn-cel look to match the painted figures.
// Three flat light bands, a dark ink edge where the dish turns away, steel boss with a hard
// painted highlight. COLOR.r marks steel (1) vs. leather-faced board (0) per vertex.
render_mode cull_disabled, specular_disabled;
uniform vec4 steel : source_color = vec4(0.56, 0.56, 0.58, 1.0);
uniform vec4 face : source_color = vec4(0.42, 0.27, 0.16, 1.0);
uniform vec4 ink : source_color = vec4(0.12, 0.07, 0.08, 1.0);
uniform vec4 flash_col : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float flash = 0.0;

void fragment() {
	vec3 c = mix(face.rgb, steel.rgb, COLOR.r);
	float fv = abs(dot(NORMAL, VIEW));
	c *= mix(0.25, 1.0, smoothstep(0.10, 0.28, fv));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = flash_col.rgb * flash;
}

void light() {
	float nd = dot(NORMAL, LIGHT);
	float band = 0.45 * smoothstep(-0.05, 0.05, nd) + 0.55 * smoothstep(0.45, 0.55, nd);
	vec3 sh = vec3(0.52, 0.48, 0.62);
	DIFFUSE_LIGHT += mix(sh, vec3(1.0), band) * (0.55 + 0.45 * band) * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? max(ATTENUATION, 0.5) : ATTENUATION) / PI;
	// painted steel glint (boss and rim only)
	float h = dot(normalize(LIGHT + VIEW), NORMAL);
	SPECULAR_LIGHT += vec3(step(0.93, h)) * ALBEDO * 0.9 * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
