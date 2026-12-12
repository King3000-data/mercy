// TOWN-V06 #4 window depth (Jared's v0.5 review: windows were flat dark rectangles). An inward-facing
// box inside each lane-side house: through the window holes you now see a room's back wall: plaster
// over stone, a floor beam band at every storey, and light. Per house (`mood`): 0 = dark room (deep
// warm brown, moon bounce, never black), 1 = lit (hearth/candle amber, gentle flicker), 2 = burning
// (raid fire inside: strong orange from below, fast flicker, smoke darkening the ceiling).
// Unshaded (no light cost); the box is hidden everywhere except through openings.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform float mood = 0.0;
uniform float seed = 0.0;
uniform float floor_y = 0.0;      // world height of the ground floor
uniform vec3 dark_col : source_color = vec3(0.075, 0.055, 0.06);
uniform vec3 lit_col : source_color = vec3(0.62, 0.36, 0.14);
uniform vec3 fire_col : source_color = vec3(1.0, 0.45, 0.12);

varying vec3 wp;

float h11(float x) { return fract(sin(x * 91.17 + seed * 13.1) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h11(i), h11(i + 1.0), f); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float y = wp.y - floor_y;
	float fy = fract(y / 3.1);                      // storey: 0 floor .. 1 ceiling
	// plaster blotches on the back wall (value only)
	float blot = n1(wp.x * 1.7 + wp.z * 1.3 + floor(y / 3.1) * 7.0) * 0.5 + n1(wp.x * 5.1 - wp.z * 4.3) * 0.25;
	vec3 wall = dark_col * (0.85 + blot * 0.45);
	// light falls off from a source low in the room (hearth / fire on the floor)
	float lift = 1.0 - smoothstep(0.05, 0.95, fy);
	float t = TIME;
	vec3 col = wall;
	if (mood > 1.5) {
		float fl = 0.75 + 0.25 * n1(t * 7.0) + 0.12 * n1(t * 17.0 + 3.0);
		col = mix(wall, fire_col * (0.55 + 0.65 * lift), (0.55 + 0.4 * lift) * fl);
		col *= 1.0 - smoothstep(0.62, 0.98, fy) * 0.55;   // smoke under the ceiling
	} else if (mood > 0.5) {
		float fl = 0.9 + 0.1 * n1(t * 3.0);
		col = mix(wall, lit_col * (0.55 + 0.6 * lift), (0.35 + 0.45 * lift) * fl);
	} else {
		col += vec3(0.03, 0.035, 0.06) * (1.0 - lift);        // cool moon bounce near the ceiling
	}
	// floor beams: a dark band at every storey line, joist ends below it
	float beam = smoothstep(0.90, 0.93, fy) + (1.0 - smoothstep(0.0, 0.035, fy));
	col = mix(col, col * 0.25, clamp(beam, 0.0, 1.0));
	ALBEDO = col;
}
