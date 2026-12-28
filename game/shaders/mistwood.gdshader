shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "ground.gdshaderinc"
uniform sampler2D oak:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grain_n:repeat_enable,filter_linear_mipmap;
uniform int house=0;
varying vec3 world;
varying vec3 wear;
varying vec3 dye;
varying float ao;
varying float up;
varying flat int kind;

uniform float vision=0.;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	kind=int(COLOR.a*8.);
	ao=clamp((fract(COLOR.a*8.)-.12)/.76,.18,1.);
	dye=COLOR.rgb;
	up=(MODEL_NORMAL_MATRIX*NORMAL).y;
	wear=INSTANCE_CUSTOM.xyz;
}
void fragment(){
	vec3 moss=texture(omg_noise,world.xz*.18+world.y*.069).rgb;
	vec3 grain=texture(omg_noise,vec2(world.x+world.z,world.y)*.86).rgb;
	vec3 c=dye;
	vec3 glow=vec3(0.);
	float shine=.0;
	float gloss=.83;
	if(kind==0){
		vec3 bark=texture(oak,UV*vec2(.82,.66)).rgb;
		c*=.55+vec3(2.6,3.8,4.4)*bark;
		c*=.73+.39*moss.g;
		NORMAL_MAP=vec3(texture(grain_n,UV).rg,1.);
		NORMAL_MAP_DEPTH=.51;
	} else if(kind==1 || kind==2) {
		c*=.63+texture(stone,UV*.82).r*1.35;
		float wet=smoothstep(.48,.685,moss.g*.72+grain.b*.28);
		vec3 patina=vec3(.118,.219,.039)*(.39+1.24*grain.g);
		if(house>0){
			// Lichtkante der überlappenden Schindeln, Blüten auf den Moospolstern.
			shine=kind==1?.29:.12;
			gloss=.47;
			float blossom=smoothstep(.745,.841,grain.b);
			patina=mix(vec3(.096,.357,.22),vec3(1.,.51,.64),blossom);
			c+=vec3(.12,.19,.27)*(1.-up)*moss.r;
		}else if(house<0){
			patina=vec3(.185,.021,.027)*grain.r;
			glow=vec3(.62,.07,.004)*smoothstep(.77,.85,grain.r)*wet;
		}
		c=mix(c,patina,wet*(kind==1?.96:.58));
		gloss-=.27*omg_center.w;
	} else if(kind==3) {
		c*=.56+.83*grain.r;
		glow=dye*(.37+omg_night*1.62)*(.67+.48*moss.b);
		gloss=.24;
	} else {
		shine=.64;
		gloss=.36;
	}
	float snow=omg_year.z*smoothstep(.26,.64,up+grain.b*.26);
	c=mix(c,vec3(.82,.9,1.),snow);
	float ash=smoothstep(.05,.87,wear.x);
	if(abs(vision)>.002){
		vec3 wash=vision>.0 ? vec3(.61,.8,.847) : vec3(.123,.025,.039);
		c=mix(c,wash*(.53+c*.91),abs(vision)*.76);
	}
	ALBEDO=c*(.83+.28*wear.z)*cloud_shade(world.xz)*(1.-ash*.89);
	EMISSION=glow*(1.-ash)+vec3(1.,.51,.19)*wear.y;
	AO=ao;
	AO_LIGHT_AFFECT=.52;
	METALLIC=shine;
	ROUGHNESS=gloss;
}
