shader_type spatial;
// Leuchtendes: Edelsteine, Heiligenschein, Glut.
render_mode unshaded, cull_back, shadows_disabled;
uniform float clock;
uniform vec4 hue : source_color = vec4(1.);
instance uniform vec4 tint : source_color = vec4(1.);
instance uniform float power = 1.;
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0., 1.);
	float spark = pow(clamp(dot(NORMAL, normalize(vec3(-.35, .6, .72))), 0., 1.), 26.);
	vec3 c = hue.rgb * tint.rgb;
	ALBEDO = (c * mix(1.35, .42, f * f) + vec3(1.) * (spark * .8 + pow(1. - f, 5.) * .25)) * power * (1. + .07 * sin(clock * 2.1 + VERTEX.x * 3.));
}
