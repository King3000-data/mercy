shader_type spatial;
// Round 3 painted vista: one ridgeline curtain per depth layer. UV.x = metres along the arc,
// UV.y = this column's ridge height (m). Fields follow the contours (bands parallel to the ridge,
// broken irregularly along it), hedge and cypress lines on some field edges, holm-oak woods,
// a warm dusk catch-light along the crest and haze that thickens down into the valley.
render_mode unshaded, fog_disabled, cull_disabled;
uniform vec4 lit_col : source_color = vec4(0.56, 0.52, 0.32, 1.0);
uniform vec4 shade_col : source_color = vec4(0.25, 0.27, 0.22, 1.0);
uniform vec4 wood_col : source_color = vec4(0.16, 0.20, 0.14, 1.0);
uniform vec4 haze_col : source_color = vec4(0.66, 0.52, 0.56, 1.0);
uniform float haze = 0.3;
uniform float scale = 1.0;        // metres per pattern unit (grows with distance)
uniform float fields = 1.0;
uniform float woods = 0.4;
uniform float seed = 0.0;
uniform int solid = 0;            // 1 = town/tower silhouette: flat layer value
uniform float crest_r = 1000.0;
global uniform float mercy_drawn_world;
varying float wy;

float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float s=0.0,a=0.5;for(int i=0;i<4;i++){s+=a*noise(p);p=p*2.03+vec2(1.7,9.2);a*=0.5;}return s;}

void vertex(){ wy=(MODEL_MATRIX*vec4(VERTEX,1.0)).y; }

