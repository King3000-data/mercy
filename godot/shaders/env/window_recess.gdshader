// TOWN-V06 #4 window depth (Jared's v0.5 review: windows were flat dark rectangles). Window opening
// panel for the dressing facades (style_dressing `_window`, a thin box flush in the wall). Paints a
// recess with depth instead of a flat fill: the stone reveal's shadow along the top and the lit side,
// a darker band where the inner sill sits, and the room beyond. Per window (hash of its position):
// ~45% dark rooms (deep warm brown, moon bounce, never black), ~35% lit (hearth/candle amber from
// below), ~20% burning (orange, flickering, smoke under the lintel). Unshaded, no light cost.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec3 dark_col : source_color = vec3(0.10, 0.075, 0.075);
uniform vec3 lit_col : source_color = vec3(0.78, 0.45, 0.18);
uniform vec3 fire_col : source_color = vec3(1.0, 0.46, 0.12);
uniform float lit_share = 0.35;
uniform float fire_share = 0.20;

varying vec3 lp;      // box-local position (-0.5 .. 0.5)
varying float rnd;    // per window

float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void vertex() {
	lp = VERTEX;
	rnd = h(floor(MODEL_MATRIX[3].xyz * 4.0));
}

void fragment() {
	vec2 q = lp.xy + 0.5;                    // 0..1 across the opening (y up)
	float t = TIME;
	float mood = rnd < fire_share ? 2.0 : (rnd < fire_share + lit_share ? 1.0 : 0.0);
	// room light rises from below (fire / hearth on the floor), the lintel throws shadow down
	float below = 1.0 - smoothstep(0.0, 1.0, q.y);
	vec3 col = dark_col * (0.75 + 0.5 * below);
	if (mood > 1.5) {
		float fl = 0.72 + 0.2 * sin(t * 9.0 + rnd * 40.0) * sin(t * 5.3 + rnd * 9.0) + 0.08 * sin(t * 23.0);
		col = mix(col, fire_col * (0.5 + 0.8 * below), (0.45 + 0.5 * below) * fl);
		col *= 1.0 - smoothstep(0.55, 1.0, q.y) * 0.6;        // smoke under the lintel
	} else if (mood > 0.5) {
		float fl = 0.93 + 0.07 * sin(t * 2.7 + rnd * 30.0);
		col = mix(col, lit_col * (0.45 + 0.6 * below), (0.3 + 0.45 * below) * fl);
	} else {
		col += vec3(0.025, 0.03, 0.055) * q.y;                // cool moon bounce at the top
	}
	// recess depth: the reveal's shadow along the top and one side, the inner sill a dark band
	float rev = (1.0 - smoothstep(0.0, 0.16, 1.0 - q.y)) * 0.7 + (1.0 - smoothstep(0.0, 0.10, q.x)) * 0.45;
	float sill = 1.0 - smoothstep(0.04, 0.10, q.y);
	col *= 1.0 - clamp(rev + sill * 0.5, 0.0, 0.85);
	ALBEDO = col;
}
