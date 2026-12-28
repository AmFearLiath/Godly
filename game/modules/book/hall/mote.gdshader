shader_type spatial;
// Lichtpunkte: jeder steht für Gläubige. Sie steigen in weiten Bahnen zu der Stufe auf, die der Gott erreicht hat.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform vec3 tint : source_color = vec3(1., .82, .45);
varying float life;
void vertex() {
	vec4 r = INSTANCE_CUSTOM; float t = fract(r.x + clock * (.035 + .03 * r.y)); float a = r.z * 6.283 + t * (3. + 4. * r.w);
	float wide = mix(2.6 + r.y * 2., .25 + .5 * r.w, t * t); vec3 o = vec3(cos(a) * wide, -1.8 + t * 5.4, sin(a) * wide * .6);
	life = smoothstep(0., .15, t) * smoothstep(1., .7, t) * (.6 + .4 * sin(clock * 3. + r.w * 40.));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1., 0., 0., 0.), vec4(0., 1., 0., 0.), vec4(0., 0., 1., 0.), MODEL_MATRIX * vec4(o, 1.));
	VERTEX = (inverse(mat3(VIEW_MATRIX)) * VERTEX) * (.6 + r.w);
}
void fragment() { float d = length(UV * 2. - 1.); ALBEDO = tint * (exp(-d * 5.) * 2.6 + smoothstep(.22, .0, d) * 2.) * life; ALPHA = smoothstep(1., .6, d); }
