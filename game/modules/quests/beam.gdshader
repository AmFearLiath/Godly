shader_type spatial;
// Lichtsäule über dem Ziel einer Aufgabe: unten kräftig, nach oben auslaufend, von nah durchsichtig.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.4, 1.0);
varying float up;
varying float far;
void vertex() { up = 1.0 - UV.y * 2.0; float d = distance(CAMERA_POSITION_WORLD, NODE_POSITION_WORLD); far = smoothstep(20.0, 90.0, d); VERTEX.xz *= 1.0 + d * 0.004; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float filigree = pow(max(0.,cos(UV.x*37.699+up*32.-TIME*1.35)),14.);
	float run = .23 + .17*sin(up*24.-TIME*2.6)+.85*filigree;
	run *= smoothstep(.0,.11,up);
	ALBEDO = tint.rgb * edge * run * pow(max(1.0 - up * 2.0, 0.0), 1.4) * mix(0.32, 1.75, far);
}
