shader_type spatial;
// Wolken über unbekanntem Land. Ein Bild vor der Kamera, das den Sehstrahl durch eine
// Wolkenschicht verfolgt; was unter ihr liegt, bleibt verborgen, Gipfel ragen heraus.
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
global uniform sampler2D omg_seen : filter_linear, repeat_disable;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform vec4 omg_map;
global uniform float omg_night;
global uniform float omg_infernal;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_dir = vec3(0.6, 0.6, 0.5); uniform vec3 sun_tint : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 haze : source_color = vec3(0.43, 0.67, 0.93);
const float TOP = 44.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float hidden(vec2 p) {
	vec2 u = p / (omg_map.x * 2.0) + 0.5;
	vec2 far = max(abs(u - 0.5) - 0.5, 0.0);
	return far.x + far.y > 0.0 ? 0.0 : 1.0 - textureLod(omg_seen, u, 0.0).r;
}
// Höhe der Wolkenballen an einem Ort, 0 bis 1
float puff(vec2 p) {
	vec2 w = p * 0.0023 + TIME * vec2(0.0016, 0.0010);
	float a = textureLod(omg_noise, w, 1.0).r, b = textureLod(omg_noise, w * 2.9 - TIME * 0.0012, 1.0).g, c = textureLod(omg_noise, w * 8.3 + 0.37, 0.0).b;
	return clamp(a * 0.52 + (1.0 - abs(b * 2.0 - 1.0)) * 0.33 + c * 0.15, 0.0, 1.0);
}
void fragment() {
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(d, 1e-7), 1.0); v.xyz /= v.w;
	vec3 end = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz, eye = CAMERA_POSITION_WORLD, ray = end - eye; float len = length(ray); vec3 dir = ray / len;
	// Abschnitt des Strahls in der Schicht zwischen Boden und Wolkendecke
	float a = 0.0, b = min(len, 2600.0);
	if (abs(dir.y) > 1e-4) { float t0 = (TOP - eye.y) / dir.y, t1 = (-2.0 - eye.y) / dir.y; a = max(a, min(t0, t1)); b = min(b, max(t0, t1)); }
	else if (eye.y > TOP) b = 0.0;
	if (b <= a) discard;
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	// Erst grob suchen, wo die Wolken beginnen, dann dort in kurzen Schritten hinein. So entstehen am Horizont keine Streifen.
	float near = a, wide = 0.0, was = a; bool found = false;
	// Kurze Sichtstrahlen über dem Dorf durchqueren oft nur eine Zelle.
	// Am Horizont bleiben alle 18 versetzten Proben erhalten.
	float scans=clamp(ceil((b-a)*.084),3.,18.);
	for (int i = 0; i < int(scans); i++) {
		float q = (float(i) + jitter) / scans, t = a + (b - a) * mix(q, q * q, 0.8);
		if (hidden(eye.xz + dir.xz * t) > 0.05) { near = was; wide = t - was; found = true; break; }
		was = t;
	}
	float opening = 0.0, thick = 0.0, glow = 0.0, warm = 0.0, span = clamp(wide / 5.0, 5.0, 60.0); const int STEPS = 10;
	span = min(span, (b - near) / float(STEPS) + 5.0);
	for (int i = 0; i < STEPS && found; i++) {
		float t = near + (float(i) + jitter) * span; if (t > b) break;
		vec3 p = eye + dir * t; float h = hidden(p.xz);
		if (h > 0.01) {
			float n = puff(p.xz + p.y * vec2(0.9, 0.6)), roof = TOP * (0.25 + n * 0.95);
			float m = smoothstep(0.22, 0.70, h + (n - 0.5) * 0.9) * (1.-smoothstep(roof-7.,roof,p.y)) * min(span, 40.0) * 0.24;
			if (m > 0.002) {
				// Zur Sonne hin ansteigende Flanken liegen im Licht, die abgewandten im Schatten
				float lit = clamp(0.55 + (n - puff(p.xz + p.y * vec2(0.9, 0.6) + sun_dir.xz * 26.0)) * 2.6 + (n - 0.5) * 0.7, 0.0, 1.0), k = (1.0 - exp(-m)) * exp(-thick);
				// Eine schmale Lichtkante wandert mit der gerade aufreißenden Wolke.
				float edge = 1.-smoothstep(.04,.40,abs(h-.48));
				opening += k*edge;
				glow += k * clamp(lit + (p.y/roof-.46)*.32 + edge*.16,0.,1.); warm += k; thick += m;
				if (thick > 3.2) { thick = 6.0; break; }
			}
		}
	}
	// Der getroffene Boden selbst bleibt immer bedeckt
	float g = d > 0.0 ? smoothstep(0.35, 0.8, hidden(end.xz)) * (1.-smoothstep(TOP-6.,TOP+26.,end.y)) : 0.0;
	float cover = 1.0 - exp(-thick), lit = (glow + 0.12) / (warm + 0.24); cover = max(cover, g);
	vec3 shade = mix(mix(haze, vec3(dot(haze, vec3(0.33))), 0.55) * 0.55 + vec3(0.09, 0.10, 0.13), haze * 0.55, omg_night), bright = mix(mix(sun_tint, vec3(1.0), 0.5) * 0.92, haze * 2.1 + vec3(0.03, 0.04, 0.08), omg_night);
	float evil = smoothstep(.08,.92,omg_infernal);
	shade = mix(shade*.84,vec3(.041,.019,.046),evil);
	bright = mix(bright,vec3(.385,.115,.091)*(1.-.53*omg_night),evil);
	vec3 silver = mix(vec3(1.,.79,.45),vec3(1.,.185,.052),evil);
	ALBEDO = mix(shade, bright, smoothstep(.12,.83,lit)) + silver*opening*(.55-.28*omg_night);
	ALPHA = cover;
}
