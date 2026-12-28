shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
varying vec3 tint;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	VERTEX.x+=sin(TIME*1.61+p.x+VERTEX.y)*.038*max(.0,-VERTEX.y);
	tint=COLOR.rgb;
	if(tint.g>tint.r){
		tint=mix(tint,vec3(.69,.175,.018),omg_year.y);
		tint=mix(tint,vec3(.48,.61,.72),omg_year.z);
	}
}
void fragment(){
	vec2 edge=abs(SCREEN_UV*2.-1.);
	float dist=-VERTEX.z;
	ALBEDO=tint;
	ALPHA=smoothstep(.72,.96,max(edge.x,edge.y))*smoothstep(.59,1.8,dist)*(1.-smoothstep(6.,9.,dist));
}
