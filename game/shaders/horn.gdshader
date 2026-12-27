shader_type spatial;
// Horn, Krallen, Nase, Zunge und Zähne. mode: 0 Horn, 1 Nase und Zunge, 2 Zahn.
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D skin_n : filter_linear_mipmap, repeat_enable;
uniform int mode = 0;
varying vec3 rp;
void vertex() { rp = CUSTOM0.xyz; }
void fragment() {
	float n = texture(noise_tex, rp.zy * 1.1 + rp.x).r, m = texture(noise_tex, vec2(rp.y * 6.0, rp.x + rp.z) * 0.9).g;
	if (mode == 0) { vec3 c = mix(vec3(0.17, 0.115, 0.075), vec3(0.42, 0.33, 0.235), n * 0.7 + m * 0.4); c = mix(c, vec3(0.045, 0.036, 0.034), COLOR.g * 0.85); c = mix(c, c * vec3(1.35, 1.2, 0.95), omg_divine * 0.6); c = mix(c, vec3(0.045, 0.030, 0.030), omg_infernal * 0.75); ALBEDO = c * mix(0.5, 1.0, COLOR.r); ROUGHNESS = 0.36 + 0.2 * m; SPECULAR = 0.5; EMISSION = omg_glow.rgb * omg_infernal * step(rp.y, 1.0) * smoothstep(0.52, 0.60, m) * 1.4; }
	else if (mode == 1) { vec4 t = texture(skin_n, rp.xy * 9.0); vec3 nose = vec3(0.018, 0.015, 0.017); vec3 tongue = mix(vec3(0.50, 0.135, 0.135), vec3(0.62, 0.22, 0.20), n); ALBEDO = mix(tongue, nose, COLOR.g); ROUGHNESS = mix(0.36, 0.27 + 0.2 * t.b, COLOR.g); SPECULAR = 0.55; NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(t.rg * 2.0 - 1.0, 0.0, 0.0)).xyz * 0.25); }
	else { ALBEDO = mix(vec3(0.74, 0.67, 0.52), vec3(0.86, 0.82, 0.72), n); ROUGHNESS = 0.22; SPECULAR = 0.6; }
}
