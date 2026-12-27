shader_type spatial;
// Meer, See und Fluss. Beim Fluss trägt UV die Strömung (x quer -1..1, y Weg in Metern), COLOR.r das Gefälle, COLOR.g die Gischt dahinter.
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
#include "ground.gdshaderinc"
uniform bool river = false;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.10, 0.60, 0.58); uniform vec3 deep : source_color = vec3(0.006, 0.15, 0.27);
varying vec3 wp; varying float fall; varying float boil;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; fall = river ? COLOR.r : 0.0; boil = river ? COLOR.g : 0.0;
	if (!river) { vec2 q = abs(wp.xz); float d = max(q.x, q.y) > omg_map.x - 6.0 ? 1.0 : clamp(-height_at(wp.xz) / 8.0, 0.0, 1.0); float w = sin(wp.x * 0.11 + TIME * 0.9) * 0.16 + sin(wp.z * 0.17 - TIME * 1.1 + wp.x * 0.05) * 0.13 + sin((wp.x + wp.z) * 0.31 + TIME * 1.7) * 0.05; VERTEX.y += w * d; wp.y += w * d; }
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
	float foam = smoothstep(0.75, 0.0, dep + (n1b - 0.5) * 0.7 + sin(TIME * 1.1 + dep * 6.0 + n2b * 5.0) * 0.12) * smoothstep(0.35, 0.62, n2b + n1b * 0.4); foam += smoothstep(0.10, 0.0, dep) * 0.55;
	if (river) { foam = foam * 0.55 + smoothstep(0.42, 0.72, n1b * 0.6 + n2b * 0.55 + fall * 0.55) * (0.10 + fall) + smoothstep(0.72, 1.0, abs(UV.x) + (n1b - 0.5) * 0.5) * 0.25; foam = mix(foam, 0.12 + 0.88 * strand, fall) + boil * (1.0 - fall) * smoothstep(0.30, 0.62, n1b * 0.5 + n2b * 0.6) * 0.95; wc = mix(wc, vec3(0.10, 0.34, 0.40), fall); body = max(body, fall * 0.75); }
	foam = clamp(foam, 0.0, 1.0); NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 5.0); float cs = cloud_shade(wp.xz);
	ALBEDO = (wc * body * 0.35 + mix(vec3(0.86), vec3(0.42, 0.27, 0.24), sp.y * 0.8) * foam) * cs; EMISSION = bg * absb * (1.0 - body * 0.55) * (1.0 - foam) * (1.0 - fr * 0.8); ROUGHNESS = mix(mix(0.055, 0.16, far), 0.6, foam); SPECULAR = 0.62; METALLIC = 0.0;
	ALPHA = river ? smoothstep(0.0, 0.12, dep + fall) * smoothstep(1.0, 0.86, abs(UV.x) + max(rag, 0.0) * fall * 0.8) : smoothstep(0.0, 0.05, dep + 0.02);
}
