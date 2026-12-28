shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled;
uniform bool completed;
void fragment(){
	vec2 p=UV-.5;
	float r=length(p);
	float fan=.72+.28*cos(atan(p.y,p.x)*8.);
	ALBEDO=completed?vec3(1.,.51,.086):vec3(.17,.58,1.);
	ALPHA=.64*fan*(1.-smoothstep(.0,.49,r));
}
