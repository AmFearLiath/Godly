shader_type spatial;
// Stein des Saals. Gütig: heller Marmor mit Goldadern. Schrecklich: Obsidian mit glühenden Rissen.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform float omg_divine;
global uniform float omg_infernal;
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float clock;
uniform float rank;
uniform float polish = .34;
varying vec3 at;
varying vec3 up;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; up = (MODEL_MATRIX * vec4(NORMAL, 0.)).xyz; }
void fragment() {
	vec4 a = texture(tex_a, UV), n = texture(tex_n, UV);
	vec3 w = abs(up); vec2 p = w.y > .6 ? at.xz : w.x > w.z ? at.zy : at.xy;
	vec2 bend = texture(omg_noise, p * .07).rg - .5;
	float v1 = abs(texture(omg_noise, p * .085 + bend * .35).b - .5), v2 = abs(texture(omg_noise, p * .23 + bend * .6 + .3).r - .5);
	float vein = smoothstep(.030, .0, v1) + smoothstep(.022, .0, v2) * .45, soft = smoothstep(.16, .0, v1);
	vec3 good = a.rgb * vec3(.80, .81, .89) * mix(vec3(1.), vec3(.80, .76, .80), soft * .55);
	vec3 mid = a.rgb * vec3(.88, .81, .72) * mix(vec3(1.), vec3(.66, .60, .62), soft * .6);
	vec3 bad = vec3(.052, .040, .062) * (.6 + a.r * .7) + vec3(.03, .015, .04) * soft;
	vec3 c = mix(mix(mid, good, omg_divine), bad, omg_infernal) * COLOR.rgb;
	float gold = vein * (1. - omg_infernal);
	c = mix(c, vec3(.80, .54, .20), gold * .62);
	float fault=1.-smoothstep(.003,.009,v1);
	c*=1.-.59*fault*(1.-smoothstep(.0,3.,rank))*(1.-step(.035,abs(at.y)));
	ALBEDO = c; METALLIC = gold * .7;
	ROUGHNESS = clamp(mix(polish, .16, omg_infernal) + (n.b - .5) * .2, .05, 1.);
	NORMAL_MAP = vec3(n.rg, 1.); NORMAL_MAP_DEPTH = .5;
	AO = COLOR.a; AO_LIGHT_AFFECT = .5; SPECULAR = .5;
	float beat = .72 + .28 * sin(clock * .9 + at.x * .7 + at.z);
	float edge = pow(clamp(1. - dot(NORMAL, VIEW), 0., 1.), 3.);
	EMISSION = vec3(1.7, .20, .015) * vein * omg_infernal * beat + mix(vec3(.05, .043, .035), vec3(.10, .015, .01), omg_infernal) * edge;
}
