shader_type spatial;
#include "ground.gdshaderinc"
instance uniform float scare = 1.;
instance uniform float still = 0.;
instance uniform vec3 source;
varying vec3 plumage;
void vertex(){
	vec3 p = MODEL_MATRIX[3].xyz;
	float phase = INSTANCE_CUSTOM.x;
	float t = TIME*(1.-still)+phase*21.;
	float startled = clamp((scare-.22*phase)*1.48,0.,1.);
	float hop = 4.*startled*(1.-startled)*(1.-smoothstep(8.,23.,distance(p.xz,source.xz)));
	float stride = sin(t*1.14);
	float step_ = sin(t*11.)*abs(cos(t*1.14));
	int joint = int(COLOR.a*8.);
	if(joint==1){
		float nod = (1.-hop)*pow(max(0.,sin(t*3.1)),4.);
		float angle = -1.16*nod;
		mat2 tilt = mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)));
		vec2 neck = vec2(.395,.045);
		VERTEX.yz = neck+tilt*(VERTEX.yz-neck);
		NORMAL.yz = tilt*NORMAL.yz;
	} else if(joint==2){
		// Um den Ansatz drehen. Die Federn bleiben auch im höchsten Bogen am Körper.
		float flap = hop*(1.93+.63*sin(t*34.))*sign(VERTEX.x);
		mat2 turn = mat2(vec2(cos(flap),sin(flap)),vec2(-sin(flap),cos(flap)));
		vec2 shoulder = vec2(.173*sign(VERTEX.x),.455);
		VERTEX.xy = shoulder+turn*(VERTEX.xy-shoulder);
		NORMAL.xy = turn*NORMAL.xy;
	} else if(joint==3){
		VERTEX.z += step_*.107*sign(VERTEX.x);
		VERTEX.y += max(0.,step_*sign(VERTEX.x))*.075;
	}
	VERTEX.y += hop*(.89+phase*.49)+abs(step_)*.034;
	VERTEX.z += stride*.54;
	vec2 here = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y += (height_at(here)-p.y)/length(MODEL_MATRIX[1].xyz);
	plumage = COLOR.rgb;
	if(COLOR.g>.7 && COLOR.b<.9){
		if(INSTANCE_CUSTOM.y>.5) plumage *= vec3(.79,.34,.14);
		if(INSTANCE_CUSTOM.y>1.5) plumage *= vec3(.15,.16,.32);
	}
}
void fragment(){
	ALBEDO = plumage;
	ROUGHNESS = .78;
}
