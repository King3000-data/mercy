shader_type spatial;
// Round 3 character ink: inverted hull drawn as a next pass on the figure's large surfaces.
render_mode unshaded,cull_front,shadows_disabled,fog_disabled;
uniform float width = 0.004;
uniform vec4 ink : source_color = vec4(0.018,0.012,0.025,1.0);
void vertex(){VERTEX+=NORMAL*width;}
void fragment(){ALBEDO=ink.rgb;}
