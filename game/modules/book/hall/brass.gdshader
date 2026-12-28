shader_type spatial;
// Gefasstes Gold; mit der Gesinnung wird es zu Weißgold oder glühender Bronze.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
global uniform float omg_divine;
global uniform float omg_infernal;
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec4 a = texture(tex_a, UV * 1.4), n = texture(tex_n, UV * 1.4);
	vec3 c = mix(mix(vec3(1., .66, .26), vec3(1., .77, .40), omg_divine), vec3(.80, .29, .10), omg_infernal);
	ALBEDO = c * mix(.78, 1.12, a.r) * COLOR.rgb; METALLIC = .92; ROUGHNESS = .20 + a.g * .14;
	NORMAL_MAP = vec3(n.rg, 1.); NORMAL_MAP_DEPTH = .35; AO = COLOR.a; AO_LIGHT_AFFECT = .6;
	float edge = pow(clamp(1. - dot(NORMAL, VIEW), 0., 1.), 2.);
	EMISSION = c * (.045 + .30 * edge);
}