void fragment(){
	float s=UV.x/scale+seed*37.0;
	float d=(max(UV.y-wy,0.0)+abs(UV2.x-crest_r)*0.06)/scale; // contour coordinate below the crest
	vec3 col;
	if(solid==1){
		col=mix(shade_col.rgb,lit_col.rgb,0.25)*0.82;
		col=mix(col,haze_col.rgb,haze*0.85);
	} else {
	// contour-following field bands, broken along the slope
	float warp=(fbm(vec2(s*0.03,d*0.04))-0.5)*7.0;
	float bh=5.0+3.0*hash(vec2(floor(d/9.0),seed));
	float bi=floor((d+warp)/bh);
	float fb=fract((d+warp)/bh);
	float cw=14.0+22.0*hash(vec2(bi,seed+1.0));
	float cs=s+hash(vec2(bi,seed+3.0))*60.0+(noise(vec2(d*0.3,bi))-0.5)*6.0;
	float ci=floor(cs/cw);
	float cf=fract(cs/cw);
	float pick=hash(vec2(bi*3.1+ci,seed+5.0));
	vec3 wheat=vec3(0.44,0.52,0.25), fallow=vec3(0.62,0.52,0.31), plough=vec3(0.46,0.33,0.24);
	vec3 meadow=vec3(0.50,0.55,0.30), olive=vec3(0.47,0.50,0.40);
	vec3 fcol=pick<0.25?wheat:(pick<0.45?fallow:(pick<0.6?plough:(pick<0.8?meadow:olive)));
	fcol*=0.9+0.2*noise(vec2(s,d)*0.6);
	if(pick>=0.8){ // olive terrace: rows of dots
		float dots=smoothstep(0.35,0.2,length(vec2(fract(cs*0.5)-0.5,(fract(fb*3.0)-0.5)*0.8)));
		fcol=mix(fcol,vec3(0.30,0.34,0.27),dots*0.7);
	}
	if(pick>=0.45&&pick<0.6){ fcol*=0.9+0.12*sin(d*9.0+s*0.2); } // furrows along the contour
	vec3 base=mix(lit_col.rgb,fcol*(dot(lit_col.rgb,vec3(0.333))/0.47)*mix(vec3(1.0),lit_col.rgb/max(dot(lit_col.rgb,vec3(0.333)),0.01),0.35),fields);
	// hedges and cypress lines on some field edges
	float edge=min(min(fb,1.0-fb)*bh,min(cf,1.0-cf)*cw);
	float hedge=(1.0-smoothstep(0.3,0.9,edge))*step(0.45,hash(vec2(bi,ci+seed)));
	float cyp=step(0.82,hash(vec2(floor(cs*0.9),bi)))*smoothstep(0.45,0.2,abs(fract(cs*0.9)-0.5))*(1.0-smoothstep(0.0,1.6,fb*bh));
	base=mix(base,wood_col.rgb*0.8,clamp(hedge*0.8+cyp,0.0,1.0)*fields);
	// holm-oak woods: clumpy masses, denser near the crest and in the gullies
	float wm=fbm(vec2(s*0.045,d*0.09)+seed)+woods*0.5-0.40+0.12*(1.0-smoothstep(0.0,10.0,d));
	wm+=(noise(vec2(s,d)*1.3)-0.5)*0.16;     // crown-dotted wood edges instead of blob outlines
	float wood=smoothstep(0.49,0.53,wm);
	vec3 wc=wood_col.rgb*(0.85+0.3*noise(vec2(s,d)*0.9))*vec3(0.95,1.08,0.92);
	base=mix(base,wc,wood);
	// Round 3c: white-road (strade bianche) climbing the slopes, lined by cypress avenues
	float rs=s+(noise(vec2(d*0.035,seed*5.0))-0.5)*28.0;
	float rx=(fract(rs/150.0+seed*0.31)-0.5)*150.0;
	float road=(1.0-smoothstep(0.35,0.7,abs(rx)))*fields;
	float avenue=step(abs(abs(rx)-1.7),0.55)*smoothstep(0.42,0.2,abs(fract(d*0.55)-0.5))*fields;
	base=mix(base,vec3(0.72,0.64,0.50)*(dot(lit_col.rgb,vec3(0.333))/0.42),road*0.85);
	base=mix(base,wood_col.rgb*0.55,avenue);
	// scattered dark olive/oak crowns in the open fields (dotting gives texture at any scale)
	vec2 tg=floor(vec2(s,d)*vec2(0.55,0.8));
	float tree=step(0.86,hash(tg+seed))*smoothstep(0.42,0.25,length(fract(vec2(s,d)*vec2(0.55,0.8))-0.5));
	base=mix(base,wood_col.rgb*0.75,tree*fields*0.85);
	// crest catch-light and valley shade
	float crest=1.0-smoothstep(0.0,3.0+noise(vec2(s*0.2,0.0))*3.0,d);
	col=mix(mix(shade_col.rgb,base,0.82),base*1.22,crest*0.6);
	col=mix(col,col*shade_col.rgb*2.2,smoothstep(20.0,90.0,d)*0.5);
	float h=clamp(haze*0.85+(1.0-haze)*0.38*smoothstep(6.0,70.0,d),0.0,1.0);   // crest crisp, foot dissolves into the valley haze
	col=mix(col,haze_col.rgb,h);
	if(mercy_drawn_world>0.5){
		// v0.3 drawn world (style bible §4 backdrop): painted card, 3 hard value layers per hill
		// (crest light / body / valley-and-wood deep) with dry-brush edges, cypress silhouettes
		// #2f3f2a, and atmospheric blue toward the horizon (#6f8a6a mid, #8fa0b8 far).
		vec3 atm=mix(vec3(0.435,0.541,0.416),vec3(0.561,0.627,0.722),smoothstep(0.1,0.6,haze));
		float aw=clamp(0.12+haze*0.9,0.0,0.85);
		vec3 v_lit=mix(lit_col.rgb*1.12,atm*1.08,aw);
		vec3 v_mid=mix(mix(shade_col.rgb,lit_col.rgb,0.6),atm*0.92,aw);
		vec3 v_deep=mix(mix(wood_col.rgb,shade_col.rgb,0.3),atm*0.74,aw);
		float wob=(fbm(vec2(s*0.12,d*0.08)+seed*3.0)-0.5)*0.9;
		float lvl=d+wob*6.0-(wood-0.5)*14.0*fields;     // woods push the shape into the deep layer
		float L1=step(lvl,3.0+3.0*noise(vec2(s*0.05,seed)));   // crest light
		float L3=step(26.0+8.0*noise(vec2(s*0.03,seed+2.0)),lvl);   // valley foot
		vec3 pc=mix(v_mid,v_lit,L1);
		pc=mix(pc,v_deep,clamp(L3+wood*0.85,0.0,1.0)*(1.0-L1));
		// cypress lines and avenues as flat dark silhouettes with a single light edge
		float cy=clamp(cyp+avenue,0.0,1.0)*fields;
		pc=mix(pc,mix(vec3(0.184,0.247,0.165),atm,aw*0.8),cy);
		// keep a little of the field patchwork as a broken value inside the body layer only
		pc=mix(pc,pc*(0.92+0.16*step(0.5,fract(bi*0.37+ci*0.61))),fields*(1.0-L1)*(1.0-L3)*0.6);
		col=mix(pc,haze_col.rgb,h*0.35);
	}
	}
	ALBEDO=col;
}
