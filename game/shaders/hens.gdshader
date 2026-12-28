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
	float stride = sin(t*1.14)*(1.-still);
	float scratch=(1.-still)*(1.-hop)*smoothstep(.72,.93,sin(2.4*t));
	float step_ = (1.-still)*sin(t*11.)*abs(cos(t*1.14));
	int joint = int(COLOR.a*8.);
	if(joint==1){
		float nod = (1.-still)*(1.-hop)*pow(max(0.,sin(t*3.1)),4.);
		float angle = -1.42*nod;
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
		if(VERTEX.x>.0){
			VERTEX.z+=.133*scratch*cos(t*24.);
			VERTEX.y+=.084*scratch*max(.0,sin(t*24.));
		}
		VERTEX.z += step_*.072*sign(VERTEX.x);
		VERTEX.y += max(0.,step_*sign(VERTEX.x))*.075;
	}
	VERTEX.y += hop*(.89+phase*.49)+abs(step_)*.034;
	VERTEX.z += stride*.84;
	vec2 away=p.xz-source.xz;
	if(hop>.0) VERTEX.xz+=(inverse(mat3(MODEL_MATRIX))*vec3(away.x,0.,away.y)).xz*(hop*1.41/max(length(away),.1));
	vec2 here = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y += (height_at(here)-p.y)/length(MODEL_MATRIX[1].xyz);
	plumage = COLOR.rgb;
	if(COLOR.g>.66 && COLOR.b<.75){
		float feather = .5+.5*cos(VERTEX.y*87.+VERTEX.z*43.);
		plumage *= (.74+.26*feather)*(.69+.31*smoothstep(.15,.55,VERTEX.y));
		if(INSTANCE_CUSTOM.y>.5) plumage *= vec3(.79,.34,.14);
		if(INSTANCE_CUSTOM.y>1.5) plumage = mix(vec3(.021,.033,.052),vec3(.132,.157,.16),feather);
	}
}
void fragment(){
	ALBEDO = plumage;
	ROUGHNESS = .78;
}
