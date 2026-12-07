shader_type spatial;
// Round 3 distant birds: tiny ink-dark V silhouettes wheeling in loose flocks above the valley.
// Each instance circles its own centre (INSTANCE_CUSTOM: phase, radius, speed, height wobble);
// wingtips (UV.x = 1) flap. Unshaded, so they read as painted strokes against the sky.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 ink : source_color = vec4(0.10, 0.07, 0.09, 1.0);
instance uniform float perch = 0.0;   // perched birds: wings folded, no circling

void vertex(){
	vec4 c=INSTANCE_CUSTOM*(1.0-perch);
	float ph=c.x*6.2831+TIME*c.z;
	vec3 off=vec3(cos(ph)*c.y,sin(TIME*0.7+c.x*9.0)*c.w,sin(ph)*c.y*0.5);
	float flap=sin(TIME*(7.0+c.x*3.0)+c.x*20.0);
	// glide some of the time
	flap*=smoothstep(-0.2,0.4,sin(TIME*0.9+c.x*13.0));
	VERTEX.y+=UV.x*flap*0.35*abs(VERTEX.x)*(1.0-perch);
	VERTEX.x*=mix(1.0,0.3,perch);
	VERTEX+=off/length(MODEL_MATRIX[0].xyz);
}
void fragment(){ ALBEDO=ink.rgb; }
