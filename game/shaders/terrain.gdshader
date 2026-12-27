shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cam;
instance uniform float cell = 1.0;
instance uniform float half_size = 64.0;
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 d = abs(w.xz - cam.xz);
	float k = clamp((max(d.x, d.y) / half_size - 0.80) / 0.16, 0.0, 1.0);
	vec2 g = w.xz / (cell * 2.0); w.xz -= fract(g) * cell * 2.0 * k;
	w.y = height_at(w.xz); wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = vec3(0.0, 1.0, 0.0);
}
struct Lay { vec3 c; float h; vec2 n; float r; float ao; };
Lay smp(vec2 uv, float i) { vec4 a = texture(tex_a, vec3(uv, i)); vec4 b = texture(tex_n, vec3(uv, i)); return Lay(a.rgb, a.a, b.rg * 2.0 - 1.0, b.b, b.a); }
void add(inout vec4 c, inout vec4 n, inout float r, Lay l, float w) { float k = w * (l.h * 0.8 + 0.25); k *= k; c += vec4(l.c * mix(0.55, 1.0, l.ao), 1.0) * k; n += vec4(l.n, l.ao, 1.0) * k; r += l.r * k; }
void fragment() {
	vec2 u = map_uv(wp.xz); float dist = length(VERTEX); float e = mix(1.5, 3.0, smoothstep(250.0, 900.0, dist)), eu = e / (omg_map.y * omg_map.z);
	float hl = textureLod(omg_height, u - vec2(eu, 0.0), 0.0).r, hr = textureLod(omg_height, u + vec2(eu, 0.0), 0.0).r, hd = textureLod(omg_height, u - vec2(0.0, eu), 0.0).r, hu = textureLod(omg_height, u + vec2(0.0, eu), 0.0).r;
	vec3 N = normalize(vec3(hl - hr, 2.0 * e, hd - hu)); vec2 sp = spread(wp.xz);
	vec4 s = texture(omg_splat, u), cv = texture(omg_cover, u); vec4 nz = texture(omg_noise, wp.xz * 0.021), nf = texture(omg_noise, wp.xz * 0.13); float slope = 1.0 - N.y;
	float w_rock = smoothstep(0.18, 0.31, slope + (nz.g - 0.5) * 0.12 + (nf.r - 0.5) * 0.05);
	float w_snow = smoothstep(omg_map.w - 10.0, omg_map.w + 8.0, wp.y + nz.r * 18.0) * smoothstep(0.42, 0.22, slope) * (1.0 - sp.y * 0.8); w_rock = max(w_rock, smoothstep(76.0, 100.0, wp.y + nz.g * 18.0) * 0.92);
	float w_sand = max(s.b, smoothstep(0.5, -0.6, wp.y)); float w_road = s.g * smoothstep(0.2, 0.55, s.g + nf.r * 0.5 - 0.1); float w_for = s.r * smoothstep(0.1, 0.6, s.r + nf.g * 0.5 - 0.2);
	float w_ash = max(s.a, sp.y * 0.55 * smoothstep(0.35, 0.7, nz.b)) * smoothstep(0.15, 0.6, s.a + nf.g * 0.4 + sp.y * 0.3); w_road = max(w_road, cv.b * 0.9);
	float w_grass = 1.0 - w_for * 0.92; w_sand *= 1.0 - w_rock; w_grass *= 1.0 - clamp(w_sand * 1.2, 0.0, 1.0); w_for *= 1.0 - w_sand; w_grass *= 1.0 - w_road; w_for *= 1.0 - w_road; w_road *= 1.0 - w_sand * 0.6;
	float soft = (1.0 - w_rock) * (1.0 - w_ash); w_grass *= soft; w_for *= soft; w_road *= soft; float ns = 1.0 - w_snow; w_grass *= ns; w_for *= ns; w_road *= ns; w_rock *= mix(1.0, 0.30, w_snow); w_ash *= (1.0 - w_rock) * ns;
	float w_moss = (smoothstep(0.52, 0.75, nz.b) * w_for * 0.9 + w_rock * smoothstep(0.34, 0.18, slope) * 0.8 * ns * step(wp.y, 80.0)) * (1.0 - sp.y);
	vec4 c = vec4(0.0001), n = vec4(0.0001); float r = 0.0; vec3 tint = meadow(wp.xz, cv, sp); mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	if (w_grass > 0.01) { Lay a = smp(wp.xz * 0.27, 0.0); Lay b = smp(rot * wp.xz * 0.071, 0.0); a.c = mix(a.c, b.c, 0.4); a.c = tint * (dot(a.c, vec3(0.5, 1.1, 0.3)) * 3.1 + 0.12); a.n = a.n * 0.7 + b.n * 0.4; add(c, n, r, a, w_grass); }
	if (w_for > 0.01) { Lay a = smp(wp.xz * 0.23, 1.0); a.c *= mix(vec3(0.72, 0.74, 0.6), vec3(1.15, 1.0, 0.8), cv.g); a.c = mix(a.c, tint * 1.5 * (a.h + 0.4), 0.30); a.c = mix(a.c, vec3(0.13, 0.075, 0.055) * (0.5 + a.h), sp.y * 0.8); add(c, n, r, a, w_for); }
	if (w_road > 0.01) { Lay a = smp(wp.xz * 0.31, 2.0); Lay b = smp(rot * wp.xz * 0.083 + 0.37, 2.0); float lu = dot(a.c, vec3(0.3, 0.55, 0.15)); a.c = mix(a.c, a.c * 0.52, smoothstep(0.24, 0.55, lu)); a.c = mix(a.c, b.c * 0.80, 0.42) * vec3(0.80, 0.735, 0.68) * (0.72 + 0.50 * nz.r); a.c = mix(a.c, a.c * vec3(0.62, 0.56, 0.52), cv.b); add(c, n, r, a, w_road * 1.2); }
	if (w_sand > 0.01) { Lay a = smp(wp.xz * 0.21, 3.0); float wt = smoothstep(0.8, 0.1, wp.y); a.c *= mix(1.0, 0.62, wt); a.r = mix(a.r, 0.35, wt); a.c = mix(a.c, a.c * vec3(0.42, 0.34, 0.34), sp.y); add(c, n, r, a, w_sand); }
	if (w_ash > 0.01) { Lay a = smp(wp.xz * 0.19, 4.0); Lay b = smp(rot * wp.xz * 0.06, 2.0); a.c = mix(vec3(0.050, 0.044, 0.044), vec3(0.13, 0.105, 0.095), a.h * nz.r) * (0.6 + b.h); add(c, n, r, a, w_ash * 1.1); }
	if (w_moss > 0.01) { Lay a = smp(wp.xz * 0.35, 7.0); a.c = mix(a.c, tint * 1.6 * (a.h + 0.5), 0.5); add(c, n, r, a, w_moss); }
	if (w_snow > 0.01) { Lay a = smp(wp.xz * 0.12, 6.0); add(c, n, r, a, w_snow * 1.4); }
	vec3 nw = vec3(0.0); float rh = 0.5;
	if (w_rock > 0.01) {
		vec3 b = pow(abs(N), vec3(6.0)); b /= b.x + b.y + b.z; float sc = 0.075; Lay x = smp(wp.zy * vec2(1.0, -1.0) * sc, 5.0), y = smp(wp.xz * sc * 1.2, 4.0), z = smp(wp.xy * vec2(1.0, -1.0) * sc, 5.0);
		float fr = mix(0.4, 0.85, smoothstep(30.0, 220.0, dist)); vec2 warp = (nz.rg - 0.5) * 0.35; Lay x2 = smp(wp.zy * vec2(0.8, -1.0) * sc * 0.23 + warp, 5.0), z2 = smp(wp.xy * vec2(0.8, -1.0) * sc * 0.23 + warp, 5.0); x.c = mix(x.c, x2.c, fr); z.c = mix(z.c, z2.c, fr); x.ao = mix(x.ao, x2.ao, fr); z.ao = mix(z.ao, z2.ao, fr); x.n = mix(x.n, x2.n, fr); z.n = mix(z.n, z2.n, fr);
		Lay a; a.c = x.c * b.x + y.c * b.y + z.c * b.z; a.h = x.h * b.x + y.h * b.y + z.h * b.z; a.r = x.r * b.x + y.r * b.y + z.r * b.z; a.ao = x.ao * b.x + y.ao * b.y + z.ao * b.z; a.n = y.n * b.y; nw = (vec3(0.0, x.n.y, x.n.x) * b.x + vec3(z.n.x, z.n.y, 0.0) * b.z) * w_rock; rh = a.h;
		a.c = mix(vec3(0.27, 0.25, 0.225), a.c, 0.68); a.ao = mix(a.ao, 1.0, 0.45); a.c *= mix(vec3(0.86, 0.87, 0.90), vec3(1.16, 1.04, 0.90), nz.r) * (0.88 + 0.24 * texture(omg_noise, vec2(wp.x + wp.z, wp.y * 5.0) * 0.006).g); a.c = mix(a.c, a.c * vec3(0.36, 0.29, 0.29), max(s.a, sp.y * 0.75)); add(c, n, r, a, w_rock * 1.1);
	}
	c.rgb /= c.a; n.rgb /= n.a; r /= c.a; float fade = mix(1.0, 0.45, smoothstep(40.0, 260.0, dist));
	N = normalize(N + vec3(n.x, 0.0, n.y) * 0.75 * fade + nw * 0.8 * fade); float wet = max(smoothstep(1.1, -0.2, wp.y) * (1.0 - w_snow), omg_center.w * 0.75);
	ALBEDO = c.rgb * mix(0.80, 1.12, nz.g) * mix(1.0, 0.66, wet) * cloud_shade(wp.xz); ROUGHNESS = clamp(mix(r, 0.30, wet * 0.6), 0.2, 1.0); AO = n.z; AO_LIGHT_AFFECT = 0.35; SPECULAR = 0.35;
	// Glutrisse in Asche und Fels, sobald das Höllische überwiegt
	float cr = abs(texture(omg_noise, wp.xz * 0.034 + nf.rg * 0.03).r - 0.5) + abs(texture(omg_noise, wp.xz * 0.011).b - 0.5) * 0.35; float hot = (w_ash + w_rock * 0.35) * max(sp.y, s.a * 0.18); EMISSION = vec3(1.0, 0.20, 0.03) * smoothstep(0.050, 0.0, cr) * hot * (1.6 + sin(TIME * 0.8 + nz.r * 20.0)) * 1.3;
	if (wp.y < 0.0) { float q = pow(1.0 - abs(texture(waves, wp.xz * 0.11 + TIME * 0.03).b - texture(waves, wp.zx * 0.13 - TIME * 0.035).b), 12.0); ALBEDO *= 1.0 + q * 1.2 * smoothstep(-9.0, -0.4, wp.y) * (1.0 - omg_night); }
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
