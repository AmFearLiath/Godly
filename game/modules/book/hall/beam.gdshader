shader_type spatial;
// Lichtsäule und Sonnenstrahlen, nach außen weich.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1., .85, .55);
uniform float power = .5;
uniform float clock;
void fragment() {
	float x = abs(UV.x * 2. - 1.), n = texture(omg_noise, vec2(UV.x * .35 + clock * .008, .3 + clock * .002)).r;
	ALBEDO = tint * pow(clamp(1. - x, 0., 1.), 1.6) * smoothstep(0., .25, UV.y) * smoothstep(1., .55, UV.y) * power * (.45 + 1.1 * n);
}
