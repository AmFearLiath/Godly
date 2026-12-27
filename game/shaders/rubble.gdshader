shader_type spatial;
// Lose Steine im Nahbereich: an Wandfüßen, auf Schutthängen, im Bachbett und vereinzelt auf der Wiese.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform float radius = 60.0;
uniform sampler2D tex_a : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 cam;
varying vec3 tone; varying float low; varying float moss; varying float wet;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec2 xz = o.xz, u = map_uv(xz); float e = 5.0 / (omg_map.y * omg_map.z), h = textureLod(omg_height, u, 0.0).r;
	float hl = textureLod(omg_height, u - vec2(e, 0.0), 0.0).r, hr = textureLod(omg_height, u + vec2(e, 0.0), 0.0).r, hd = textureLod(omg_height, u - vec2(0.0, e), 0.0).r, hu = textureLod(omg_height, u + vec2(0.0, e), 0.0).r;
	vec3 n = normalize(vec3(hl - hr, 10.0, hd - hu)); float slope = 1.0 - n.y, bowl = (hl + hr + hd + hu) * 0.25 - h, damp = damp_at(xz), d = distance(cam, vec3(xz.x, h, xz.y)); vec4 sp4 = textureLod(omg_splat, u, 0.0), cv = textureLod(omg_cover, u, 0.0), nz = textureLod(omg_noise, xz * 0.021, 0.0);
	float rnd = fract(dot(xz, vec2(12.9898, 78.233)) * 0.37), dense = max(smoothstep(0.2, 1.4, bowl) * smoothstep(0.02, 0.10, slope), smoothstep(0.08, 0.16, slope) * smoothstep(0.42, 0.62, nz.r)) * smoothstep(0.42, 0.30, slope); dense = max(dense, smoothstep(0.55, 0.9, damp) * 0.75); dense = max(dense, 0.035 + 0.10 * sp4.r) * (1.0 - cv.b) * (1.0 - sp4.g * 0.8);
	float keep = step(rnd, dense) * smoothstep(radius, radius * 0.75, d + rnd * 8.0) * step(-3.0, h); float big = mix(0.45, 1.0, fract(rnd * 57.0)) * mix(1.0, 2.1, smoothstep(0.5, 1.6, bowl) * step(0.7, fract(rnd * 13.0))) * keep;
	vec3 v = mat3(MODEL_MATRIX) * VERTEX * big; vec3 t = normalize(cross(n, vec3(0.0, 0.0, 1.0))), b = cross(t, n); vec3 w = vec3(xz.x, h, xz.y) + t * v.x + n * (v.y - 0.03) + b * v.z; vec3 wn = normalize(mat3(MODEL_MATRIX) * NORMAL); wn = t * wn.x + n * wn.y + b * wn.z;
	if (keep < 0.01) w = vec3(0.0, -9999.0, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * wn);
	vec2 sp = spread(xz); float q = fract(rnd * 191.0); tone = mix(vec3(0.95, 0.94, 0.96), vec3(1.20, 1.06, 0.88), q) * mix(0.75, 1.15, fract(rnd * 83.0)) * cloud_shade(xz); tone = mix(tone, tone * vec3(0.42, 0.34, 0.34), sp.y); low = v.y; wet = max(smoothstep(0.35, 0.8, damp), omg_center.w * 0.7); moss = smoothstep(0.45, 0.65, nz.b + damp * 0.15) * (1.0 - sp.y);
}
void fragment() {
	vec4 a = texture(tex_a, UV); vec3 c = a.rgb * tone * mix(0.35, 1.0, smoothstep(-0.02, 0.16, low)); vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; c = mix(c, vec3(0.085, 0.130, 0.028) * (0.5 + a.a), moss * smoothstep(0.55, 0.95, up.y + a.a * 0.2 - 0.1) * 0.9);
	ALBEDO = c * mix(1.0, 0.58, wet); ROUGHNESS = mix(0.88, 0.30, wet); SPECULAR = 0.4; AO = smoothstep(-0.06, 0.14, low); AO_LIGHT_AFFECT = 0.5;
}
