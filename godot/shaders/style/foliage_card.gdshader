shader_type spatial;
// Round 3 painted foliage clumps (BC method, original shapes): every leaf mass is a camera-facing
// card whose silhouette is cut procedurally in the fragment shader -- lobed outline, jagged leaf
// teeth, painted holes -- shaded in 2-3 flat value bands with crisp edges and a thin ink edge.
// Opaque pass with discard (no sorting, depth prepass + shadows keep the cut-out shape).
// Per-card data: CUSTOM0 = card centre (mesh space) + seed, UV = corner (-1..1),
// UV2 = half size (m), COLOR.r = depth shade (inner clumps darker), COLOR.g = shape stretch,
// NORMAL = clump direction from the crown centre (gives the crown its volume).
render_mode cull_disabled, specular_disabled;

uniform vec4 leaf : source_color = vec4(0.20, 0.28, 0.16, 1.0);      // mid value
uniform vec4 leaf_lit : source_color = vec4(0.42, 0.48, 0.26, 1.0);  // lit top band albedo
uniform vec4 leaf_dark : source_color = vec4(0.05, 0.08, 0.06, 1.0); // underside / ink / gaps
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.52, 0.62, 1.0);
uniform float teeth = 18.0;      // leaf teeth around the outline
uniform float jag = 0.08;        // tooth depth
uniform float holes = 0.25;      // painted negative space inside the clump
uniform float wind = 0.4;
uniform float silhouette = 0.0;  // 1 = foreground dark silhouette (flat, ink-black-green)
uniform float edge_fade = 0.0;   // >0: dissolve while crossing the middle of the frame
// v0.3 drawn world: the style-bible foliage quad (base / light / deep) for this species; alpha 0 = keep leaf*
uniform vec4 bible_base : source_color = vec4(0.0);
uniform vec4 bible_light : source_color = vec4(0.0);
uniform vec4 bible_deep : source_color = vec4(0.0);

#include "res://shaders/style/wind.gdshaderinc"
global uniform float mercy_drawn_world;
global uniform vec4 mercy_shadow_tint;
varying float seed;
varying float shade_k;
varying vec3 crown_n;

float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}

void vertex(){
	vec3 c=CUSTOM0.xyz;
	seed=CUSTOM0.w;
	shade_k=COLOR.r;
	vec2 corner=UV;
	vec2 hs=UV2;
	float sc=length(MODEL_MATRIX[0].xyz);
	vec3 wc=(MODEL_MATRIX*vec4(c,1.0)).xyz;
	// per-clump wind: whole clump sways (higher clumps more), no vertex swimming inside it
	float h=clamp(c.y*0.22,0.0,2.0);
	vec3 base=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
	float g=mercy_gust(base,TIME)*wind*2.5;
	vec3 wd=mercy_wind_dir3();
	// whole tree leans with the gust (same law as the bark in painted_core: 0.05*g*h^1.5)
	wc+=wd*0.09*g*pow(h,1.5)*sc;
	// each clump flutters on its own phase, more in strong gusts (Round 3: amplitude raised so
	// the motion reads between 0.25 s frames)
	float fl=sin(TIME*(1.9+seed*1.4)+seed*31.0)*(0.09+0.14*g)*h*sc;
	wc+=wd*fl+vec3(0.0,1.0,0.0)*fl*0.4;
	// camera-facing in yaw only (keeps clumps upright under the near-zero-tilt lens)
	vec3 right=normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	float rot=(seed-0.5)*0.5+sin(TIME*(1.6+seed)+seed*17.0)*(0.05+0.06*g);
	vec2 cr=vec2(corner.x*cos(rot)-corner.y*sin(rot),corner.x*sin(rot)+corner.y*cos(rot));
	vec3 wv=wc+(right*cr.x*hs.x+vec3(0.0,1.0,0.0)*cr.y*hs.y)*sc;
	// nudge toward the viewer by depth order so overlapping clumps never z-fight
	vec3 to_cam=normalize(INV_VIEW_MATRIX[3].xyz-wc);
	wv+=to_cam*seed*0.06*sc;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(wv,1.0)).xyz;
	crown_n=normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
}

