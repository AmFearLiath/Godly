shader_type canvas_item;
// Die Welt tritt zurück, solange das Buch offen ist: unscharf, dunkler, zum Rand hin fast schwarz.
uniform sampler2D view : hint_screen_texture, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec3 c = textureLod(view, SCREEN_UV, 2.6).rgb * .6 + textureLod(view, SCREEN_UV, 4.2).rgb * .4;
	float rim = smoothstep(.25, .85, length((UV - .5) * vec2(1.15, 1.)));
	COLOR = vec4(mix(c * .6, vec3(.02, .025, .06), rim * .6), 1.) * vec4(vec3(1.), COLOR.a);
}
