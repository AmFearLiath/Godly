shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Lichtsäule: unten hell, nach oben und zu den Rändern hin verlöschend.
instance uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.3, 0.3);
uniform float still = 0.0;
varying float up;

void vertex() {
	up = VERTEX.y / 70.0 + 0.5;
}

void fragment() {
	float face = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float core = pow(face, 20.0);
	float veil = face * face;
	float lift = mix(0.78 + 0.22 * sin(up * 19.0 - TIME * 1.8), 1.0, still);
	float fade = 1.0 - smoothstep(0.0, 1.0, up);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.9, 0.65), core * 0.52);
	ALPHA = tint.a * fade * (veil * 0.68 * lift + core * 1.42);
}
