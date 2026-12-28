shader_type canvas_item;
// Runde Ecken, feine Metallkante und ein Hauch Randschatten um den Ausblick.
uniform vec2 extent = vec2(400., 200.);
uniform vec4 rim : source_color = vec4(.9, .7, .3, 1.);
void fragment() {
	vec2 half_ = extent * .5;
	vec2 q = abs(UV * extent - half_) - half_ + 14.;
	float d = length(max(q, vec2(0.))) + min(max(q.x, q.y), 0.) - 14.;
	vec3 c = texture(TEXTURE, UV).rgb;
	vec2 v = UV * 2. - 1.;
	c *= 1. - .34 * smoothstep(.55, 1.35, length(v));
	c = mix(c, rim.rgb, smoothstep(-3.6, -2.4, d));
	COLOR = vec4(c, 1. - smoothstep(-1., .4, d));
}
