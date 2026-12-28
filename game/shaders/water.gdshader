shader_type spatial;
// Meer, See und Fluss. Beim Fluss trägt UV die Strömung (x quer -1..1, y Weg in Metern), COLOR.r das Gefälle, COLOR.g die Gischt dahinter.
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
#include "ground.gdshaderinc"
uniform bool river = false;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.10, 0.60, 0.58); uniform vec3 deep : source_color = vec3(0.006, 0.15, 0.27);
varying flat float pool; varying vec3 wp; varying float fall; varying float boil;
void vertex() {
	// Stehende Gewässer liegen als eigener Fächer über dem Meeresspiegel.
	pool=abs(MODEL_MATRIX[3].y)>.001 && !river ? 1.:0.;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; fall = river ? COLOR.r : 0.0; boil = river ? COLOR.g : 0.0;
	if (!river) { vec2 q = abs(wp.xz); float d = max(q.x, q.y) > omg_map.x - 6.0 ? 1.0 : clamp(-height_at(wp.xz) / 8.0, 0.0, 1.0); float w = sin(wp.x * 0.11 + TIME * 0.9) * 0.16 + sin(wp.z * 0.17 - TIME * 1.1 + wp.x * 0.05) * 0.13 + sin((wp.x + wp.z) * 0.31 + TIME * 1.7) * 0.05; w*=(1.-.85*omg_year.z)*(1.+1.92*smoothstep(1.27,2.3,omg_wind)*(1.-pool)); VERTEX.y += w * d; wp.y += w * d; }
	else { float b = textureLod(omg_noise, vec2(UV.x * 0.3, UV.y * 0.03 - TIME * 0.35), 0.0).r - 0.5; VERTEX += NORMAL * b * fall * 1.1; }
}
void fragment() {
	float far = smoothstep(80.0, 600.0, -VERTEX.z); vec2 sp = spread(wp.xz); vec2 n; float n1b, n2b; vec3 tw = vec3(0.0, 1.0, 0.0); float strand = 0.0, rag = 0.0;
	if (river) {
		float v = TIME * mix(1.3, 7.0, fall); vec2 f = vec2(UV.x * 3.2, UV.y); vec3 a = texture(waves, vec2(f.x * 0.16, (f.y - v) * mix(0.09, 0.035, fall))).rgb, b = texture(waves, vec2(f.x * 0.27 + 0.4, (f.y - v * 1.35) * mix(0.15, 0.05, fall))).rgb; n = (a.rg + b.rg - 1.0) * 0.45; n1b = a.b; n2b = b.b;
		// Fallendes Wasser zerreißt in senkrechte Strähnen, grobe und feine in verschiedenem Tempo.
		float s1 = texture(omg_noise, vec2(UV.x * 0.55, UV.y * 0.010 - TIME * 0.21)).r, s2 = texture(omg_noise, vec2(UV.x * 1.7 + 0.3, UV.y * 0.022 - TIME * 0.42)).r, s3 = texture(omg_noise, vec2(UV.x * 4.1 + 0.7, UV.y * 0.05 - TIME * 0.80)).r;
		strand = smoothstep(0.36, 0.64, s1 * 0.40 + s2 * 0.38 + s3 * 0.22); rag = (s2 - 0.5) * 0.9 + (s3 - 0.5) * 0.5;
	} else {
		vec2 a = TIME * vec2(0.016, 0.011); vec3 n1 = texture(waves, wp.xz * 0.045 + a).rgb, n2 = texture(waves, wp.zx * 0.083 - a * 1.7).rgb, n3 = texture(waves, wp.xz * 0.009 + a * 0.3).rgb; n = (n1.rg + n2.rg - 1.0) * mix(0.42, 0.10, far) + (n3.rg - 0.5) * 0.35; n1b = n1.b; n2b = n2.b;
	}
	vec3 gN = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 N = normalize((river ? gN : tw) + vec3(n.x, 0.0, n.y) * (1.0 - fall * 0.4));
	float raw = texture(depth_tex, SCREEN_UV).r; vec4 v0 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0); float dz = max(VERTEX.z - v0.z / v0.w, 0.0);
	vec2 suv = SCREEN_UV + n * 0.05 * clamp(dz * 0.4, 0.0, 1.0) / max(1.0, -VERTEX.z * 0.05); float raw2 = texture(depth_tex, suv).r; vec4 v2 = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, raw2, 1.0); float dz2 = VERTEX.z - v2.z / v2.w; if (dz2 < 0.0) { suv = SCREEN_UV; dz2 = dz; }
	vec3 wpos = (INV_VIEW_MATRIX * vec4(v0.xyz / v0.w, 1.0)).xyz; float dep = max(wp.y - wpos.y, 0.0); vec3 bg = texture(screen, suv).rgb;
	vec3 absb = exp(-dz2 * vec3(0.42, 0.13, 0.10)); float body = 1.0 - exp(-dz2 * 0.22); vec3 wc = mix(shallow, deep, 1.0 - exp(-dep * 0.20)); wc = mix(wc, wc * vec3(1.0, 1.12, 1.05) + vec3(0.0, 0.03, 0.02), sp.x); wc = mix(wc, vec3(0.13, 0.045, 0.030), sp.y * 0.72); absb = mix(absb, exp(-dz2 * vec3(0.25, 0.5, 0.6)), sp.y);
	float foam = smoothstep(0.75, 0.0, dep + (n1b - 0.5) * 0.7 + sin(TIME * 1.1 + dep * 6.0 + n2b * 5.0) * 0.12) * smoothstep(0.35, 0.62, n2b + n1b * 0.4); foam *= .32 + .38*smoothstep(.33,.67,n1b);
	foam += smoothstep(0.10, 0.0, dep) * 0.38;
	if(!river && pool<.5 && omg_wind>1.3){
		float gust=smoothstep(1.3,2.3,omg_wind)*(1.-omg_year.z);
		float shoal=1.-smoothstep(.15,2.3,dep+sin(TIME*3.+n2b*8.)*.86);
		foam+=gust*(.84*shoal*smoothstep(.22,.62,n1b)+smoothstep(.39,.68,wp.y+.37*n2b)*.62);
	}
	if (river) { foam = foam * 0.55 + smoothstep(0.42, 0.72, n1b * 0.6 + n2b * 0.55 + fall * 0.55) * (0.10 + fall) + smoothstep(0.72, 1.0, abs(UV.x) + (n1b - 0.5) * 0.5) * 0.25; foam = mix(foam, 0.12 + 0.88 * strand, fall) + boil * (1.0 - fall) * smoothstep(0.30, 0.62, n1b * 0.5 + n2b * 0.6) * 0.95; wc = mix(wc, vec3(0.10, 0.34, 0.40), fall); body = max(body, fall * 0.75); }
	float ice=.0;
	float rime=.0;
	if (dep<3.2 || river){
		float line=dep*.99+.166*sin(TIME*1.41+4.4*n1b)+.36*(n2b-.45);
		float lace=1.-smoothstep(.03,.122,abs(line-.51));
		foam+=lace*smoothstep(.36,.67,n2b*.54+n1b*.61)*.57;
		if (river){
			foam+=.34*strand*fall+.53*boil*smoothstep(.54,.84,n2b+.23*strand)*(.5+.5*fall);
			wc=mix(wc,vec3(.39,.79,.87),fall*strand*.74);
		} else if (omg_year.z>.04) {
			vec3 sheet=texture(omg_noise,wp.xz*.099).rgb;
			float band=dep+1.04*(sheet.b-.5)+.6*(sheet.r-.5);
			ice=smoothstep(.14,.91,omg_year.z)*(1.-smoothstep(.94,1.27,band));
			rime=max(smoothstep(.918,1.105,band),1.-smoothstep(.003,.022,abs(sheet.g-.56)));
			N=normalize(mix(N,vec3(0.,1.,0.),ice*.91));
			foam*=1.-ice;
		}
	}
	if(omg_year.z>.06 && (pool>.5 || (river && fall<.37))){
		float winter=smoothstep(.08,.98,omg_year.z);
		vec2 drift=river ? vec2(UV.x*3.1,UV.y*.34) : wp.xz*.243;
		vec3 grain=texture(omg_noise,drift*.214).rgb;
		// Gebrochene Kanten, im Bach bleibt zwischen den Platten Wasser sichtbar.
		vec2 q=drift+(grain.gb-.5)*.51;
		q.x+=.137*floor(q.y);
		vec2 cell=abs(fract(q)-.5);
		float edge=max(max(cell.x,cell.y),.69*(cell.x+cell.y));
		float crack=1.-smoothstep(.005,.024,abs(edge-.484));
		if(river){
			// Das Eis wächst ortsfest vom Ufer her. Strömung und Fälle bleiben offen.
			float bank=abs(UV.x)+.132*(grain.g-.51)+.063*(grain.b-.5);
			float extent=mix(1.02,-.16,winter);
			float border=bank-extent;
			ice=smoothstep(-.037,.048,border)*(1.-smoothstep(.03,.34,fall))*(1.-boil);
			vec3 wind=texture(omg_noise,wp.xz*vec2(.157,.038)+wp.z*.028).rgb;
			float seams=abs(grain.g+.13*wind.b-.61);
			float fissure=(1.-smoothstep(.004,.023,seams))*smoothstep(.36,.57,wind.r);
			float powder=smoothstep(.37,.73,.61*wind.g+.26*grain.r+.32*bank);
			rime=max(.81*(1.-smoothstep(.0,.123,border)),max(crack*.39,fissure));
			rime=max(rime,powder*winter);
		}else{
			float limit=mix(.0,12.,winter*winter);
			float margin=height_at(wp.xz)+limit-wp.y+.97*(grain.b-.5);
			float open=smoothstep(3.12,3.69,omg_season);
			ice=max(ice,smoothstep(-.19,.21,margin)*winter);
			ice*=1.-open*smoothstep(.47-.14*open,.49-.07*open,edge);
			rime=max(rime,.62*crack+.53*(1.-smoothstep(.0,.56,abs(margin))));
		}
		rime=clamp(rime+smoothstep(.32,.83,grain.g)*.55,.0,1.);
		N=normalize(mix(N,vec3(.0,1.,.0),ice*.96));
		foam*=1.-ice;
	}
	foam = clamp(foam, 0.0, 1.0); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 5.0); float cs = cloud_shade(wp.xz);
	ALBEDO = (wc * body * 0.35 + mix(vec3(0.86), vec3(0.42, 0.27, 0.24), sp.y * 0.8) * foam) * cs; EMISSION = bg * absb * (1.0 - body * 0.55) * (1.0 - foam) * (1.0 - fr * 0.8); ROUGHNESS = mix(mix(0.055, 0.16, far), 0.6, foam); SPECULAR = 0.62; METALLIC = 0.0;
	if(ice>.0){
		ALBEDO=mix(ALBEDO,mix(vec3(.063,.194,.306),vec3(.55,.72,.81),.17+.83*rime)*cs,ice);
		EMISSION*=1.-ice*.83;
		ROUGHNESS=mix(ROUGHNESS,.27+.32*rime,ice);
	}
	// Leichte Fäden vor der dunkleren Wassersäule. Die Rückseite der
	// Kaskade liegt oft im Klippenschatten.
	float spray=.0;
	if (fall>.01) {
		float drop=UV.y-TIME*10.;
		float x=UV.x+.031*(n1b-n2b)+.021*sin(drop*.38+UV.x*12.);
		vec3 streak=texture(omg_noise,vec2(x*1.89,drop*.043)).rgb;
		float ribbon=smoothstep(.28,.74,.46*streak.g+.42*streak.b+.12*strand);
		float mist=smoothstep(.34,.77,streak.r+.122*n2b);
		float comb=smoothstep(.19,.89,abs(x));
		spray=comb*mist;
		vec3 rapid=mix(vec3(.016,.138,.189),vec3(.379,.614,.713),ribbon);
		rapid+=vec3(.46,.51,.51)*smoothstep(.76,1.,ribbon+.19*mist);
		ALBEDO=mix(ALBEDO,rapid*.46,fall);
		EMISSION=mix(EMISSION,rapid*(1.-omg_night*.83)*cs,fall);
		SPECULAR*=1.-fall*.64;
	}
	ALPHA = river ? mix(1.,smoothstep(.0,18.,UV.y)*smoothstep(1.,.94,abs(UV.x)),omg_year.z) * smoothstep(0.0, 0.12, dep + fall) * smoothstep(1.0, 0.86, abs(UV.x) + (max(rag, 0.0)*.62+spray*.19) * fall) : smoothstep(0.0, 0.05, dep + 0.02);
}
