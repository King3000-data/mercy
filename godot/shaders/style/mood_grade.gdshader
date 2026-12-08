shader_type canvas_item;
// v0.5 MoodDirector grade: split-tone (coloured shadows, never black), brightness/saturation hush,
// coloured vignette (low-health pulse adds red), optional flicker darkness for demon moods.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 shadow_tint : source_color = vec4(0.16, 0.12, 0.3, 1.0);
uniform vec4 highlight_tint : source_color = vec4(1.0, 0.92, 0.75, 1.0);
uniform float tint_amount = 0.2;
uniform float brightness = 1.0;
uniform float vignette = 0.3;
uniform vec4 vignette_col : source_color = vec4(0.08, 0.04, 0.08, 1.0);
uniform float hurt = 0.0;          // 0..1 low-health
uniform float flicker = 0.0;       // 0..1 darkness flicker strength
uniform float time_s = 0.0;

void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// split tone: lift shadows toward the shadow hue (coloured, never pure black), warm highlights
	vec3 sh = mix(c, max(c, shadow_tint.rgb * 0.35) * mix(vec3(1.0), shadow_tint.rgb * 2.2, 0.5), (1.0 - smoothstep(0.0, 0.45, l)) * tint_amount);
	vec3 hi = mix(sh, sh * highlight_tint.rgb * 1.08, smoothstep(0.45, 1.0, l) * tint_amount);
	c = hi * brightness;
	if (flicker > 0.0) {
		float f = 0.5 + 0.5 * sin(time_s * 11.0) * sin(time_s * 3.7 + 1.3);
		c *= 1.0 - flicker * 0.35 * smoothstep(0.55, 1.0, f);
	}
	vec2 d = SCREEN_UV - 0.5;
	d.x *= 1.6;
	float v = smoothstep(0.35, 1.05, length(d) * 1.35);
	float pulse = hurt * (0.65 + 0.35 * sin(time_s * 4.0));
	vec3 vc = mix(vignette_col.rgb, vec3(0.45, 0.02, 0.03), clamp(hurt, 0.0, 1.0));
	c = mix(c, vc, clamp(v * (vignette + pulse * 0.6), 0.0, 0.92));
	COLOR = vec4(c, 1.0);
}
