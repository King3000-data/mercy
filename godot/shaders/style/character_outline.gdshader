shader_type spatial;
render_mode unshaded,cull_front,shadows_disabled;
void vertex(){VERTEX+=NORMAL*0.004;}
void fragment(){ALBEDO=vec3(0.018,0.012,0.025);}
