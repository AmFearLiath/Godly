shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float shift = 0.0;
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float t = TIME * 0.9 + shift * 7.0;
	float n = texture(noise_tex, vec2(p.x * 0.28 + shift, p.y * 0.35 - t * 0.55)).r; float n2 = texture(noise_tex, vec2(p.x * 0.6 - shift, p.y * 0.7 - t * 0.9)).g;
	float w = (1.0 - p.y) * 0.75 * smoothstep(-0.02, 0.14, p.y); float d = 1.0 - smoothstep(w * 0.35, w + 0.02, abs(p.x + (n - 0.5) * p.y * 1.3)); d *= smoothstep(p.y * 0.95 - 0.35, p.y * 0.95 + 0.05, n * 0.65 + n2 * 0.45);
	ALBEDO = mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.82, 0.32), clamp(d * 1.3 - p.y * 0.8, 0.0, 1.0)) * d * 2.2; ALPHA = d;
}
