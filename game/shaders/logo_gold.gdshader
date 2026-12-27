shader_type spatial;
// Rahmen: altes Gold, unten der blaue Kristall, die rechte Medaillonhälfte in dunklem Rot.
render_mode specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 rp;
void vertex() { rp = VERTEX; }
void fragment() {
	float n = texture(noise_tex, rp.xy * 0.8 + rp.z).r; vec3 c = mix(vec3(0.50, 0.27, 0.08), vec3(1.0, 0.70, 0.30), smoothstep(0.25, 0.65, n) * COLOR.r);
	c = mix(c, vec3(0.34, 0.03, 0.03), COLOR.b); c = mix(c, vec3(0.10, 0.38, 0.95), COLOR.g);
	ALBEDO = c * mix(0.3, 1.0, COLOR.r); METALLIC = mix(1.0, 0.35, max(COLOR.g, COLOR.b)); ROUGHNESS = mix(mix(0.42, 0.24, n), 0.08, COLOR.g); AO = COLOR.r;
	EMISSION = vec3(0.08, 0.35, 1.0) * COLOR.g * (0.7 + 0.3 * sin(TIME * 1.3)) + vec3(1.0, 0.5, 0.12) * 0.05;
}
