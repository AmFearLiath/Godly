shader_type spatial;
// Leuchtender Wirbel in der Mitte des großen O.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float glow = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
	float arm = 0.5 + 0.5 * cos(a * 6.0 + log(max(r, 0.02)) * 5.0 - TIME * 0.8); float n = texture(noise_tex, vec2(a / TAU + 0.5, r * 0.4 - TIME * 0.05)).r;
	float body = pow(arm, 5.0) * smoothstep(0.92, 0.35, r) * smoothstep(0.04, 0.2, r) + smoothstep(0.35, 0.0, r) * 0.9 + smoothstep(1.0, 0.0, r) * 0.28 * n;
	ALBEDO = vec3(1.0, 0.56, 0.14) * body * 2.4 * glow; ALPHA = smoothstep(1.0, 0.85, r);
}
