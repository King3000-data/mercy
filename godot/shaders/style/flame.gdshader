shader_type spatial;
// Round 3 torch/candle flame: the glow box becomes a licking, flickering painted flame (tapering
// tongue that leans with the wind, bright core, orange rim), plus a short-lived smoke wisp above.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/style/wind.gdshaderinc"
uniform vec4 core : source_color = vec4(1.0, 0.92, 0.62, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform float energy = 3.0;
varying float yy;
void vertex(){
	yy=VERTEX.y+0.5;
	vec3 wp=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;  // per-instance (multimesh) origin
	float ph=wp.x*3.1+wp.z*1.7;
	float lick=sin(TIME*13.0+ph)*0.5+sin(TIME*21.0+ph*2.0)*0.3;
	VERTEX.xz*=mix(1.0,0.15,yy);                       // taper to a tongue
	VERTEX.y*=1.0+0.25*sin(TIME*9.0+ph);               // height flicker
	VERTEX.x+=yy*yy*(lick*0.18+mercy_wind.x*mercy_wind.z*0.35);
	VERTEX.z+=yy*yy*(mercy_wind.y*mercy_wind.z*0.35);
}
void fragment(){
	float f=0.8+0.2*sin(TIME*17.0+FRAGCOORD.x*0.01);
	ALBEDO=mix(core.rgb,rim.rgb,smoothstep(0.2,0.9,yy))*energy*f;
}
