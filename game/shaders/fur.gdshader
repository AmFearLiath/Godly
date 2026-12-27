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
	float s = shell; vec3 t = normalize(TANGENT);
	float sway = textureLod(noise_tex, rp.xz * 0.35 + vec2(TIME * 0.07, TIME * 0.05), 0.0).r - 0.5;
	float lay = 1.05 + 0.4 * state.y - 0.45 * zone.w; vec3 h = NORMAL * s * (0.92 - 0.45 * s) + t * mix(s, s * s, 0.55) * (lay + sway * 0.35) + vec3(sway, 0.0, sway) * s * s * 0.25;
	VERTEX += h * len;
}
void fragment() {
	vec4 c1 = texture(hair, rp * 1.25 + 0.21, -1.0); vec3 o1 = (c1.rgb - 0.5) * 2.0 / 13.0 / 1.25; float s = shell;
	vec3 q = rp + o1 * s * 0.55; vec4 c2 = texture(hair, q * 5.6, -1.6); vec3 o2 = (c2.rgb - 0.5) * 2.0; o2 -= comb.xyz * dot(o2, comb.xyz) * 0.8 * smoothstep(0.03, 0.12, len); float d = length(o2) * 1.12; float lang = smoothstep(0.12, 0.24, len); if (lang > 0.0) { vec3 o3 = (texture(hair, q * 2.9 + 0.37, -1.6).rgb - 0.5) * 2.0; o3 -= comb.xyz * dot(o3, comb.xyz) * 0.8; d = mix(d, length(o3) * 1.02, lang * 0.85); }
	vec4 nz = texture(noise_tex, rp.zy * 0.23 + rp.x * 0.11); float tuft = length((c1.rgb - 0.5) * 2.0);
	float reach = mix(0.62, 1.0, c2.a) * mix(1.0, 0.70, smoothstep(0.2, 0.9, tuft) * step(0.12, len)) * mix(0.85, 1.05, nz.g);
	float thick = 0.80 * gene.y * pow(max(1.0 - s / reach, 0.0), 0.70) + 0.10 * smoothstep(12.0, 40.0, -VERTEX.z);
	if (s > 0.0 && (len < 0.006 || d > thick || s > reach)) discard;
	float rough = smoothstep(0.02, 0.09, len); vec3 col = coat_color(COLOR, nz) * mix(1.0, mix(0.80, 1.22, c1.a), 0.25 + 0.75 * rough) * mix(0.90, 1.10, c2.a);
	// Haarspitzen heller, Wurzeln dunkel
	float tip = clamp(s / reach, 0.0, 1.0); float deep = smoothstep(0.02, 0.10, len); vec3 fur = coat_state(col * mix(mix(1.0, 0.34, deep), 1.28, tip), tip, rp.y, nz);
	vec3 skin = mix(vec3(0.42, 0.20, 0.17), col, 0.55); skin = mix(skin, vec3(0.30, 0.060, 0.055), zone.x); skin = mix(skin, vec3(0.055, 0.042, 0.042), zone.y); skin = mix(skin, vec3(0.45, 0.24, 0.20), zone.z * 0.8);
	skin = mix(skin, vec3(0.030, 0.021, 0.020), comb.w * 0.92);
	ALBEDO = mix(skin, fur, smoothstep(0.002, 0.010, len)); ROUGHNESS = mix(0.45, 0.85, smoothstep(0.002, 0.010, len)); AO = COLOR.r * mix(mix(1.0, 0.42, deep), 1.0, tip); AO_LIGHT_AFFECT = 0.55;
	vec3 vd = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(o1 * 13.0, 0.0)).xyz + 1e-5); NORMAL = normalize(NORMAL - vd * tuft * 0.34 * rough * tip);
	BACKLIGHT = col * 0.22 * tip;
	EMISSION = coat_glow(coat_mark(rp + o1 * 0.4, COLOR.a), mix(0.25, 1.0, tip) * c2.a * 1.3);
}
