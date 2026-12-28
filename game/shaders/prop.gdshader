shader_type spatial;
// Feste Gegenstände: Rinde, Fels, Holz, Putz, Stein. INSTANCE_CUSTOM: x Ruß, y Bauleuchten, z Zufall.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_n : filter_linear_mipmap, repeat_enable;
uniform bool cap_snow=false;
uniform bool bark=false;
uniform bool tread=false;
uniform vec3 mount=vec3(0.);
uniform float metallic = 0.0; uniform float rough = 1.0; uniform float bump = 1.0; uniform float glow = 0.0; uniform float mossy = 0.0; uniform float rocky = 0.0; uniform float worn = 0.0; uniform vec3 base : source_color = vec3(1.0);
global uniform vec4 omg_glow : source_color;
varying vec3 wp; varying vec3 st;
void vertex() {
	// Die Stufe wächst nur entlang der lokalen Z-Achse. UV-Achsen wie in art/form.py.
	if(tread){
		float depth=(length(MODEL_MATRIX[2].xyz)-1.)*VERTEX.z*.71;
		vec3 face=abs(NORMAL);
		if(face.y>=max(face.x,face.z)) UV.y+=depth;
		else if(face.x>face.z) UV.x-=depth;
	}
	VERTEX+=mount; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; st = INSTANCE_CUSTOM.xyz; }
void fragment() {
	vec2 uv=bark ? UV*vec2(2.61,1.794):UV;
	vec4 a = texture(tex_a, uv); vec4 n = texture(tex_n, uv); vec3 c = a.rgb * COLOR.rgb * base * mix(0.92, 1.08, st.z); float ao = COLOR.a * n.a, r = n.b * rough; vec2 sp = spread(wp.xz);
	NORMAL_MAP = vec3(n.rg, 1.0); NORMAL_MAP_DEPTH = bump; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if(bark){
		c=c*vec3(1.46,1.48,1.51)+vec3(.023,.016,.009)*a.a;
		NORMAL_MAP_DEPTH*=.59;
	}
	if (rocky > 0.0) {
		// Fels: blanke Kanten, Erde und Moos am Fuß, Nässe am Bach
		vec4 nz = texture(omg_noise, wp.xz * 0.05 + wp.y * 0.03), nf = texture(omg_noise, (wp.xz + wp.y * 0.7) * 0.31); float up = wp.y - height_at(wp.xz), damp = damp_at(wp.xz);
		c *= mix(0.82, 1.14, a.a) * mix(vec3(0.90, 0.92, 0.96), vec3(1.10, 1.02, 0.92), nz.r); float foot = smoothstep(0.95, 0.05, up + (nf.r - 0.5) * 0.9); c = mix(c, vec3(0.085, 0.062, 0.040) * (0.7 + 0.6 * nf.g), foot * 0.60); ao *= 1.0 - 0.45 * smoothstep(0.6, 0.0, up);
		float grow = smoothstep(0.42, 0.70, wn.y * 0.34 + (1.0 - a.a) * 0.24 + nz.b * 0.36 + nf.g * 0.14 + damp * 0.20 + foot * 0.12) * rocky * (1.0 - sp.y); vec4 q = texture(moss_a, UV * 1.7); c = mix(c, q.rgb * 0.80, grow * mix(0.65, 1.0, q.a)); r = mix(r, 0.96, grow); NORMAL_MAP = mix(NORMAL_MAP, vec3(texture(moss_n, UV * 1.7).rg, 1.0), grow);
		float wet = smoothstep(0.30, 0.80, damp) * smoothstep(3.5, 0.2, up); c *= 1.0 - 0.42 * wet; r = mix(r, 0.24, wet * 0.8);
	}
	if (worn > 0.0) {
		// Gebrauchsspuren: Spritzschmutz am Boden, Läufer unter Traufe und Fenster, ausgeblichene und abgeplatzte Stellen
		vec2 q = vec2(wp.x + wp.z, wp.y); vec4 nz = texture(omg_noise, q * 0.071 + st.z * 0.3), nf = texture(omg_noise, UV * 0.43 + st.z); float up = wp.y - height_at(wp.xz), stand = 1.0 - smoothstep(0.5, 0.9, abs(wn.y));
		c *= mix(1.0, mix(0.78, 1.08, nz.r), worn); float run = smoothstep(0.46, 0.76, texture(omg_noise, vec2(q.x * 0.36, q.y * 0.030)).g + (nf.r - 0.5) * 0.25) * stand; c = mix(c, c * vec3(0.66, 0.60, 0.50), run * worn * 0.60);
		float dirt = smoothstep(1.25 + (nf.g - 0.5) * 1.1, 0.25, up) * stand; c = mix(c, vec3(0.175, 0.125, 0.078) * (0.6 + 0.8 * nf.r), dirt * worn * 0.62); r = mix(r, 0.95, dirt * worn);
		float flake = (nz.b * 0.55 + nf.b * 0.45 + dirt * 0.07) * step(0.9, worn) * stand, off = smoothstep(0.795, 0.815, flake); c = mix(c * (1.0 - 0.35 * smoothstep(0.75, 0.795, flake) * step(0.9, worn)), vec3(0.330, 0.205, 0.120) * (0.55 + 0.9 * nf.r), off * 0.92); ao *= 1.0 - 0.25 * off;
	}
	if (mossy > 0.0) { float m = smoothstep(0.45, 0.85, wn.y + a.a * 0.3 - 0.1) * mossy * (1.0 - sp.y); vec4 q = texture(moss_a, wp.xz * 0.6); c = mix(c, q.rgb, m * q.a * 1.3); r = mix(r, 0.95, m); }
	c = mix(c, c * vec3(1.12, 1.09, 1.0) + 0.015, sp.x * 0.7); c = mix(c, c * vec3(0.52, 0.42, 0.42), sp.y * 0.75); c = mix(c, vec3(0.018, 0.016, 0.015), st.x * smoothstep(0.2, 0.7, a.a + st.x * 0.6)); r = mix(r, 0.35, omg_center.w * 0.6 * smoothstep(0.0, 0.6, wn.y));
	if(omg_year.z+omg_year.w>.001 && glow<.01 && metallic<.5){
		float settle=smoothstep(.45,.88,wn.y+.13*(a.a-.47))*(1.-st.x);
		float snow=smoothstep(.19,.89,omg_year.z+.23*(n.g-.5))*settle;
		float rime=max(omg_year.w,.62*omg_year.z)*smoothstep(.09,.68,wn.y+.41*(n.g-.36));
		snow=max(snow,rime*(.47+.4*a.a));
		if(cap_snow){
			vec3 drift=texture(omg_noise,wp.xz*vec2(.86,.274)+wp.y*.114).rgb;
			float powder=smoothstep(.12,.77,omg_year.z+.42*(drift.r-.5));
			snow=max(snow,powder*smoothstep(.057,.61,wn.y+.37*(drift.g-.45)));
			c=mix(c,vec3(.62,.711,.825)*(.773+.36*drift.b),snow*.98);
		}else{
			c=mix(c,vec3(.464,.581,.679)*(.58+.65*a.a),snow*.86);
		}
		r=mix(r,.82,snow);
	}
	ALBEDO = c * mix(1.0, cloud_shade(wp.xz), 0.8); METALLIC = metallic; ROUGHNESS = clamp(r, 0.05, 1.0); AO = ao; AO_LIGHT_AFFECT = 0.4; SPECULAR = 0.45;
	EMISSION = c * glow * mix(0.5, 1.6, omg_night) + omg_glow.rgb * st.y * (0.10 + 1.2 * pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5));
}
