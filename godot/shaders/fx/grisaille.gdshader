shader_type spatial;
// c.1300 parish lancet: plain greenish quarry glass in diamond lead cames (grisaille), lit from
// outside by the moon. Unshaded; brightness kept under 1.0 so it never clips.
render_mode unshaded, cull_disabled;

uniform vec3 glass_col : source_color = vec3(0.46, 0.55, 0.58);
uniform vec3 sky_col : source_color = vec3(0.55, 0.66, 0.92);
uniform float energy = 0.55;
uniform float quarries = 5.0;   // diamonds across

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	float aspect = 2.6;
	vec2 g = vec2(uv.x * quarries, uv.y * quarries * aspect * 0.5);
	vec2 d = vec2(g.x + g.y, g.x - g.y);
	vec2 cell = floor(d);
	vec2 f = fract(d);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float lead = 1.0 - smoothstep(0.035, 0.075, edge);
	float wob = hash(cell) * 0.18 + 0.82;                  // each pane a slightly different pour
	float seed = smoothstep(0.42, 0.5, abs(f.x - 0.5) + abs(f.y - 0.5)) * 0.08;
	vec3 c = mix(glass_col, sky_col, 0.45) * wob * (1.0 - seed);
	// brighter toward the top where the moon is, darker at the sill
	c *= mix(0.65, 1.0, smoothstep(0.0, 0.9, 1.0 - uv.y));
	// border fillet
	float border = step(uv.x, 0.06) + step(0.94, uv.x);
	vec3 lead_c = vec3(0.05, 0.05, 0.06);
	ALBEDO = mix(c * energy, lead_c, clamp(lead + border, 0.0, 1.0));
}
