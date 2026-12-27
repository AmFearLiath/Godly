shader_type spatial;
// Steinbuchstaben aus Bruchplatten: links Sandstein mit Goldlicht, rechts dunkler mit Glut in den Rissen.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D stone_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float glow = 1.0;
varying vec3 rp; varying vec3 rn;
vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// Abstand zur nächsten Plattengrenze und Zufallszahl der Platte
vec2 plates(vec2 x) {
	vec2 n = floor(x), f = fract(x), mg = vec2(0.0), mr = vec2(0.0); float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)); vec2 r = g + hash2(n + g) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } }
	md = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { if (i == 0 && j == 0) continue; vec2 g = mg + vec2(float(i), float(j)); vec2 r = g + hash2(n + g) - f; if (dot(mr - r, mr - r) > 0.0004) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
	return vec2(md, hash2(n + mg).x);
}
void vertex() { rp = CUSTOM0.xyz; rn = NORMAL; }
void fragment() {
	vec3 b = pow(abs(rn), vec3(4.0)); b /= b.x + b.y + b.z;
	vec3 t = texture(stone_a, rp.xy * 0.55 + COLOR.a * 3.0).rgb * b.z + texture(stone_a, rp.zy * 0.55).rgb * b.x + texture(stone_a, rp.xz * 0.55).rgb * b.y;
	float n = texture(noise_tex, rp.xy * 0.23).r; float n2 = texture(noise_tex, rp.xy * 0.71 + 0.4).g; float fine = texture(noise_tex, rp.xy * 2.6 + rp.z).r;
	float evil = smoothstep(-0.2, 2.6, rp.x + (n - 0.5) * 2.0);
	vec2 q = rp.xy * 1.75 + rp.z * 0.4 + COLOR.a * 31.0 + (vec2(n, n2) - 0.5) * 0.7; vec2 cell = plates(q);
	float open = smoothstep(0.30, 0.62, n2 + 0.10); float width = mix(0.010, 0.036, open) * (0.5 + fine);
	float crack = 1.0 - smoothstep(width * 0.5, width, cell.x); float lip = 1.0 - smoothstep(width, width + 0.07, cell.x);
	float l = dot(t, vec3(0.4, 0.5, 0.1)) * mix(0.72, 1.18, cell.y) * mix(0.82, 1.12, fine);
	vec3 good = mix(vec3(0.26, 0.17, 0.09), vec3(0.80, 0.58, 0.34), clamp(l * 1.0 + 0.02, 0.0, 1.0)); vec3 dark = mix(vec3(0.15, 0.09, 0.07), vec3(0.58, 0.36, 0.25), clamp(l * 0.95, 0.0, 1.0));
	vec3 c = mix(good, dark, evil * 0.7); float worn = smoothstep(0.38, 0.66, n2 + COLOR.g * 0.45);
	float gold = COLOR.g * worn; c = mix(c, mix(vec3(1.0, 0.66, 0.24), vec3(0.86, 0.36, 0.14), evil), gold);
	c = mix(c, c * 1.25, lip * (1.0 - crack) * 0.6); c *= mix(1.0, 0.05, crack);
	vec3 ember = mix(vec3(1.0, 0.58, 0.14), vec3(1.0, 0.13, 0.02), evil); float live = smoothstep(0.42, 0.66, n + evil * 0.18) * (0.8 + 0.25 * sin(TIME * 1.6 + rp.x * 2.0));
	ALBEDO = c * mix(0.35, 1.0, COLOR.r); METALLIC = gold; ROUGHNESS = mix(0.86, 0.32, gold); AO = COLOR.r;
	EMISSION = ember * glow * (crack * live * 1.7 + gold * (0.10 + 0.25 * (1.0 - COLOR.r)));
	vec2 g = vec2(dFdx(cell.x), dFdy(cell.x)); NORMAL = normalize(NORMAL + vec3(-g.x, g.y, 0.0) * lip * 9.0);
}
