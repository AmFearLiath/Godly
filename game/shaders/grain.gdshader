shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
#include "ground.gdshaderinc"
uniform bool calm;
uniform vec4 water = vec4(0.);
instance uniform float ripe = .0;
instance uniform float cut = .0;
varying vec3 straw;
varying float height;
varying float skin;
varying vec3 pos;

void vertex(){
	vec2 center = MODEL_MATRIX[3].xz;
	vec4 parcel = textureLod(omg_cover,map_uv(center),0.);
	float rnd = INSTANCE_CUSTOM.r;
	float kind = INSTANCE_CUSTOM.g;
	float part = COLOR.g;
	skin = step(.5,kind);
	pos = VERTEX;
	float crop = smoothstep(.38,.86,parcel.b)*(1.-parcel.a);
	float wake = 0.;
	if(water.z>.01){
		float d = distance(center,water.xy)/water.z;
		wake = smoothstep(.0,.11,water.w-.17*d)*(1.-smoothstep(.47,1.,water.w))*(1.-smoothstep(.76,1.,d));
	}
	// Jeder Schnitt geht reihenweise durch das Beet, unabhängig von der Detailstufe.
	float k = cut>INSTANCE_CUSTOM.b ? 0. : clamp(ripe*(.91+.18*rnd),0.,1.);
	float grow = (.84+.28*rnd)*(1.-.72*omg_year.z)*crop;
	if(!calm) grow *= 1.+.23*wake;
	height = VERTEX.y;
	float wind = calm?0.:sin(dot(center,vec2(.73,.41))-TIME*1.41)*(.045+.089*omg_wind);
	vec3 leaf;
	if(kind<.5){
		// Nach dem Schnitt bleiben kurze strohfarbene Halme in den Furchen.
		grow *= .12+.92*k;
		VERTEX.xz *= min(1.,.51+grow*2.);
		float ear = smoothstep(.28,.64,k);
		if(part>.8){
			VERTEX.xz = mix(vec2(.076,0.),VERTEX.xz,ear);
			VERTEX.y = mix(1.,height,ear);
		}
		VERTEX.xz += vec2(.85,.38)*(wind+.058)*grow*height*height;
		leaf = mix(vec3(.29,.145,.041),vec3(.083,.247,.028),smoothstep(.0,.18,k));
		leaf = mix(leaf,vec3(.568,.304,.027),smoothstep(.59,.93,k));
		vec3 grain = mix(vec3(.424,.568,.091),vec3(.97,.551,.078),smoothstep(.57,.84,k));
		leaf = mix(leaf,grain,part)*(.46+.62*height);
	} else {
		bool squash = kind>1.5;
		float fruit = smoothstep(.18,.93,k);
		leaf = mix(vec3(.026,.096,.014),squash?vec3(.148,.301,.014):vec3(.087,.38,.093),k);
		if(part>.1){
			vec3 head = squash?mix(vec3(.28,.316,.025),vec3(.783,.108,.003),smoothstep(.47,.91,k)):mix(vec3(.071,.23,.053),vec3(.312,.549,.142),fruit);
			leaf = part>.8?head:vec3(.177,.116,.024);
			grow *= fruit;
		} else {
			grow *= smoothstep(.0,.17,k)*(.47+.57*k);
			VERTEX.y += wind*length(VERTEX.xz)*.4;
		}
		VERTEX.xz *= grow;
		leaf *= COLOR.r*(.31+.91*height);
	}
	VERTEX.y = height_at(center)-MODEL_MATRIX[3].y-.019+grow*VERTEX.y;
	if(grow<.01) VERTEX = vec3(0.);
	leaf = mix(leaf,vec3(.18,.63,.117),wake*(part>.8?.18:.65));
	straw = mix(leaf,vec3(.58,.65,.71),omg_year.z)*(.71+.51*rnd)*cloud_shade(center);
}
void fragment(){
	ALBEDO = straw;
	if (skin>.5) {
		float mottling = texture(omg_noise,pos.xz*.87+pos.y*.43).r;
		ALBEDO *= .72+.56*mottling;
	}
	BACKLIGHT = (.29-.218*skin)*straw;
	ROUGHNESS = .92;
	AO = min(1.,.61+.56*height);
	NORMAL = normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz+NORMAL*(.18+1.11*skin));
}
