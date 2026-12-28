shader_type spatial;
// Auge: UV ist die Blickrichtung in der Augenebene, CUSTOM0.z < 0 die Vorderseite.
render_mode specular_schlick_ggx;
global uniform float omg_infernal;
global uniform float omg_divine;
global uniform float omg_night;
instance uniform vec4 iris : source_color, instance_index(5) = vec4(0.78, 0.42, 0.06, 1.0);
instance uniform float pupil : instance_index(6) = 0.38;
instance uniform float own : instance_index(7) = 0.0;      // 1: Augenfarbe folgt nicht der Gesinnung
instance uniform float disc : instance_index(8) = 0.78;     // Größe der Iris im Augapfel
varying float front;
void vertex() { front = CUSTOM0.z; }
void fragment() {
	float evil = omg_infernal * (1.0 - own);
	float r = length(UV) + step(0.0, front) * 2.0; float a = atan(UV.y, UV.x); float R = disc;
	float fib = 0.5 + 0.5 * sin(a * 37.0 + sin(a * 11.0) * 3.0) * sin(r * 26.0); vec3 ic = mix(iris.rgb, vec3(0.85, 0.05, 0.015), evil * 0.85); vec3 c = mix(ic * 0.55, ic * 1.5, smoothstep(R, R * 0.35, r)) * mix(0.72, 1.2, fib); c *= smoothstep(R, R * 0.84, r) * 0.9 + 0.1;
	vec3 white = mix(vec3(0.80, 0.77, 0.72), vec3(0.62, 0.40, 0.34), smoothstep(0.7, 1.0, r) * 0.6); float px = length(UV * vec2(mix(1.0, 1.9, evil), 1.0)); c = mix(c, vec3(0.004), smoothstep(pupil * R + 0.035, pupil * R - 0.02, px)); c = mix(c, white, smoothstep(R - 0.02, R + 0.05, r));
	c *= mix(vec3(0.80, 0.74, 0.68), vec3(1.0), smoothstep(R - 0.05, R - 0.12, r)); c *= mix(1.0, 0.45, smoothstep(0.05, 0.62, UV.y)); ALBEDO = c; ROUGHNESS = 0.04; SPECULAR = 0.75; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.02; EMISSION = ic * (0.05 + evil * 0.9 * smoothstep(R, pupil * R, r) * step(r, R)) * step(r, R + 0.02) + vec3(1.0) * smoothstep(0.13, 0.09, length(UV - vec2(0.24, 0.30))) * 0.55 * step(front, 0.0);
	if(own<.5 && front<0.){
		float glint=1.-smoothstep(.065,.092,length(UV+vec2(.17,.14)));
		float edge=smoothstep(.49,.74,r)*(1.-smoothstep(.74,.82,r));
		float ring = smoothstep(pupil*R,pupil*R+.06,px)*(1.-smoothstep(.76,.99,r/R));
		vec3 moon = mix(mix(ic,vec3(1.,.521,.084),omg_divine),vec3(1.,.041,.009),evil);
		float film = 1.-smoothstep(.24,.56,length((UV-vec2(-.04,.36))*vec2(.79,1.71)));
		float lid = smoothstep(.355,.802,UV.y+.21*UV.x*UV.x);
		ALBEDO *= 1.-.43*lid;
		EMISSION = EMISSION*.52 + vec3(.72,.89,1.)*(glint+.23*edge*omg_divine+.22*film);
		EMISSION += vec3(1.46,1.32,1.17)*(1.-smoothstep(.083,.153,length(UV-vec2(.24,.30))));
		EMISSION += moon*(.145+.68*omg_night)*ring*(1.-lid);
		ROUGHNESS = .102;
	}
	if(own>.5 && front<0.){
		// Limbus, Irisfasern, dunkler Lidrand und zwei Spiegelungen im Tränenfilm.
		float ember = step(iris.b,iris.r);
		float radial = r/R;
		float fiber = sin(a*49.+sin(a*23.)*2.+radial*8.)*.093+sin(a*91.-radial*4.)*.062;
		vec3 base = mix(ic*.27,ic*1.6,smoothstep(.28,.92,radial));
		base *= (.91+fiber)*(1.-.7*smoothstep(-.36,.41,UV.y));
		base += mix(vec3(.027,.201,.23),vec3(.77,.215,.013),ember)*smoothstep(.0,.44,-UV.y);
		base = mix(base,vec3(.013,.009,.018),smoothstep(.81,.985,radial));
		float inner = length(UV*vec2(1.+.42*ember,1.));
		base = mix(base,vec3(.004,.004,.012),1.-smoothstep(pupil*R-.013,pupil*R+.015,inner));
		vec3 sclera = mix(vec3(.91,.891,.89),vec3(.368,.17,.061),ember);
		ALBEDO = mix(base,sclera,smoothstep(.982,1.03,radial))*(1.-.69*smoothstep(.32,.79,UV.y));
		float glint = 1.-smoothstep(.107,.155,length(UV-vec2(.208,.261)));
		glint += .94*(1.-smoothstep(.034,.064,length(UV+vec2(.239,.155))));
		float reflection = (1.-smoothstep(.37,.45,length((UV-vec2(.0,.374))*vec2(.84,1.84))))*.108;
		EMISSION = vec3(1.78,1.83,1.95)*glint+vec3(.36,.49,.79)*reflection+base*(.07+.25*ember);
		ROUGHNESS=.116;
	}
	AO = mix(0.55, 1.0, smoothstep(1.0, 0.45, r)); AO_LIGHT_AFFECT = own>.5 && iris.b>iris.r ? .17 : .6;
}
