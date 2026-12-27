shader_type spatial;
// Haut der göttlichen Hand: lebendig, leicht durchscheinend, mit Leuchtzeichen,
// die der Gesinnung folgen. COLOR: R Verdeckung, G Nagel, B Rötung, A Zeichenfläche.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
uniform sampler2D skin_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 0.6;        // Stärke der Leuchtzeichen, steigt beim Wirken
uniform float fade = 1.0;
uniform float dark = 0.0;         // fremde finstere Hand, unabhängig von der eigenen Gesinnung
varying vec3 rp; varying vec3 rn;
void vertex() { rp = CUSTOM0.xyz; rn = NORMAL; }

float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float arc(vec2 p, vec2 c, float r, float a0, float a1) { vec2 q = p - c; float a = atan(q.y, q.x); float m = 0.5 * (a0 + a1), h = 0.5 * (a1 - a0); float d = abs(mod(a - m + PI, TAU) - PI); return d < h ? abs(length(q) - r) : min(length(q - r * vec2(cos(a0), sin(a0))), length(q - r * vec2(cos(a1), sin(a1)))); }
// Zeichen auf dem Handrücken: Spirale und Ranken für das Gute, Zacken für das Böse.
float sigil_good(vec2 p) {
	vec2 c = vec2(-0.02, 0.10); vec2 q = p - c; float r = length(q), a = atan(q.y, q.x);
	float sp = abs(mod(r * 7.0 - a / TAU + 0.5, 1.0) - 0.5) / 7.0; float d = max(sp, max(r - 0.20, 0.045 - r));
	d = min(d, abs(r - 0.245)); d = min(d, arc(p, vec2(0.30, -0.02), 0.12, 1.2, 5.4)); d = min(d, arc(p, vec2(-0.33, -0.06), 0.10, -2.0, 2.0)); d = min(d, arc(p, vec2(0.05, 0.62), 0.28, 3.5, 5.9)); d = min(d, arc(p, vec2(-0.05, 0.98), 0.22, 0.4, 2.9));
	return d;
}
float sigil_evil(vec2 p) {
	float d = 9.0; vec2 c = vec2(-0.02, 0.10);
	for (int i = 0; i < 6; i++) { float a = float(i) * TAU / 6.0 + 0.3; vec2 u = vec2(cos(a), sin(a)), v = vec2(-u.y, u.x); d = min(d, min(seg(p, c + u * 0.07, c + u * 0.17 + v * 0.045), seg(p, c + u * 0.17 + v * 0.045, c + u * 0.29 - v * 0.02))); }
	d = min(d, min(seg(p, vec2(0.02, 0.40), vec2(-0.07, 0.62)), min(seg(p, vec2(-0.07, 0.62), vec2(0.07, 0.78)), seg(p, vec2(0.07, 0.78), vec2(-0.03, 1.10))))); return d;
}
void fragment() {
	float evil = max(omg_infernal, dark); float good = omg_divine * (1.0 - dark); vec3 glow = mix(omg_glow.rgb, vec3(1.0, 0.16, 0.05), dark);
	// Der Unterarm löst sich in Licht auf; Punktmuster statt Transparenz, damit die Hand ihre Tiefe behält.
	float melt = smoothstep(0.75, 1.62, rp.z + (texture(noise_tex, rp.xy * 0.9 + rp.z * 0.7 - TIME * 0.05).r - 0.5) * 0.9); float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (grain > fade || grain < melt * 1.02 - 0.01) discard;
	vec3 b = pow(abs(rn), vec3(4.0)); b /= b.x + b.y + b.z; float k = 2.3;
	vec4 t = texture(skin_n, rp.zy * k) * b.x + texture(skin_n, rp.xz * k) * b.y + texture(skin_n, rp.xy * k) * b.z;
	vec4 n0 = texture(noise_tex, rp.xz * 0.37) * b.y + texture(noise_tex, rp.xy * 0.37) * b.z + texture(noise_tex, rp.zy * 0.37) * b.x;
	float nail = smoothstep(0.35, 0.65, COLOR.g);
	vec3 base = mix(vec3(0.40, 0.185, 0.105), vec3(0.53, 0.275, 0.165), n0.r); base = mix(base, vec3(0.47, 0.125, 0.075), COLOR.b * 0.45 * (0.6 + 0.6 * n0.g));
	// Böse Hände werden aschfahl mit dunklen Spitzen, gute warm und golden.
	base = mix(base, base * vec3(1.06, 1.02, 0.92) + vec3(0.02, 0.012, 0.0), good); vec3 ash = mix(vec3(0.20, 0.13, 0.13), vec3(0.34, 0.20, 0.18), n0.r) * mix(1.0, 0.35, smoothstep(-0.55, -1.15, rp.z)); base = mix(base, ash, evil * 0.85);
	// Adern auf dem Handrücken
	float vein = smoothstep(0.035, 0.0, abs(texture(noise_tex, rp.xz * 0.21 + 0.13).g - 0.5)) * smoothstep(0.5, 0.9, rn.y) * smoothstep(-0.45, -0.1, rp.z); base = mix(base, base * vec3(0.80, 0.86, 1.0), vein * 0.35);
	vec3 nc = mix(vec3(0.62, 0.36, 0.27), vec3(0.10, 0.055, 0.06), evil); base = mix(base, nc, nail);
	ALBEDO = base * mix(0.62, 1.0, COLOR.r); AO = mix(0.5, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = mix(mix(0.50, 0.62, t.b), 0.24, nail); SPECULAR = 0.42; SSS_STRENGTH = mix(0.30, 0.08, evil);
	vec2 dn = (t.rg * 2.0 - 1.0) * 0.30 * (1.0 - nail); NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(dn.x, 0.0, dn.y, 0.0)).xyz * 0.55);
	float dg = mix(sigil_good(rp.xz), sigil_evil(rp.xz), smoothstep(0.35, 0.65, evil)); float pulse = 0.75 + 0.25 * sin(TIME * 1.7 + rp.z * 4.0); float line = smoothstep(0.013, 0.004, dg) + 0.22 * smoothstep(0.07, 0.0, dg);
	EMISSION = glow * line * COLOR.a * power * pulse * 3.2; EMISSION += glow * melt * melt * 1.5; if (!FRONT_FACING) { ALBEDO = vec3(0.0); EMISSION = glow * 0.8; NORMAL = -NORMAL; }
}
