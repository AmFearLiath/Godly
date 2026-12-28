shader_type spatial;
// Unterwolle aus Schalen. Schale 0 ist die Haut, die übrigen heben sich entlang Normale und
// Strichrichtung (TANGENT) ab. Haare kommen aus einer 3D-Textur in Ruhelage, dadurch braucht der
// Körper keine UV-Karte und Genformen verzerren das Fell nicht. Lange Strähnen: strand.gdshader.
render_mode cull_back, diffuse_burley, specular_disabled;
#include "coat.gdshaderinc"
uniform sampler3D hair : filter_linear_mipmap, repeat_enable;
uniform float shell = 0.0;
varying vec3 rp; varying float len; varying vec4 zone; varying vec4 comb;
void vertex() {
	rp = CUSTOM0.xyz; zone = CUSTOM1; comb = CUSTOM2; len = CUSTOM0.w * gene.x * (1.0 - 0.45 * state.y);
	if (shell > 0.0) {
		float s = shell; vec3 t = normalize(TANGENT);
		float sway = textureLod(noise_tex, rp.xz * 0.35 + vec2(TIME * 0.07, TIME * 0.05), 0.0).r - 0.5;
		float lay = 1.05 + 0.4 * state.y - 0.45 * zone.w; vec3 h = NORMAL * s * (0.92 - 0.45 * s) + t * mix(s, s * s, 0.55) * (lay + sway * 0.35) + vec3(sway, 0.0, sway) * s * s * 0.25;
		h += mane(rp)*s*s*.92;
		VERTEX += h * len*(1.-.6*brushed(rp));
	}
}
void fragment() {
	if(shell>.0 && len<.006) discard;
	vec4 c1 = texture(hair, rp * 1.25 + 0.21, -1.0); vec3 o1 = (c1.rgb - 0.5) * 2.0 / 13.0 / 1.25; float s = shell;
	vec3 q = rp + o1 * s * 0.55; vec4 c2 = texture(hair, q * 5.6, -1.6);
	vec4 nz = texture(noise_tex, rp.zy * 0.23 + rp.x * 0.11); float tuft = length((c1.rgb - 0.5) * 2.0);
	float reach = mix(0.54, 1.05, c2.a) * mix(1.0, 0.70, smoothstep(0.2, 0.9, tuft) * step(0.12, len)) * mix(0.85, 1.05, nz.g);
	if(s>.0){
		if(s>reach) discard;
		vec3 o2 = (c2.rgb-.5)*2.;
		o2 -= comb.xyz*dot(o2,comb.xyz)*.8*smoothstep(.03,.12,len);
		float d = length(o2)*1.12;
		if(len>.12){
			vec3 o3 = (texture(hair,q*2.9+.37,-1.6).rgb-.5)*2.;
			o3 -= comb.xyz*dot(o3,comb.xyz)*.8;
			d=mix(d,length(o3)*1.02,smoothstep(.12,.24,len)*.85);
		}
		float thick = 0.80 * gene.y * pow(max(1.0 - s / reach, 0.0), 0.70) + 0.10 * smoothstep(12.0, 40.0, -VERTEX.z);
		if(d>thick) discard;
	}
	float rough = smoothstep(0.02, 0.09, len); vec3 col = aged(coat_color(COLOR, nz), rp, nz) * mix(1.0, mix(0.80, 1.22, c1.a), 0.25 + 0.75 * rough) * mix(0.90, 1.10, c2.a);
	// Haarspitzen heller, Wurzeln dunkel
	float tip = clamp(s / reach, 0.0, 1.0); float deep = smoothstep(0.02, 0.10, len); vec3 fur = coat_state(col * mix(mix(1.0, 0.34, deep), 1.28, tip), tip, rp.y, nz);
	vec3 skin = mix(vec3(0.42, 0.20, 0.17), col, 0.55); skin = mix(skin, vec3(0.30, 0.060, 0.055), zone.x); skin = mix(skin, vec3(0.055, 0.042, 0.042), max(0.,zone.y)); skin = mix(skin, vec3(0.45, 0.24, 0.20), zone.z * 0.8);
	skin = mix(skin, vec3(0.030, 0.021, 0.020), comb.w * 0.92);
	// Bei den Beratern markiert die zweite Zone das Gesicht. Malereien liegen
	// in der Ruhelage und folgen dadurch der Mimik und der Kieferbewegung.
	if(zone.y<-.5){
		bool light = zone.y> -1.5;
		vec3 v = vec3(abs(rp.x),rp.y,rp.z);
		vec3 eye = light ? vec3(.183,1.405,-.412) : vec3(.162,1.35,-.378);
		float m = light ? 1.175 : 1.12;
		float cheek = length((v-vec3(.275,m+.078,-.401))/vec3(.114,.077,.102));
		float blush = 1.-smoothstep(.24,1.11,cheek);
		float sockets = length((v-eye)/vec3(.171,.155,.145));
		float shade = 1.-smoothstep(.87,1.31,sockets);
		float muzzle = 1.-smoothstep(.4,1.14,length((v-vec3(.074,m+.04,-.566))/vec3(.153,.113,.148)));
		float cap = smoothstep(1.48,1.79,rp.y);
		fur *= mix(vec3(1.),light ? vec3(.86,.88,.97) : vec3(.56,.23,.14),.68*cap);
		fur = mix(fur,light ? vec3(.72,.32,.178) : vec3(.245,.039,.011),blush*.72);
		fur = mix(fur,light ? vec3(.73,.596,.448) : vec3(.234,.068,.025),muzzle*.72);
		fur *= 1.-shade*(light?.064:.32);
		fur = mix(fur,vec3(.36,.059,.038),zone.z*.53);
		skin = mix(skin,light ? vec3(.74,.665,.575) : vec3(.035,.008,.003),shade*.78);
		if(light){
			float upper=smoothstep(.01,.115,v.y-eye.y);
			// Das untere Lid geht ins Fell über. Nur die obere Wimper wirft Schatten.
			skin=mix(skin,col*(1.-upper*.18),.84*shade);
			fur=mix(fur,fur*vec3(.86,.80,.74),upper*shade);
		}
		// Feine Schnurrhaarpunkte auf den seitlichen Nasenpolstern.
		vec2 pad = vec2(v.x,rp.y-m);
		float spot = min(length(pad-vec2(.079,.045)),min(length(pad-vec2(.111,.065)),length(pad-vec2(.134,.046))));
		float dots = (1.-smoothstep(.004,.009,spot))*(1.-smoothstep(-.535,-.48,rp.z));
		skin *= 1.-dots*.82;
		fur *= 1.-dots*.82;
		vec3 cavity=vec3(.039,.004,.012);
		fur=mix(fur,cavity,zone.x);
		skin=mix(skin,cavity,zone.x);
	}
	if(lean>.0){
		float ribs=sin((rp.z-.16*(rp.y-1.42))*32.);
		float chest=smoothstep(.25,.51,abs(rp.x))*(1.-smoothstep(.22,.6,abs(rp.z)))*(1.-smoothstep(.18,.48,abs(rp.y-1.48)));
		fur*=1.-lean*chest*(.12+.19*ribs);
	}
	// Seitliche Schnurrhaarkissen des Vierbeiners, in den Ruhekoordinaten.
	if(rp.z< -1.97 && rp.y>1.9 && zone.y>=-.5 && -VERTEX.z<11.){
		vec2 pad=vec2(abs(rp.x),rp.y-2.114);
		float soft=1.-smoothstep(.64,1.2,length((pad-vec2(.13,.0))/vec2(.153,.104)));
		float spot=min(length(pad-vec2(.087,.009)),min(length(pad-vec2(.148,.041)),length(pad-vec2(.182,-.006))));
		spot=min(spot,length(pad-vec2(.128,-.029)));
		float grain=(1.-smoothstep(.005,.014,spot))*.76+.31*(.5-c2.a);
		fur*=1.-soft*grain;
		skin*=1.-soft*grain;
	}
	ALBEDO = mix(skin, fur, smoothstep(0.002, 0.010, len)); ROUGHNESS = mix(0.45, 0.85, smoothstep(0.002, 0.010, len)); AO = COLOR.r * mix(mix(1.0, 0.42, deep), 1.0, tip); AO_LIGHT_AFFECT = 0.55;
	if(zone.y<-.5 && zone.y> -1.5){
		float under=1.-smoothstep(.0,.11,rp.y-1.405);
		AO=mix(AO,1.,.51*under*(1.-smoothstep(.12,.22,length(vec3(abs(rp.x),rp.y,rp.z)-vec3(.183,1.405,-.412)))));
	}
	vec3 vd = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(o1 * 13.0, 0.0)).xyz + 1e-5); NORMAL = normalize(NORMAL - vd * tuft * 0.34 * rough * tip);
	float sky = clamp((INV_VIEW_MATRIX * vec4(NORMAL,0.)).y,0.,1.);
	// Oberhalb von 1 steht der Jungtieranteil, kein zusätzlicher Schnee.
	float coat_weight = min(pelage.w,1.);
	float frost = state.w*coat_weight*smoothstep(.31,.82,sky)*smoothstep(1.16,1.79,rp.y)*smoothstep(.26,.64,nz.g);
	ALBEDO = mix(ALBEDO,vec3(.74,.82,.94)*(.83+tip*.29),frost);
	AO_LIGHT_AFFECT -= .27*coat_weight;
	BACKLIGHT = col * (.22+.38*coat_weight) * tip;
	ROUGHNESS*=1.-.38*state.y;
	EMISSION = coat_glow(coat_mark(rp + o1 * 0.4, COLOR.a), mix(0.25, 1.0, tip) * c2.a * 1.3)+element_light(rp,nz.g);
	EMISSION += sky_fibers(ALBEDO,rp,tip,NORMAL,VIEW,TANGENT,sky,nz.g);
}
