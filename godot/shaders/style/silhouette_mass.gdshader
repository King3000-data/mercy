shader_type spatial;
// Round 3 foreground masses: the organic bottom lip (kerb stones, dry-stone wall tops, roots,
// banked earth) and the dark frame-edge silhouettes (pillars, trunks, hanging boughs).
// Deep shadow values with a faint warm catch-light on upward faces; never a bright brick tone.
// edge_fade > 0: dissolve while the element crosses the middle of the frame (frame-edge pieces).
render_mode cull_disabled, specular_disabled;
uniform vec4 pigment : source_color = vec4(0.11, 0.09, 0.08, 1.0);
uniform vec4 catch_col : source_color = vec4(0.42, 0.28, 0.17, 1.0);
uniform float catch_amt = 0.35;
uniform float edge_fade = 0.0;
varying vec3 world;
varying vec3 wn;

float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float s=0.0,a=0.5;for(int i=0;i<4;i++){s+=a*noise(p);p=p*2.03+vec2(1.7,9.2);a*=0.5;}return s;}

#include "res://shaders/style/wind.gdshaderinc"
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	if(COLOR.a>0.0){ // grass blades: tips whip in the gust
		float g=mercy_gust(world,TIME);
		float k=COLOR.a*COLOR.a*2.8;
		vec3 off=mercy_wind_dir3()*k*(0.06+0.14*g+0.05*sin(TIME*4.3+world.x*2.1+world.z*1.7));
		VERTEX+=inverse(mat3(MODEL_MATRIX))*off;
		world+=off;
	}
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	if(edge_fade>0.0){
		float x=abs(SCREEN_UV.x-0.5);
		float keep=smoothstep(0.36,0.47,x); // v0.2c: reserve only the outer 14%, never wall off the vista
		float d=hash(floor(FRAGCOORD.xy*0.5))*0.6+fbm(world.xy*3.0+world.zz)*0.4;
		if(keep<d*edge_fade)discard;
	}
	vec2 p=abs(wn.y)>0.6?world.xz:(abs(wn.x)>abs(wn.z)?world.zy:world.xy);
	vec3 col=pigment.rgb*COLOR.rgb;
	// v0.5: foreground masses are deep coloured shade, not black: lift and tint toward violet-brown
	col=max(col,vec3(0.10,0.08,0.09))*1.12;
	col*=0.84+0.32*fbm(p*2.2);
	// stone breakup: darker joints between irregular blocks
	float j=smoothstep(0.42,0.5,abs(noise(p*vec2(3.0,5.0))-0.5));
	col*=1.0-j*0.35;
	// warm catch-light on upward-facing tops (the only light that reaches the lip)
	float up=smoothstep(0.35,0.9,abs(wn.y))*(0.6+0.4*noise(p*6.0));
	col=mix(col,catch_col.rgb*COLOR.rgb,up*catch_amt*COLOR.a);
	ALBEDO=col;
	ROUGHNESS=1.0;
}

void light(){
	float nd=dot(NORMAL,LIGHT);
	float band=0.5*smoothstep(-0.05,0.1,nd)+0.5*smoothstep(0.35,0.5,nd);
	DIFFUSE_LIGHT+=mix(vec3(0.62,0.52,0.56),vec3(1.0),band)*(0.5+0.4*band)*LIGHT_COLOR*(LIGHT_IS_DIRECTIONAL?max(ATTENUATION,0.45):ATTENUATION)/3.14159; // TOWN-V06: no floor for omnis (square cluster tiles)
}
