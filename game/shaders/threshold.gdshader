shader_type spatial;
render_mode cull_disabled;
#include "ground.gdshaderinc"
varying vec3 wp;
void vertex(){
	float cold=smoothstep(.35,.91,omg_year.z);
	if(UV.y<-.1){
		VERTEX.y=-.36+(VERTEX.y+.36)*cold;
	}else{
		vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		VERTEX.y+=height_at(pos.xz)-pos.y+.026;
	}
	if(cold<.01 || distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz)>67.) VERTEX*=.0;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(UV.y<-.1){
		ALBEDO=mix(vec3(.32,.55,.72),vec3(.86,.95,1.),COLOR.r);
		ROUGHNESS=.12;
		SPECULAR=.91;
		EMISSION=vec3(.08,.14,.17)*COLOR.r*(1.-omg_night);
	}else{
		vec3 grain=texture(omg_noise,wp.xz*.87).rgb;
		float bank=abs(UV.x)+.28*(grain.r-.5)+.39*UV.y*UV.y;
		if(bank>.98 || grain.b+.65*omg_year.z<.81) discard;
		float snow=smoothstep(.68,.94,bank);
		ALBEDO=mix(vec3(.163,.088,.049)*(.43+grain.g),vec3(.57,.69,.79),snow);
		ROUGHNESS=mix(.39,.91,snow);
	}
}
