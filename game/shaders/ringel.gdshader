shader_type spatial;
// In der Ruhelage gezeichnete Maske, Mundwinkel, Hornranken und Lederhaut.
uniform int mode = 0;
uniform sampler2D skin_n : filter_linear_mipmap,repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap,repeat_enable;
instance uniform vec4 spell : instance_index(9) = vec4(0.);
varying vec3 rp;

void vertex() {
	rp = CUSTOM0.xyz;
}

void fragment() {
	float x = abs(rp.x), y = rp.y, z = rp.z;
	vec2 uv = rp.xy + vec2(.43,.32)*z;
	vec3 pores = texture(skin_n,uv*4.2).rgb;
	float tone = texture(noise_tex,uv*1.6).g;
	float grain = .72+.39*pores.b+.21*tone;
	ROUGHNESS = .59;
	if(mode==1) {
		float mask = length(vec2((x-.161)*4.8,(y-2.449-.13*(x-.161))*6.34));
		float blue = 1.-smoothstep(.91,1.46,mask+.26*(tone-.5));
		blue *= smoothstep(1.09,1.207,-z)*(1.-smoothstep(1.295,1.393,-z));
		vec3 skin = mix(vec3(.44,.108,.073),vec3(.84,.403,.224),smoothstep(.98,1.38,-z));
		float nose = smoothstep(1.365,1.44,-z)*smoothstep(2.242,2.299,y);
		skin = mix(skin,vec3(.52,.111,.065),nose);
		skin *= .18+.82*smoothstep(.011,.026,length(vec3(x-.059,y-2.302,z+1.462)));
		float lip = y-2.139-.064*pow(min(1.,x/.234),1.89)-.112*rp.x;
		float slit = (1.-smoothstep(.009,.024,abs(lip)+smoothstep(.137,.25,x)*.009))*(1.-smoothstep(.18,.245,x))*smoothstep(1.19,1.27,-z);
		skin = mix(skin,vec3(.079,.024,.021),slit);
		vec3 ink = mix(vec3(.01,.012,.055),vec3(.046,.129,.309),smoothstep(.57,1.24,mask));
		ALBEDO = mix(skin,ink,blue)*grain;
		ROUGHNESS = .56-.19*nose;
		EMISSION = spell.rgb*spell.w*slit;
	} else if (COLOR.r>.5) {
		float h = y-2.66;
		float a = atan(z+1.069-.86*max(0.,h-.36),x-.16-.241*h);
		float scroll = sin(39.*h+1.82*sin(a+h*13.));
		float band = (smoothstep(.65,.87,scroll)+.65*(1.-smoothstep(.04,.21,abs(scroll-.31))))*(1.-smoothstep(.403,.572,h));
		ALBEDO = mix(vec3(.023,.013,.024),vec3(.95,.48,.073),band)*grain;
		METALLIC = band*.71;
		ROUGHNESS = .32;
	} else {
		ALBEDO = mix(vec3(.043,.021,.022),vec3(.129,.058,.031),tone)*grain;
		EMISSION = spell.rgb*spell.w;
	}
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*MODEL_MATRIX*vec4(pores.rg*2.-1.,0.,0.)).xyz*.087);
}
