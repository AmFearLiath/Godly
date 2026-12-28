shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D motion : filter_linear, repeat_disable;
uniform int breed = 0;
uniform float span = 1.;
varying vec3 coat;
varying vec3 rest;
varying flat float skin;
varying flat float type_id;

// 32 Intervalle pro Zyklus, drei Spalten pro Gelenk. Nur an den weichen
// Übergängen benötigt die Haut eine zweite Pose.
mat4 joint(float j,float frame,vec2 size){
	vec2 at = (vec2(round(j*255.)*3.,frame)+.5)*size;
	return transpose(mat4(textureLod(motion,at,0.),
		textureLod(motion,at+vec2(size.x,0.),0.),
		textureLod(motion,at+vec2(size.x*2.,0.),0.),vec4(0.,0.,0.,1.)));
}
void vertex(){
	vec2 px = 1./vec2(textureSize(motion,0));
	float phase=fract(INSTANCE_CUSTOM.y+TIME*INSTANCE_CUSTOM.z);
	float frame=INSTANCE_CUSTOM.x*33.+phase*32.;
	mat4 a=joint(CUSTOM0.x,frame,px);
	if(CUSTOM0.z>.001) a=a*(1.-CUSTOM0.z)+joint(CUSTOM0.y,frame,px)*CUSTOM0.z;
	rest = VERTEX/span;
	type_id = mod(float(INSTANCE_ID),3.);
	skin = CUSTOM0.w;
	VERTEX = (a*vec4(VERTEX,1.)).xyz;
	NORMAL = normalize(mat3(a)*NORMAL);
	coat = COLOR.rgb*INSTANCE_CUSTOM.w;
}
void fragment(){
	ALBEDO=coat;
	float fleece=.0;
	if(skin>.5){
		vec3 p=rest;
		vec3 cream=vec3(.82,.698,.509);
		vec3 dark=type_id<.5?vec3(.084,.036,.023):type_id<1.5?vec3(.314,.073,.023):vec3(.034,.026,.031);
		float pattern=sin(p.z*10.+2.8*p.y+type_id)+.87*cos(p.x*11.+p.y*9.)+.36*sin(p.y*18.-p.z*16.)+.135*cos(46.*p.z+sin(51.*p.y));
		if(breed==1){
			float flank = smoothstep(-.065,.017,pattern)-smoothstep(.59,.91,-p.z)*(1.-smoothstep(.039,.063,abs(p.x)));
			ALBEDO=mix(cream,dark,clamp(flank,0.,1.)*smoothstep(.186,.365,p.y));
		}else if(breed==2){
			vec3 fibre=type_id<.5?cream:type_id<1.5?vec3(.486,.323,.192):vec3(.181,.133,.107);
			vec3 t=p*vec3(48.,54.,55.);
			fleece=sin(t.y+sin(t.z)+t.x)*cos(t.z+.83*sin(t.x-t.y))*.57+.45*sin(t.x+t.z+.5*t.y);
			float w=smoothstep(.363,.53,p.y)*(1.-smoothstep(.595,.674,-p.z-.14*p.y));
			ALBEDO=mix(dark,fibre*(.85+.22*fleece),w);
			if(w>.25){
				vec3 slope = dFdx(VERTEX)*dFdx(fleece)+dFdy(VERTEX)*dFdy(fleece);
				NORMAL=normalize(NORMAL-clamp(slope*23.,vec3(-.25),vec3(.25)));
			}
		}else{
			vec3 ginger = type_id<.5?vec3(.617,.234,.059):type_id<1.5?vec3(.273,.135,.071):vec3(.34,.32,.294);
			float stripes = breed==4?smoothstep(.43,.64,sin(39.*p.z+cos(p.y*12.))):smoothstep(.27,.58,pattern);
			ALBEDO=mix(ginger,dark,stripes*.73*smoothstep(.56,.85,p.y));
			ALBEDO=mix(ALBEDO,cream,1.-smoothstep(.25,.36,p.y));
		}
	}
	ROUGHNESS=.94;
}
