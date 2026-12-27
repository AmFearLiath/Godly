shader_type spatial;
// Hohe Stauden und Farne im Nahbereich: sie staffeln den Vordergrund und wachsen im Halbschatten, am Bach und in Wiesensenken.
render_mode skip_vertex_transform, cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
#include "ground.gdshaderinc"
uniform float radius = 60.0;
uniform vec3 cam;
global uniform vec4 omg_hand;
varying vec3 col; varying float kind;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec2 xz = o.xz, u = map_uv(xz); float h = textureLod(omg_height, u, 0.0).r, d = distance(cam, vec3(xz.x, h, xz.y)), damp = damp_at(xz); vec4 s = textureLod(omg_splat, u, 0.0), cv = textureLod(omg_cover, u, 0.0), n = textureLod(omg_noise, xz * 0.016 + 0.4, 0.0); vec2 sp = spread(xz);
	float rnd = fract(dot(xz, vec2(12.9898, 78.233)) * 0.37); float dense = clamp(smoothstep(0.52, 0.62, n.g) * 0.8 + s.r * 0.30 * smoothstep(0.4, 0.6, n.r) + smoothstep(0.15, 0.4, damp) * smoothstep(0.85, 0.55, damp) * 0.7, 0.0, 1.0) * smoothstep(0.15, 0.5, cv.r) * (1.0 - cv.b) * (1.0 - cv.a) * (1.0 - s.g) * (1.0 - s.b) * (1.0 - sp.y * 0.8);
	float keep = step(rnd, dense) * smoothstep(radius, radius * 0.70, d + rnd * 9.0) * step(1.6, d), t = 1.0 - UV.y; float big = keep * mix(0.55, 1.25, fract(rnd * 57.0)); big*=1.-omg_year.z*.81; vec3 w = mat3(MODEL_MATRIX) * VERTEX * big + vec3(xz.x, h, xz.y);
	float gust = textureLod(omg_noise, xz * 0.006 - vec2(0.86, 0.5) * TIME * 0.035 * omg_wind, 0.0).r; vec2 push = xz - omg_hand.xz; float pr = max(omg_hand.w, 0.01), pk = smoothstep(pr, pr * 0.25, length(push)) * smoothstep(pr * 1.4, pr * 0.3, abs(omg_hand.y - h));
	w.xz += (vec2(0.86, 0.5) * ((gust - 0.32) * omg_wind * 0.30 + sin(TIME * 2.1 + xz.x + UV.x) * 0.035) + normalize(push + 0.001) * pk * 0.5) * t * t * big; w.y -= pk * 0.4 * t * big; if (keep < 0.01) w = vec3(0.0, -9999.0, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize(MODELVIEW_NORMAL_MATRIX*NORMAL); kind = fract(rnd * 23.0); vec3 m = meadow(xz, cv, sp); col = mix(m, vec3(0.050, 0.150, 0.030), 0.45) * mix(0.22, 1.10, t * 0.5 + t * t * 0.5) * (0.75 + 0.4 * fract(rnd * 91.0)) * cloud_shade(xz);
	col=mix(col,vec3(.23,.115,.019)*(.19+.93*t),omg_year.y*(.46+.47*kind));
	col=mix(col,vec3(.47,.59,.69)*(.38+.77*t),omg_year.z);
}
void fragment() {
	// Fiederblatt: Mittelrippe und schräg stehende Blättchen, die zur Spitze kürzer werden
	float t = 1.0 - UV.y, x = abs(UV.x), wide = sin(clamp(t * 1.08 + 0.10, 0.0, 1.0) * 3.14159) * 0.92 + 0.06; float n = 13.0, q = fract(t * n - x * 1.35), leaf = smoothstep(0.0, 0.16, q) * smoothstep(0.92, 0.74, q);
	float px = fwidth(t * n) * 1.2; leaf = mix(leaf, 0.72, clamp(px - 0.35, 0.0, 1.0)); if (x > wide || (x > 0.055 && leaf < 0.42)) discard;
	vec3 c = col * mix(0.62, 1.12, leaf) * mix(1.18, 0.88, x / max(wide, 0.05)); if (x < 0.055) c = col * vec3(1.05, 0.85, 0.55); ALBEDO = c; BACKLIGHT = c * vec3(0.8, 0.95, 0.35) * 0.6; ROUGHNESS = 0.7; AO = mix(0.35, 1.0, smoothstep(0.0, 0.5, t)); AO_LIGHT_AFFECT = 0.6;
	if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.35));
}
