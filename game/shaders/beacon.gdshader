shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lichtsäule: unten hell, nach oben und zu den Rändern hin verlöschend.
instance uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.3, 0.3);
uniform float still = 0.0;
varying float up;

void vertex() {
	up = VERTEX.y / 70.0 + 0.5;
}

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float wave = mix(0.82 + 0.18 * sin(up * 26.0 - TIME * 2.6), 1.0, still);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * edge * pow(1.0 - up, 1.5) * wave;
}
