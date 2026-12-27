shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float shift;
uniform float clock;
void fragment() {
	float y = 1.-UV.y;
	float t = clock + shift;
	vec2 p = vec2(UV.x*2.-1.,y);
	vec2 wind = texture(noise_tex,vec2(p.x*.22+shift, y*.6-t*.86)).rg-.5;
	float x = abs(p.x + (.12*sin(t*8.+y*4.)+.58*wind.x)*y);
	float shape = .73*pow(max(0.,1.-y),1.42)+wind.y*.38;
	float flame = smoothstep(-.05,.075,shape-x);
	float heat = clamp((shape-x)*2.1,0.,1.);
	vec3 c = mix(vec3(1.3,.014,.002),vec3(2.4,.28,.009),heat);
	ALBEDO = mix(c,vec3(3.1,1.3,.09),smoothstep(.7,1.,heat));
	ALPHA = flame*smoothstep(.0,.13,y)*(1.-smoothstep(.7,1.,y));
}
