shader_type sky;
// LOOKDEV dusk sky: zenith/horizon gradient, sun-side warm glow, anti-sun rose belt, sun disc,
// procedural altocumulus / cirrus lit from below by the low sun. All colours are linear (HDR).
uniform vec3 zenith_col : source_color = vec3(0.10, 0.14, 0.30);
uniform vec3 mid_col : source_color = vec3(0.62, 0.72, 0.80);
uniform float mid_pos = 0.38;
uniform vec3 horizon_col : source_color = vec3(0.85, 0.55, 0.42);
uniform vec3 sun_side_col : source_color = vec3(1.0, 0.62, 0.30);
uniform vec3 anti_sun_col : source_color = vec3(0.62, 0.38, 0.48);
uniform vec3 ground_col : source_color = vec3(0.18, 0.13, 0.13);
uniform vec3 sun_col : source_color = vec3(1.0, 0.78, 0.5);
uniform vec3 cloud_lit_col : source_color = vec3(1.0, 0.6, 0.38);
uniform vec3 cloud_dark_col : source_color = vec3(0.32, 0.22, 0.34);
uniform float energy = 1.0;
uniform float horizon_sharp = 0.32;
uniform float glow_strength = 1.6;
uniform float sun_disc = 0.012;
uniform float sun_disc_energy = 24.0;
uniform float cloud_cover = 0.52;
uniform float cloud_scale = 0.35;
uniform float cloud_opacity = 0.85;
uniform float cirrus = 0.5;
uniform vec2 cloud_offset = vec2(0.0, 0.0);
uniform float shafts = 0.0; // crepuscular light shafts fanning from the low sun through the clouds

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 6; i++) { s += a * vnoise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return s;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sd = normalize(LIGHT0_DIRECTION);
	float h = d.y;
	float mu = dot(d, sd);
	// azimuthal factor: 1 toward the sun, 0 away
	vec2 dh = normalize(d.xz + vec2(1e-5));
	vec2 sh = normalize(sd.xz + vec2(1e-5));
	float az = dot(dh, sh) * 0.5 + 0.5;
	vec3 hor = mix(anti_sun_col, horizon_col, smoothstep(0.0, 0.7, az));
	hor = mix(hor, sun_side_col, smoothstep(0.45, 1.0, az) * 0.85);
	float t = pow(clamp(h, 0.0, 1.0), horizon_sharp);
	vec3 col = t < mid_pos ? mix(hor, mid_col, smoothstep(0.0, mid_pos, t)) : mix(mid_col, zenith_col, smoothstep(mid_pos, 1.0, t));
	// warm band right above the horizon toward the sun
	col += sun_side_col * pow(max(mu, 0.0), 6.0) * glow_strength * 0.35 * (1.0 - t * 0.7);
	col += sun_col * pow(max(mu, 0.0), 80.0) * glow_strength;
	// below the horizon
	if (h < 0.0) {
		col = mix(hor * 0.75, ground_col, smoothstep(0.0, -0.15, h));
	}
	// clouds: projected on a dome
	if (h > 0.0) {
		vec2 p = d.xz / (h + 0.12) * cloud_scale + cloud_offset;
		vec2 w = vec2(fbm(p * 0.6 + 3.1), fbm(p * 0.6 - 7.4));
		float n = fbm(p + w * 1.2);
		float dens = smoothstep(cloud_cover, cloud_cover + 0.12, n);
		// cirrus streaks
		vec2 q = vec2(p.x * 0.35 + p.y * 0.2, p.y * 3.0 - p.x * 0.6);
		float ci = smoothstep(0.55, 0.85, fbm(q * 0.7 + w)) * cirrus;
		dens = max(dens, ci * 0.45);
		// lighting: sample toward the sun for self-shadow
		vec2 toward = normalize(sh) * 0.08;
		float n2 = fbm(p + toward + w * 1.2);
		float shade = clamp(0.5 + (n - n2) * 4.0, 0.0, 1.0);
		float sun_close = pow(max(mu, 0.0), 3.0);
		vec3 cl = mix(cloud_dark_col, cloud_lit_col, shade * 0.7 + sun_close * 0.4);
		cl += sun_col * pow(max(mu, 0.0), 12.0) * (1.0 - dens) * 1.5; // silver lining toward the sun
		float fade = smoothstep(0.0, 0.08, h);
		col = mix(col, cl, dens * cloud_opacity * fade);
		if (shafts > 0.0) {
			vec3 t1 = normalize(cross(sd, vec3(0.0, 1.0, 0.0)));
			vec3 t2 = cross(t1, sd);
			float ang = atan(dot(d, t2), dot(d, t1));
			float rays = smoothstep(0.45, 0.85, vnoise(vec2(ang * 7.0, 3.0)) * 0.7 + vnoise(vec2(ang * 19.0, 8.0)) * 0.3);
			float fall = pow(max(mu, 0.0), 2.5) * smoothstep(0.0, 0.1, h) * (1.0 - smoothstep(0.25, 0.7, h));
			col += sun_side_col * rays * fall * shafts * 0.55 * (1.0 - dens * 0.5);
		}
	}
	// sun disc (behind clouds is fine: dusk)
	col += sun_col * sun_disc_energy * smoothstep(cos(sun_disc), cos(sun_disc * 0.75), mu) * step(0.0, h + 0.01);
	COLOR = col * energy;
}
