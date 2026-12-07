shader_type spatial;
// Round 3 painted water: flowing surface with banded ripples, travelling glints that catch the
// low sun, a darker deep tone and a light rim. mode 0 = still water (well/trough: concentric
// ripples and slow glints); mode 1 = stream (UV.x along the flow, UV.y across the bed).
render_mode specular_disabled, cull_disabled;
#include "res://shaders/style/wind.gdshaderinc"
uniform vec4 deep : source_color = vec4(0.10, 0.14, 0.16, 1.0);
uniform vec4 surface : source_color = vec4(0.36, 0.42, 0.46, 1.0);
uniform vec4 glint : source_color = vec4(1.0, 0.78, 0.52, 1.0);
uniform int mode = 0;
uniform float flow = 0.6;     // m/s along UV.x (stream)
uniform float unshaded_amt = 0.0;

float h(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}

void fragment(){
	vec2 p=UV;
	float t=TIME;
	float rip;
	float sp;
	if(mode==1){
		vec2 q=vec2(p.x-t*flow,p.y);
		rip=n(q*vec2(0.8,6.0))*0.6+n(q*vec2(2.1,13.0)+3.0)*0.4;
		float lanes=sin(q.y*25.0+n(q*vec2(0.5,2.0))*6.0);
		rip=mix(rip,lanes*0.5+0.5,0.3);
		sp=n(vec2(p.x*9.0-t*flow*9.0,p.y*40.0+t*0.5));
	} else {
		float r=length(p-0.5);
		float g=mercy_gust(vec3(p.x,0.0,p.y),t);
		rip=sin(r*60.0-t*3.0)*0.5+0.5;
		rip=mix(rip,n(p*14.0+vec2(t*0.6*g,t*0.3)),0.5);
		sp=n(p*30.0+vec2(t*0.8,-t*0.5));
	}
	float band=smoothstep(0.45,0.5,rip)*0.5+smoothstep(0.72,0.76,rip)*0.5;  // flat painted bands
	vec3 col=mix(deep.rgb,surface.rgb,band*0.8);
	float gl=smoothstep(0.86,0.9,sp)*(0.5+0.5*sin(t*6.0+sp*40.0));
	col=mix(col,glint.rgb,gl*0.9);
	ALBEDO=col*(1.0-unshaded_amt);
	EMISSION=col*unshaded_amt+glint.rgb*gl*0.8;
	ROUGHNESS=0.35;
}
