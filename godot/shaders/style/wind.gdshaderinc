// Round 3 shared wind (set every frame by AmbientLife from the weather state):
// mercy_wind = (dir.x, dir.z, strength 0..1, gust front speed m/s). Gust fronts travel across the
// scene along the wind direction, so neighbouring trees/grass/cloth move in a rolling wave.
global uniform vec4 mercy_wind;
global uniform float mercy_wet;
global uniform float mercy_debug;   // QA only: 1 = paint each painted_core family a flat key colour
float _wh(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float _wn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(_wh(i),_wh(i+vec2(1,0)),f.x),mix(_wh(i+vec2(0,1)),_wh(i+vec2(1,1)),f.x),f.y);}
// 0..~1.6 gust amount at a world position (travelling fronts + slow breathing)
float mercy_gust(vec3 wp, float t){
	vec2 dir=normalize(mercy_wind.xy+vec2(1e-4));
	float along=dot(wp.xz,dir);
	float front=_wn(vec2(along*0.035-t*mercy_wind.w*0.035, dot(wp.xz,vec2(-dir.y,dir.x))*0.02));
	float breathe=0.75+0.25*sin(t*0.37);
	return mercy_wind.z*(0.35+1.25*front*front)*breathe;
}
vec3 mercy_wind_dir3(){ vec2 d=normalize(mercy_wind.xy+vec2(1e-4)); return vec3(d.x,0.0,d.y); }
