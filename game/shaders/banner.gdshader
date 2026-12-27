shader_type spatial;
// Banner mit dem Zeichen des Gottes: ein Auge im Strahlenkranz. Tuch und Zeichen wandeln sich mit der Gesinnung.
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "ground.gdshaderinc"
uniform sampler2D cloth_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_n : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 omg_glow : source_color;
varying vec2 sp; varying float burn; varying float fold;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; sp = spread(o.xz); burn = INSTANCE_CUSTOM.x; float d = UV.y, t = TIME * (0.8 + 0.5 * omg_wind) + INSTANCE_CUSTOM.z * 40.0;
	float g = textureLod(omg_noise, o.xz * 0.006 - vec2(0.03, 0.018) * TIME * omg_wind, 0.0).r; fold = sin(UV.x * 9.0 + t * 1.3 + d * 3.0) * 0.6 + sin(UV.x * 4.0 - t * 0.9 + d * 5.5) * 0.4;
	VERTEX.z += (fold * 0.055 + (g - 0.25) * 0.24 * omg_wind * d) * d; VERTEX.x += sin(t * 0.7 + d * 2.0) * 0.035 * d * omg_wind; NORMAL = normalize(vec3(-cos(UV.x * 9.0 + t * 1.3 + d * 3.0) * 0.42 * d, 0.05, 1.0));
	TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, -1.0, 0.0);
}
void fragment() {
	vec2 u = UV; vec4 nz = texture(omg_noise, u * vec2(0.5, 1.1) + sp.xy * 0.1); float tail = 0.90 + 0.10 * abs(u.x - 0.5) * 2.0 - (nz.r - 0.5) * 0.05; if (u.y > tail || burn > 0.25 + nz.g * 0.7) discard;
	vec3 cloth = mix(vec3(0.030, 0.075, 0.260), vec3(0.74, 0.70, 0.60), sp.x); cloth = mix(cloth, vec3(0.200, 0.012, 0.010), sp.y); vec3 gold = mix(vec3(0.86, 0.56, 0.14), vec3(0.95, 0.60, 0.10), sp.x); gold = mix(gold, vec3(0.95, 0.30, 0.08), sp.y);
	vec2 q = (u - vec2(0.5, 0.42)) * vec2(0.92, 1.95) / 0.36; float r = length(q), a = atan(q.y, q.x), px = fwidth(r) + 0.004;
	// Strahlenkranz; höllisch werden aus acht runden Strahlen fünf Dornen
	float ray = mix(0.80 + 0.16 * cos(a * 8.0), 0.62 + 0.40 * pow(abs(cos(a * 2.5 + 0.785)), 3.0), sp.y); float sign_ = smoothstep(px, -px, r - ray) * smoothstep(-px, px, r - 0.60) + smoothstep(px, -px, abs(r - 0.52) - 0.035);
	float eye = abs(q.y) - 0.24 * (1.0 - q.x * q.x / 0.17); sign_ += smoothstep(px, -px, abs(eye) - 0.030) * step(abs(q.x), 0.44) + smoothstep(px, -px, r - 0.125);
	vec2 e = min(u, 1.0 - u) * vec2(0.92, 1.95); float hem = smoothstep(0.050, 0.045, abs(e.x - 0.075) + 0.030) + smoothstep(0.050, 0.045, abs(u.y * 1.95 - 0.10) + 0.030); sign_ = clamp(sign_ + hem, 0.0, 1.0);
	vec4 w = texture(cloth_a, u * vec2(1.2, 2.5)); vec3 c = mix(cloth, gold, sign_) * (0.55 + 0.65 * w.r); c *= mix(0.62, 1.08, nz.b) * mix(1.0, 0.70, smoothstep(0.55, 1.0, u.y + nz.g * 0.2)); c = mix(c, c * 0.3, burn);
	ALBEDO = c * (0.88 + 0.16 * fold); NORMAL_MAP = texture(cloth_n, u * vec2(1.2, 2.5)).rgb; NORMAL_MAP.b = 1.0; NORMAL_MAP_DEPTH = 0.5; ROUGHNESS = mix(0.92, 0.55, sign_); BACKLIGHT = c * 0.45; EMISSION = omg_glow.rgb * sign_ * omg_night * 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