void fragment(){
	vec2 p=UV;
	float s=seed*61.7;
	float r=length(p);
	vec2 dir=p/max(r,1e-4);
	float a=atan(p.y,p.x);
	// lobed clump outline: a few big bulges, a flatter underside like a painted leaf mass
	float R=0.74+0.10*sin(a*3.0+s)+0.06*sin(a*5.0+s*1.7)+0.04*sin(a*2.0+s*2.3);
	R*=1.0-0.14*smoothstep(-0.2,-1.0,dir.y);
	// leaf teeth (periodic, no seam): irregular saw along the rim
	float tw=noise(dir*2.5+s);
	float t=fract(a/6.2831853*teeth+tw*0.8);
	R+=jag*(abs(t-0.5)*2.0-0.5)*(0.6+0.8*noise(dir*4.0+s*0.3));
	R+=(noise(p*5.5+s)-0.5)*0.12;
	if(r>R)discard;
	// painted negative space: a few holes cut through the clump (not at the centre)
	float hn=noise(p*3.2+vec2(s*1.3,s*0.7));
	if(holes>0.0 && hn>1.0-holes*0.5 && r>0.26 && r<R-0.1)discard;
	if(edge_fade>0.0){
		float x=abs(SCREEN_UV.x-0.5);
		float keep=smoothstep(0.36,0.47,x); // match narrow foreground trunk framing
		if(keep<hash(floor(FRAGCOORD.xy*0.5))*edge_fade)discard;
	}
	// volume: pseudo-sphere normal per clump, blended with the crown direction, broken by leaves
	vec3 n=normalize(vec3(p*0.9,0.55));
	vec2 lp=p*4.0+vec2(s);
	n.xy+=(vec2(noise(lp),noise(lp+7.1))-0.5)*0.9;
	n=normalize(mix(normalize(n),crown_n,0.45));
	NORMAL=n;
	// albedo carries the painted bands (BC: lit top / mid / dark underside, crisp edges) from a
	// fixed painterly light from above; the scene's key light only modulates it in light()
	float pb=dot(n,normalize(vec3(0.25,0.9,0.35)))+(noise(lp*0.7)-0.5)*0.35+(shade_k-0.6)*0.6;
	float b_mid=smoothstep(0.05,0.10,pb);
	float b_lit=smoothstep(0.52,0.57,pb);
	vec3 col=mix(leaf_dark.rgb,leaf.rgb,b_mid);
	col=mix(col,leaf_lit.rgb,b_lit);
	col*=mix(0.5,1.12,shade_k);
	// per-clump hue drift so neighbouring masses never share one flat green
	col*=vec3(1.0+(hash(vec2(s,1.0))-0.5)*0.22,1.0+(hash(vec2(s,2.0))-0.5)*0.12,1.0);
	float gap=smoothstep(0.70,0.74,hn);
	col=mix(col,leaf_dark.rgb,gap*0.85);
	float edge=R-r;
	float ink=1.0-smoothstep(fwidth(r)*1.0,fwidth(r)*2.2,edge);
	if(mercy_drawn_world>0.5 && silhouette<0.5){
		// v0.3 drawn world (style bible §2.8/§4/§6): plants are painted shapes, not outlined cards.
		// Ink only the leaf-mass UNDERSIDES (lower rim of each clump, thick at the bottom, gone by
		// the sides); a 4-tone hard-shape ramp (light / base / shadow / deep) with dry-brush edges.
		float under=smoothstep(0.05,-0.55,dir.y);
		ink*=under;
		float wob=(noise(lp*1.9+s)-0.5)*0.12;
		float b_sh=step(0.12+wob,pb);
		float b_base=step(0.34+wob,pb);
		float b_l=step(0.6+wob,pb);
		vec3 deep=bible_base.a>0.5?bible_deep.rgb:leaf_dark.rgb;
		vec3 bmid=bible_base.a>0.5?bible_base.rgb:leaf.rgb;
		vec3 blit=bible_base.a>0.5?bible_light.rgb:leaf_lit.rgb;
		vec3 shc=mix(deep,bmid,0.55);
		col=mix(deep,shc,b_sh);
		col=mix(col,bmid,b_base);
		col=mix(col,blit,b_l);
		col*=mix(0.72,1.06,shade_k);
		col*=vec3(1.0+(hash(vec2(s,1.0))-0.5)*0.16,1.0+(hash(vec2(s,2.0))-0.5)*0.08,1.0);
		col=mix(col,deep,gap*0.6);
		// leaf-mass underside band: a darker shape tucked under every clump before the ink
		col=mix(col,deep,smoothstep(-0.25,-0.6,p.y)*step(0.0,pb+0.2-wob)*0.5);
	}
	col=mix(col,leaf_dark.rgb*0.6,ink*0.9);
	if(silhouette>0.5){
		col=leaf_dark.rgb*(0.9+0.2*noise(lp));
	} else {
		// sky/bounce floor so backlit crowns keep their painted bands instead of going black
		EMISSION=col*vec3(0.42,0.40,0.44)*(0.45+0.55*b_mid)+leaf_lit.rgb*vec3(1.0,0.75,0.45)*b_lit*0.22;
	}
	ALBEDO=col;
	ROUGHNESS=1.0;
}

void light(){
	// key light modulates the painted bands: lit side warm, the rest stays readable
	float nd=dot(NORMAL,LIGHT);
	float att=smoothstep(0.3,0.6,ATTENUATION);
	float lit=smoothstep(0.0,0.08,nd)*att;
	float band=0.35+0.65*lit;
	if(silhouette>0.5)band*=0.2;
	vec3 tint=mix(shadow_tint.rgb,vec3(1.0),lit);
	if(mercy_drawn_world>0.5){
		// bible §6: foliage shadow takes the area's colour-script hue (shadow_hue 0.7), never grey
		tint=mix(mix(shadow_tint.rgb,mercy_shadow_tint.rgb*2.2,0.7),vec3(1.0),lit);
	}
	// TOWN-V06: the 0.35 band floor ran for omnis outside their range too (square cluster tiles)
	DIFFUSE_LIGHT+=tint*band*LIGHT_COLOR/3.14159*(LIGHT_IS_DIRECTIONAL?1.0:clamp(ATTENUATION*2.0,0.0,1.0));
}
