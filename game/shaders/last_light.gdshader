shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float time;
uniform float size;
uniform vec3 glow : source_color;
varying float energy;
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float t=clamp((time-1.6-seed.y*2.9)/3.7,0.,1.);
	float a=seed.x*6.283+sin(t*3.4+seed.y*8.)*.61;
	float r=(.32+1.23*seed.z)*(1.-.54*t);
	vec3 at=vec3(cos(a)*r,.47+t*(2.9+seed.w*2.74),sin(a)*r-.44)*size;
	energy=smoothstep(.0,.32,t)*(1.-smoothstep(.59,1.,t));
	vec4 p=VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz+at,1.);
	p.xy+=VERTEX.xy*(.12+seed.w*.31)*size;
	POSITION=PROJECTION_MATRIX*p;
}
void fragment(){
	float d=length(UV-.5);
	ALBEDO=glow*(.71*exp(-9.*d)+4.2*(1.-smoothstep(.015,.092,d)));
	ALPHA=energy;
}
