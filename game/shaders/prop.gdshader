shader_type spatial;
// Feste Gegenstände: Rinde, Fels, Holz, Putz, Stein. INSTANCE_CUSTOM: x Ruß, y Bauleuchten, z Zufall.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_a : source_color, filter_linear_mipmap, repeat_enable;
uniform float metallic = 0.0; uniform float rough = 1.0; uniform float bump = 1.0; uniform float glow = 0.0; uniform float mossy = 0.0; uniform vec3 base : source_color = vec3(1.0);
global uniform vec4 omg_glow : source_color;
varying vec3 wp; varying vec3 st;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; st = INSTANCE_CUSTOM.xyz; }
void fragment() {
	vec4 a = texture(tex_a, UV); vec4 n = texture(tex_n, UV); vec3 c = a.rgb * COLOR.rgb * base * mix(0.92, 1.08, st.z); float ao = COLOR.a * n.a, r = n.b * rough; vec2 sp = spread(wp.xz);
	NORMAL_MAP = vec3(n.rg, 1.0); NORMAL_MAP_DEPTH = bump; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (mossy > 0.0) { float m = smoothstep(0.45, 0.85, wn.y + a.a * 0.3 - 0.1) * mossy * (1.0 - sp.y); vec4 q = texture(moss_a, wp.xz * 0.6); c = mix(c, q.rgb, m * q.a * 1.3); r = mix(r, 0.95, m); }
	c = mix(c, c * vec3(1.12, 1.09, 1.0) + 0.015, sp.x * 0.7); c = mix(c, c * vec3(0.52, 0.42, 0.42), sp.y * 0.75); c = mix(c, vec3(0.018, 0.016, 0.015), st.x * smoothstep(0.2, 0.7, a.a + st.x * 0.6)); r = mix(r, 0.35, omg_center.w * 0.6 * smoothstep(0.0, 0.6, wn.y));
	ALBEDO = c * mix(1.0, cloud_shade(wp.xz), 0.8); METALLIC = metallic; ROUGHNESS = clamp(r, 0.05, 1.0); AO = ao; AO_LIGHT_AFFECT = 0.4; SPECULAR = 0.45;
	EMISSION = c * glow * mix(0.5, 1.6, omg_night) + omg_glow.rgb * st.y * (0.10 + 1.2 * pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5));
}
