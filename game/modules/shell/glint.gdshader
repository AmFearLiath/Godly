shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
void fragment() {
	vec2 p = abs(UV*2.-1.);
	float k = exp(-12.*length(p))+.4*exp(-min(p.x,p.y)*25.)*(1.-smoothstep(0.,1.,length(p)));
	ALBEDO = vec3(7.,4.,.55)*k;
	ALPHA = 1.;
}
