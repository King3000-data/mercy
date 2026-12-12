shader_type spatial;
// One of Legion's eyes: bloodshot pale sclera, sick amber iris, a goat's slit pupil that tracks Elias,
// heavy dark lids that blink. Mildly self-lit so it reads in the dark nave, never glamorous.
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec2 look = vec2(0.0);      // -1..1 pupil offset
uniform float blink = 0.0;          // 0 open .. 1 shut
uniform float open_amt = 1.0;       // 0 asleep .. 1 awake (fades in when they open along the beams)
uniform float seed = 0.0;
uniform float hurt = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 2.0);
	// almond-shaped opening; lids close from top and bottom
	float lid = (1.0 - p.x * p.x) * 0.62 * (1.0 - blink) * open_amt;
	float inside = step(abs(p.y), lid);
	float lidline = smoothstep(0.0, 0.07, lid - abs(p.y));
	float shape = step(abs(p.y), (1.0 - p.x * p.x) * 0.78);
	if (shape < 0.5) { discard; }
	vec3 lidc = vec3(0.05, 0.035, 0.04);
	vec2 q = p - look * 0.28;
	float r = length(q * vec2(1.0, 1.0));
	// veined sclera
	float vein = smoothstep(0.92, 1.0, sin(atan(p.y, p.x) * 23.0 + hash(floor(p * 9.0)) * 2.0)) * smoothstep(0.3, 0.9, length(p));
	vec3 sclera = mix(vec3(0.78, 0.72, 0.58), vec3(0.6, 0.12, 0.1), vein * 0.8);
	vec3 iris = mix(vec3(0.72, 0.5, 0.08), vec3(0.32, 0.14, 0.02), smoothstep(0.08, 0.34, r));
	float in_iris = 1.0 - smoothstep(0.33, 0.36, r);
	float pupil = 1.0 - smoothstep(0.045, 0.065, abs(q.x) + max(0.0, abs(q.y) - 0.18) * 0.6);
	vec3 col = mix(sclera, iris, in_iris);
	col = mix(col, vec3(0.0), pupil * in_iris);
	col *= mix(0.35, 1.0, lidline);   // shadow under the lid
	col = mix(lidc, col, inside);
	col += vec3(1.0) * hurt * 0.6;
	ALBEDO = col * 1.1;
}
