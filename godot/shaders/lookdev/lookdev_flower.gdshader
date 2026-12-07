shader_type spatial;
render_mode cull_disabled;
// LOOKDEV spring flowers: tiny tilted quads, petals drawn procedurally; per-instance colour from MultiMesh.
// UV in 0..1 across the quad; INSTANCE_CUSTOM.x picks the petal count.
varying vec4 icol;
varying float petals;

void vertex() {
	icol = COLOR;
	petals = 5.0 + floor(INSTANCE_CUSTOM.x * 4.0);
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float shape = 0.62 + 0.38 * cos(a * petals);
	if (r > shape) {
		discard;
	}
	float centre = 1.0 - smoothstep(0.18, 0.28, r);
	vec3 c = mix(icol.rgb, vec3(0.95, 0.75, 0.15), centre * icol.a);
	ALBEDO = c * mix(0.75, 1.0, r / shape);
	BACKLIGHT = c * 0.4;
	ROUGHNESS = 0.7;
}
