shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float clock;
void vertex(){
	float seed = float(INSTANCE_ID);
	float t = fract(seed*.4183+clock*(.082+.032*fract(seed*.611)));
	float phase = seed*1.832+clock*1.96;
	// Jede Blüte fällt in einer eigenen Ebene zwischen Kamera und Tal.
	float size = .053+.067*fract(seed*.772);
	vec3 p = VERTEX*size;
	p.z += .034*UV.x*UV.x;
	p.xz *= mat2(vec2(cos(phase),sin(phase)),vec2(-sin(phase),cos(phase)));
	p.xy *= mat2(vec2(cos(phase*.62),sin(phase*.62)),vec2(-sin(phase*.62),cos(phase*.62)));
	p.x += -9.2+5.33*fract(seed*.751)+2.71*t+sin(t*12.+seed)*.67;
	p.y += 5.55-t*10.8+.31*sin(seed+t*19.);
	p.z -= 10.1+4.3*fract(seed*.516);
	VERTEX=p;
	COLOR.a=smoothstep(.04,.21,t)*(1.-smoothstep(.73,.97,t));
}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float form=length(p*vec2(1.47-.28*p.y,1.))+.16*exp(-abs(p.x)*10.);
	ALPHA=COLOR.a*(1.-smoothstep(.86,1.,form));
	ALBEDO=mix(vec3(.77,.106,.192),vec3(1.79,1.11,1.22),UV.y);
}
