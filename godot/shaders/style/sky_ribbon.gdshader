shader_type spatial;
// Round 3 painted sky layer (BC method, original): long stylised cloud ribbons streaked by the
// wind, cut with crisp painted edges in 2-3 flat value bands (warm lit belly toward the sun,
// mauve body, dark plum underside), drifting slowly. Drawn on a cylindrical curtain far behind
// the vista (unshaded, opaque + discard, no sky radiance re-bake). UV.x = arc metres, UV.y = 0..1
// up the curtain. mode 1 = hearth smoke plume (soft-edged rising column, UV.y up the plume),
// mode 2 = valley haze band (drifting, dithered).
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform vec4 lit_col : source_color = vec4(1.0, 0.70, 0.45, 1.0);
uniform vec4 body_col : source_color = vec4(0.78, 0.52, 0.56, 1.0);
uniform vec4 dark_col : source_color = vec4(0.45, 0.32, 0.42, 1.0);
uniform float cover = 0.55;
uniform float scale = 900.0;     // metres per ribbon wavelength
uniform float speed = 6.0;       // metres per second along the arc
uniform float seed = 0.0;
uniform vec2 sun_u = vec2(0.0, 1.0); // arc position of the sun (m) and glow width (as fraction)
uniform float arc_len = 1.0;
uniform int mode = 0;

float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float s=0.0,a=0.5;for(int i=0;i<5;i++){s+=a*noise(p);p=p*2.03+vec2(1.7,9.2);a*=0.5;}return s;}
float bayer(vec2 fc){ivec2 c=ivec2(fc)&ivec2(3);int i=c.x+c.y*4;float b[16]=float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);return (b[i]+0.5)/16.0;}

void fragment(){
	vec3 col;
	if(mode==1){
		// smoke: thin column rising, leaning with the wind, widening and fading
		float t=UV.y;
		float x=UV.x-0.5-t*t*0.9;
		float w=0.05+t*0.22;
		float n=fbm(vec2(x*3.0,t*4.0-TIME*0.25+seed));
		float m=smoothstep(w,w*0.4,abs(x+(n-0.5)*w*1.4))*smoothstep(1.0,0.45,t)*smoothstep(0.0,0.05,t);
		if(m*0.75<bayer(FRAGCOORD.xy))discard;
		col=mix(dark_col.rgb,body_col.rgb,t);
	} else if(mode==2){
		float s=(UV.x+TIME*speed)/scale+seed;
		float n=fbm(vec2(s,UV.y*2.0+seed));
		float m=smoothstep(0.0,0.35,UV.y)*smoothstep(1.0,0.5,UV.y)*smoothstep(0.35,0.65,n)*cover;
		if(m<bayer(FRAGCOORD.xy))discard;
		col=body_col.rgb;
	} else {
	// ribbons: stretched along the arc (wind), tapering at both ends, layered streaks
	float s=(UV.x+TIME*speed)/scale+seed*13.0;
	float y=UV.y;
	vec2 p=vec2(s,y*3.2);
	float warp=fbm(vec2(s*0.6,y*1.5+seed))*1.6;
	float streak=fbm(vec2(s*0.9+warp,y*9.0+warp*2.0));
	float mass=fbm(vec2(s*0.35-TIME*0.004,y*2.2+seed*3.0+TIME*0.012));   // slow morph (shapes boil as they drift)
	float band=smoothstep(0.0,0.18,y)*smoothstep(1.0,0.55,y);
	float d=streak*0.55+mass*0.65-0.05+(band-1.0)*0.6;
	float m=d-cover;
	// crisp painted edge with ragged wind-torn tips
	float rag=(noise(vec2(s*14.0,y*30.0))-0.5)*0.05;
	if(m+rag<0.0)discard;
	// value bands: underside dark, body, lit belly/rim toward the sun
	float sun=1.0-clamp(abs(UV.x-sun_u.x)/(arc_len*sun_u.y),0.0,1.0);
	float under=fbm(vec2(s*1.3+1.7,y*6.0-0.3));
	float b_body=step(0.42-y*0.25,under);
	col=mix(dark_col.rgb,body_col.rgb,b_body);
	float rim=1.0-smoothstep(0.0,0.035+sun*0.04,m);    // edge band lit by the low sun
	col=mix(col,lit_col.rgb,clamp(rim*(0.35+sun*0.65)+sun*0.25*b_body,0.0,1.0));
	}
	ALBEDO=col;
}
