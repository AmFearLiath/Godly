shader_type canvas_item;
// Dunkle Fläche der Hauptkarten: oben ein Hauch Licht, unten tiefer, dazu feiner Sternenstaub.
uniform vec2 extent = vec2(400., 200.);
uniform vec4 glow : source_color = vec4(.38, .72, 1., 1.);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = at / max(extent, vec2(1.));
	float edge = step(.45, max(COLOR.r, COLOR.g));
	float light = exp(-pow(length((q - vec2(.18, -.1)) * vec2(1., 1.35)), 2.) * 2.2);
	float mist = texture(grain, at * .0017).r;
	vec2 cell = floor(at / 11.);
	vec2 r = fract(sin(vec2(dot(cell, vec2(12.7, 311.7)), dot(cell, vec2(269.5, 83.3)))) * 4358.5);
	float star = step(.968, r.x) * smoothstep(1.5, .3, length(fract(at / 11.) * 11. - 2. - r * 7.)) * (.25 + .5 * r.y);
	vec3 c = COLOR.rgb * (1.06 - .34 * q.y) + glow.rgb * (light * .17 + (mist - .5) * .05 + star * .5);
	COLOR = vec4(mix(c, COLOR.rgb, edge), COLOR.a);
}
