shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
uniform float promise = 0.;
uniform float clock = 0.;
varying float seed;
varying float growth;
varying float lift;
void vertex(){
	seed=fract(float(INSTANCE_ID)*.618034);
	growth=smoothstep(.04+seed*.49,.48+seed*.49,abs(promise));
	lift=fract(seed*7.333+clock*(.23+seed*.14));
	vec3 p=MODEL_MATRIX[3].xyz;
	p.y=height_at(p.xz)+.58;
	if(promise<.0){
		p.y+=lift*(3.+11.*seed);
		p.xz+=vec2(lift*4.,sin(lift*4.25+seed*9.)*.72);
		growth*=smoothstep(.0,.11,lift)*(1.-smoothstep(.7,1.,lift));
	} else {
		p.y+=.127*sin(clock*2.+seed*6.);
		growth*=smoothstep(.4,1.58,p.y);
	}
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(p,1.));
	VERTEX.xy*=growth*(.62+seed*.75);
}
void fragment(){
	vec2 q=UV-.5;
	float r=length(q);
	if(promise>.0){
		float petal=.308+.109*cos(5.*atan(q.y,q.x)+seed*12.);
		ALPHA=1.-smoothstep(petal-.038,petal+.013,r);
		ALBEDO=mix(vec3(1.,.51,.031),mix(vec3(1.37,.22,.59),vec3(1.24,1.07,.75),seed),smoothstep(.066,.145,r));
	} else {
		ALBEDO=mix(vec3(2.5,.57,.047),vec3(.118,.063,.071),smoothstep(.18,.71,lift));
		ALPHA=1.-smoothstep(.084,.284,r);
	}
}
