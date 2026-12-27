shader_type spatial;
// Flügel der Berater. kind 0: Federn, 1: Flughaut. COLOR: R Verdeckung, G entlang, B Zufall oder Hautmitte, A Schaft.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int kind = 0;
uniform vec4 tint : source_color = vec4(0.93, 0.91, 0.86, 1.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 rp;
void vertex() { rp = VERTEX; }
void fragment() {
	float n = texture(noise_tex, rp.xy * 0.9).r;
	vec3 c = tint.rgb; float r = 0.7;
	if (kind == 0) {
		float barb = 0.5 + 0.5 * sin((UV.x + COLOR.a * 9.0 + COLOR.g * 90.0) * 1.0);
		c *= mix(0.80, 1.06, COLOR.b) * mix(0.90, 1.04, barb); c = mix(c, vec3(0.95, 0.80, 0.52), smoothstep(0.75, 1.0, COLOR.g) * 0.45); c = mix(c, c * 0.72, smoothstep(0.90, 1.0, COLOR.a) * 0.6);
		BACKLIGHT = c * 0.35;
	} else {
		float vein = smoothstep(0.05, 0.0, abs(texture(noise_tex, rp.xy * 0.55 + 0.3).g - 0.5));
		c = mix(c, c * 0.35, max(vein * 0.6, smoothstep(0.55, 1.0, COLOR.b) * 0.7)); c = mix(c, vec3(0.05, 0.035, 0.035), COLOR.a); c *= 0.8 + 0.4 * n; r = 0.48;
		BACKLIGHT = vec3(0.65, 0.12, 0.06) * (1.0 - COLOR.a) * (1.0 - vein * 0.5);
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = c * COLOR.r; ROUGHNESS = r; SPECULAR = 0.35; AO = COLOR.r;
}
