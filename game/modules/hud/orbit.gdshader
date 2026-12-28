shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform vec4 tint:source_color;
uniform bool calm;
void fragment() {
	vec2 p = UV * 2. - 1.;
	float d = length(p);
	if(d < .66 || d > .99) discard;
	float t = calm ? .0 : TIME;
	float a = atan(p.y,p.x);
	float outer = abs(d-.866);
	float orbit = abs(d-.812);
	float rays = abs(fract(a*18./6.2831853-.018*t+.5)-.5);
	float rune = abs(orbit-.021)+.4*rays;
	float passage = pow(max(.0,cos(a*3.+t*.55)),24.);
	float wire = .4*(1.-smoothstep(.0,.009,outer)) + .7*(1.-smoothstep(.0,.01,orbit));
	float star = 1.-smoothstep(.004,.023,abs(orbit)+.37*rays);
	float tail = .66*exp(-abs(d-.838)*26.)*passage;
	float stop = .34*(1.-smoothstep(.0,.011,abs(rune-.026)));
	ALBEDO = mix(tint.rgb*1.52,vec3(1.6,1.52,.91),star+.11*passage);
	ALPHA = wire+star+tail+stop;
}
