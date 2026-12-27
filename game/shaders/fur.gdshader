shader_type spatial;
// Fell aus Schalen. Schale 0 ist die Haut, die übrigen heben sich entlang Normale und
// Strichrichtung (TANGENT) ab. Strähnen und Haare kommen aus einer 3D-Textur in Ruhelage,
// dadurch braucht der Körper keine UV-Karte und Genformen verzerren das Fell nicht.
render_mode cull_back, diffuse_burley, specular_disabled;
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
uniform sampler3D hair : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float shell = 0.0;
instance uniform vec4 coat : source_color, instance_index(0) = vec4(0.27, 0.225, 0.19, 1.0);        // Grundfarbe
instance uniform vec4 belly : source_color, instance_index(1) = vec4(0.72, 0.68, 0.61, 1.0);        // Bauch und Gesicht
instance uniform vec4 stripe : source_color, instance_index(2) = vec4(0.075, 0.058, 0.052, 1.0);    // Rückenstreif und Mähne
instance uniform vec4 gene : instance_index(3) = vec4(1.0, 1.0, 0.5, 0.0);                           // Felllänge, Dichte, Musterung, Glanz
instance uniform vec4 state : instance_index(4) = vec4(0.0, 0.0, 0.0, 0.0);                          // Leuchten, Nässe, Schmutz, Frieren
varying vec3 rp; varying float len; varying vec3 dir; varying vec4 zone; varying vec4 comb;
void vertex() {
	rp = CUSTOM0.xyz; zone = CUSTOM1; comb = CUSTOM2; len = CUSTOM0.w * gene.x * (1.0 - 0.45 * state.y);
	float s = shell; vec3 t = normalize(TANGENT);
	float sway = textureLod(noise_tex, rp.xz * 0.35 + vec2(TIME * 0.07, TIME * 0.05), 0.0).r - 0.5;
	float lay = 1.05 + 0.4 * state.y - 0.45 * zone.w; vec3 h = NORMAL * s * (0.92 - 0.45 * s) + t * mix(s, s * s, 0.55) * (lay + sway * 0.35) + vec3(sway, 0.0, sway) * s * s * 0.25;
	VERTEX += h * len; dir = normalize(NORMAL * 0.5 + t * (0.2 + s));
}
float arc(vec2 p, vec2 c, float r, float a0, float a1) { vec2 q = p - c; float a = atan(q.y, q.x); float m = 0.5 * (a0 + a1), h = 0.5 * (a1 - a0); float d = abs(mod(a - m + PI, TAU) - PI); return d < h ? abs(length(q) - r) : min(length(q - r * vec2(cos(a0), sin(a0))), length(q - r * vec2(cos(a1), sin(a1)))); }
void fragment() {
	vec4 c1 = texture(hair, rp * 1.25 + 0.21, -1.0); vec3 o1 = (c1.rgb - 0.5) * 2.0 / 13.0 / 1.25; float s = shell;
	vec3 q = rp + o1 * s * 0.55; vec4 c2 = texture(hair, q * 5.6, -1.6); vec3 o2 = (c2.rgb - 0.5) * 2.0; o2 -= comb.xyz * dot(o2, comb.xyz) * 0.8 * smoothstep(0.03, 0.12, len); float d = length(o2) * 1.12; float lang = smoothstep(0.12, 0.24, len); if (lang > 0.0) { vec3 o3 = (texture(hair, q * 2.9 + 0.37, -1.6).rgb - 0.5) * 2.0; o3 -= comb.xyz * dot(o3, comb.xyz) * 0.8; d = mix(d, length(o3) * 1.02, lang * 0.85); }
	vec4 nz = texture(noise_tex, rp.zy * 0.23 + rp.x * 0.11); float tuft = length((c1.rgb - 0.5) * 2.0);
	float reach = mix(0.62, 1.0, c2.a) * mix(1.0, 0.70, smoothstep(0.2, 0.9, tuft) * step(0.12, len)) * mix(0.85, 1.05, nz.g);
	float thick = 0.80 * gene.y * pow(max(1.0 - s / reach, 0.0), 0.70) + 0.10 * smoothstep(12.0, 40.0, -VERTEX.z);
	if (s > 0.0 && (len < 0.006 || d > thick || s > reach)) discard;
	float k = COLOR.b * mix(0.35, 1.25, gene.z) * smoothstep(0.15, 0.75, nz.r + COLOR.b * 0.45);
	vec3 col = mix(coat.rgb, belly.rgb, clamp(COLOR.g * 1.15 - 0.08 + (nz.b - 0.5) * 0.35, 0.0, 1.0)); col = mix(col, stripe.rgb, clamp(k, 0.0, 1.0) * (1.0 - COLOR.g * 0.6));
	col *= mix(0.80, 1.22, c1.a) * mix(0.86, 1.14, c2.a);
	// Haarspitzen heller, Wurzeln dunkel
	float tip = clamp(s / reach, 0.0, 1.0); float deep = smoothstep(0.02, 0.10, len); vec3 fur = col * mix(mix(1.0, 0.34, deep), 1.28, tip); fur = mix(fur, fur * 0.45, state.y); fur = mix(fur, vec3(0.15, 0.105, 0.065) * (0.6 + tip), state.z * smoothstep(0.35, 0.7, nz.r + 0.5 - rp.y * 0.35));
	fur = mix(fur, fur * vec3(1.10, 1.07, 0.98) + 0.012, omg_divine); fur = mix(fur, fur * vec3(0.74, 0.55, 0.53), omg_infernal * 0.75);
	vec3 skin = mix(vec3(0.42, 0.20, 0.17), col, 0.55); skin = mix(skin, vec3(0.30, 0.060, 0.055), zone.x); skin = mix(skin, vec3(0.055, 0.042, 0.042), zone.y); skin = mix(skin, vec3(0.45, 0.24, 0.20), zone.z * 0.8);
	skin = mix(skin, vec3(0.045, 0.032, 0.030), comb.w * 0.85);
	ALBEDO = mix(skin, fur, smoothstep(0.002, 0.010, len)); ROUGHNESS = mix(0.45, 0.85, smoothstep(0.002, 0.010, len)); AO = COLOR.r * mix(mix(1.0, 0.42, deep), 1.0, tip); AO_LIGHT_AFFECT = 0.55;
	vec3 vd = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(o1 * 13.0, 0.0)).xyz + 1e-5); NORMAL = normalize(NORMAL - vd * tuft * 0.34 * deep * tip);
	RIM = 0.30 * tip; RIM_TINT = 0.7; BACKLIGHT = col * 0.22 * tip;
	// Leuchtzeichen: Schwung an Schulter und Flanke, Flamme auf der Stirn
	vec2 sh = vec2(rp.z, rp.y); float g = min(arc(sh, vec2(-0.30, 1.50), 0.20, -0.4, 4.3), min(arc(sh, vec2(-0.04, 1.36), 0.30, 0.6, 2.9), arc(sh, vec2(-0.55, 1.22), 0.17, -1.9, 1.3)));
	vec2 fh = vec2(rp.x, rp.z + 1.69); float w = min(min(arc(fh, vec2(0.045, 0.0), 0.085, 1.7, 4.4), arc(fh, vec2(-0.05, 0.06), 0.075, -1.4, 1.6)), arc(fh, vec2(0.0, -0.11), 0.05, 0.2, 2.9)); float on = rp.y > 2.3 ? w : g;
	float line = smoothstep(0.022, 0.006, on + (c2.a - 0.5) * 0.012) + 0.18 * smoothstep(0.12, 0.0, on); EMISSION = omg_glow.rgb * line * COLOR.a * (0.22 + state.x * 1.6) * mix(0.5, 1.5, tip) * (0.8 + 0.2 * sin(TIME * 1.3 + rp.z * 3.0));
}
