shader_type spatial;
// Sterne des Pfads zwischen den Inseln. INSTANCE_CUSTOM: Lage auf der Strecke, Größe, Zufall, Strecke offen (0 oder 1).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
varying vec4 data;
void vertex() {
	data = INSTANCE_CUSTOM;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1., 0., 0., 0.), vec4(0., 1., 0., 0.), vec4(0., 0., 1., 0.), MODEL_MATRIX[3]);
	VERTEX *= data.y * (1. + .35 * sin(clock * (1. + data.z * 2.) + data.z * 40.));
}
void fragment() {
	vec2 p = UV * 2. - 1.; float d = length(p);
	float ray = max(0., 1. - abs(p.x * p.y) * 60.) * exp(-d * 4.5);
	float run = pow(max(0., cos((data.x - clock * .16) * 6.283)), 24.);
	vec3 tint = mix(vec3(.35, .45, .95) * .5, vec3(1., .84, .50) * (1. + 1.6 * run), data.w);
	float core = clamp(exp(-d * 6.) * 1.8 + ray * .9, 0., 1.);
	ALBEDO = mix(tint * 1.5, vec3(2.2, 2.1, 1.9), core * core); ALPHA = core * mix(.55, 1., data.w);
}
