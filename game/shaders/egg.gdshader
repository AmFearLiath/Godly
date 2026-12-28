shader_type spatial;
render_mode cull_disabled;
uniform bool ring = false;
uniform float warmth = 0.;
varying vec3 p;

float grain(vec2 x) {
	return fract(sin(dot(x,vec2(12.991,78.24)))*3234.12);
}
void vertex(){
	p = (VERTEX-vec3(0.,.8,0.))/vec3(.6,.8,.6);
}
void fragment(){
	vec3 q = normalize(p);
	float a = atan(q.z,q.x+.00001);
	float h = q.y;
	float u = a/6.2831853;
	float glow = 0.;
	vec3 ink = vec3(.067,.029,.019);
	vec3 cream = vec3(.88,.659,.394);
	if (ring) {
		float curl = fract(u + h*2.35 + sin(a*3.+h*4.)*.041);
		float edge = abs(curl-.5);
		vec3 band = mix(vec3(.701,.152,.025),vec3(.26,.044,.013),smoothstep(.07,.22,edge));
		ALBEDO = mix(cream,band,1.-smoothstep(.195,.204,edge));
		ALBEDO = mix(ALBEDO,ink,1.-smoothstep(.018,.031,abs(edge-.293)));
		ALBEDO = mix(ALBEDO,vec3(1.,.616,.121),1.-smoothstep(.022,.048,edge));
		ROUGHNESS = .268;
	} else {
		vec2 spot = vec2(u*16.,h*6.)+vec2(.4*sin(h*12.),.23*cos(a*7.));
		vec2 d = fract(spot)-.5;
		float n = grain(floor(spot));
		float speck = 1.-smoothstep(.164*n,.24*n+.079,length(d));
		ALBEDO = mix(mix(cream,vec3(.551,.286,.116),smoothstep(.42,.89,abs(h))),ink,speck);
		ALBEDO *= .72+.28*grain(floor(vec2(u*631.,h*133.)));
		ROUGHNESS = .86;
	}
	if (warmth>.66) {
		float breakage = smoothstep(.66,1.,warmth);
		float line = .21*abs(fract(u*11.)-.5)+.100*abs(fract(u*25.)-.5)+.091*sin(a*4.);
		float split = abs(h-line-.16);
		float slash = abs(fract(7.*u+.138*sin(h*19.)+.094*sin(h*39.))-.5);
		slash += max(0.,abs(h-.26)-breakage*(.34+.31*cos(a*3.)));
		float r = min(slash*.57,split);
		float cut = (1.-smoothstep(.012,.036,r))*smoothstep(.0,.194,breakage-abs(sin(a*1.5))*.75);
		ALBEDO = mix(ALBEDO,ink,cut);
		glow = cut*(1.-smoothstep(.003,.019,r))*breakage*breakage;
	}
	EMISSION = vec3(3.6,.884,.106)*glow;
}
