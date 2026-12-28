shader_type spatial;
render_mode diffuse_burley,specular_disabled,shadows_disabled;
#include "ground.gdshaderinc"
instance uniform float still=0.;
instance uniform float scare=1.;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float t=TIME*(1.-still);
	float stalk=.5+.5*sin(.79*t);
	float walk=sin(10.*t)*cos(.79*t)*(1.-still);
	float jump=4.*scare*(1.-scare);
	int joint=int(COLOR.a*8.);
	if(joint==1){
		VERTEX.y+=.028*sin(2.61*t)-.055*stalk;
		VERTEX.x+=(VERTEX.z-.19)*.217*sin(1.69*t);
	}else if(joint==2 || joint==3){
		float pace=walk*(joint==2 ? 1. : -1.);
		VERTEX.z+=.094*pace;
		VERTEX.y+=max(0.,pace)*.05;
	}else if(joint==4){
		float along=max(.0,VERTEX.y-.23);
		VERTEX.x+=along*.41*sin(t*4.4-3.*along);
		VERTEX.y+=along*(.09*sin(2.1*t)-.31*stalk);
	}
	VERTEX.z+=1.02*stalk-.56*jump;
	VERTEX.y+=height_at((MODEL_MATRIX*vec4(VERTEX,1.)).xz)-p.y+.294*jump;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.88;
}
