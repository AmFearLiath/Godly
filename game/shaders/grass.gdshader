shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
#include "ground.gdshaderinc"
uniform vec4 renew = vec4(0.);
uniform float radius = 70.0;
uniform bool flower = false;
uniform mat4 pads = mat4(0.);
uniform sampler2D leaves : source_color, filter_linear_mipmap;
uniform vec3 cam;
global uniform vec4 omg_hand;         // Ort der göttlichen Hand über dem Boden, w = Druckradius
varying vec3 col; varying float tip;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec2 xz = o.xz; vec2 u = map_uv(xz); vec4 cv = textureLod(omg_cover, u, 0.0), n = textureLod(omg_noise, xz * 0.013, 0.0), n2 = textureLod(omg_noise, xz * 0.07, 0.0); vec2 sp = spread(xz);
	float h = textureLod(omg_height, u, 0.0).r; float rnd = fract(dot(xz, vec2(12.9898, 78.233)) * 0.37); float d = distance(cam, vec3(xz.x, h, xz.y));
	float keep = step(rnd, cv.r * (1.0 - cv.b) * (1.0 - cv.a) * 1.35) * smoothstep(radius, radius * 0.70, d + rnd * 14.0) * step(1.3, d + rnd * 0.8);
	vec4 fl = textureLod(omg_noise, xz * 0.0085 + 0.17, 0.0); if (flower) keep *= step(rnd, clamp(smoothstep(0.38, 0.56, fl.r) * 0.95 + 0.07 + sp.x * 0.7 + omg_year.x*.33, 0.0, 1.0)) * (1.0 - sp.y);
	float track = textureLod(omg_splat,u,0.).g;
	// Halmspitzen im Trampelpfad, offene Spur auf dem Erdweg.
	keep *= step(track,flower ? .136 : .336);
	keep *= step(rnd*.97,flower?1.-max(omg_year.y*.94,omg_year.z):1.-.7*omg_year.z);
	// Ausgedünnte Instanzen außerhalb des Blickfelds überspringen alle
	// weiteren Berechnungen für Wind, Hand und Bodenfarben.
	if(keep<.5 || (flower && omg_year.z>.61)){
		VERTEX = vec3(0.,0.,1.);
		NORMAL = vec3(0.,0.,1.);
		col = vec3(0.);
		tip = 0.;
	} else {
		float s = keep * mix(0.55, 1.25, n.r) * (0.7 + 0.6 * n2.g) * mix(1.0, 0.62, sp.y); tip = 1.0 - UV.y;
		s *= (1.-.68*omg_year.z)*(1.-.83*smoothstep(.067,.324,track));
		if (omg_year.y>.01){
			float trodden = max(smoothstep(.03,.46,track),smoothstep(.59,.72,n2.b*.31+n.g*.69));
			s *= 1.-.84*omg_year.y*trodden;
		}
		vec3 w = (MODEL_MATRIX * vec4(VERTEX * vec3(max(s, 0.001), s, max(s, 0.001)), 1.0)).xyz; w.y += h - o.y;
		float t = TIME * (0.9 + 0.3 * omg_wind); vec2 dirw = vec2(0.86, 0.5); float gust = textureLod(omg_noise, xz * 0.006 - dirw * TIME * 0.035 * omg_wind, 0.0).r; float k = flower ? clamp(VERTEX.y * 1.7, 0.0, 1.0) : tip * tip;
		float lean = (gust - 0.32) * omg_wind + sin(t * 2.3 + xz.x * 0.7 + xz.y * 0.9) * 0.07; vec2 push = xz - omg_hand.xz; float pr = max(omg_hand.w, 0.01), pk = smoothstep(pr, pr * 0.25, length(push)) * smoothstep(pr * 1.4, pr * 0.3, abs(omg_hand.y - h));
		if(pads[0].w>.0 && distance(pads[0].xy,xz)<17.) {
			for(int j=0;j<4;j++){
				vec2 away=(xz-pads[j].xy)*pads[j].w;
				float strength=pads[j].z*(1.-smoothstep(.12,1.62,dot(away,away)));
				if(strength>pk) { pk=strength; push=away; }
			}
		}
		vec2 off = dirw * lean * 0.42 * s + normalize(push + 0.001) * pk * 0.6 * s; w.xz += off * k; w.y -= dot(off, off) * 0.45 * k + pk * 0.45 * k * s;
		VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize(MODELVIEW_NORMAL_MATRIX*mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.8)); vec3 m = meadow(xz, cv, sp);
		if (flower) { float q = fract(floor(fl.g * 9.0) * 0.381 + step(0.80, fract(rnd * 31.7)) * 0.27); col = q < 0.25 ? vec3(0.96, 0.92, 0.98) : q < 0.5 ? vec3(1.0, 0.62, 0.07) : q < 0.75 ? vec3(0.36, 0.30, 0.98) : vec3(0.96, 0.16, 0.20); }
		else { float ra = fract(rnd * 17.3); col = m * mix(0.42, 1.75, tip * tip * 0.6 + tip * 0.4) * (0.78 + 0.44 * ra); col = mix(col, col * vec3(1.40, 1.22, 0.66), step(0.80, ra) * tip); col = mix(col, col * vec3(0.72, 0.95, 1.05), step(ra, 0.22)); }
		if(!flower) col=mix(col,vec3(.091,.165,.029)*(.42+tip*.77),omg_year.y*smoothstep(.26,.57,n2.g*.27+n.b*.57+.16*rnd)*.83);
		col = mix(col,vec3(.62,.722,.799)*(.5+.59*tip),max(omg_year.w*tip,omg_year.z*.93));
		if(renew.z>.01 && !flower) {
			float d=distance(renew.xy,xz)/renew.z;
			float bloom=(1.-smoothstep(.73,1.,d))*smoothstep(.0,.11,renew.w-.107*d)*(1.-smoothstep(.61,1.,renew.w));
			col=mix(col,vec3(.129,.52,.057)*(.31+tip*.81),bloom*.86);
		}
		col *= cloud_shade(xz);
	}
}
void fragment() {
	if (flower && UV.x > 1.5) { ALBEDO = vec3(0.045, 0.15, 0.025) * mix(0.5, 1.3, tip); ROUGHNESS = 0.8; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
	else if (flower) { vec4 a = texture(leaves, UV); if (a.a < 0.4) discard; ALBEDO = a.rgb * a.rgb * mix(col, vec3(1.0), step(0.3, a.r - a.b)); BACKLIGHT = col * 0.3; ROUGHNESS = 0.8; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
	else { ALBEDO = col; BACKLIGHT = col * vec3(0.80, 0.95, 0.35) * 0.80 * tip; ROUGHNESS = 0.75; AO = mix(0.30, 1.0, tip); AO_LIGHT_AFFECT = 0.6; if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.7)); }
}
