shader_type spatial;
render_mode cull_disabled, specular_disabled;
instance uniform float alarm = 1.0;
instance uniform bool calm = false;
varying vec3 plumage;
void vertex(){
	float sea = INSTANCE_CUSTOM.w;
	float seed = INSTANCE_CUSTOM.x;
	float t = TIME*(calm?0.12:1.0);
	float rise = calm?0.:sin(3.14159*alarm);
	float angle = seed*1.47+t*(.21+sea*.048)+rise*.76;
	float reach = 3.6+INSTANCE_CUSTOM.y*1.4+sea*4.1+rise*12.;
	float flap = sin(t*(sea>.5?6.2:18.1)+seed*31.);
	float wing = smoothstep(.065,.41,abs(VERTEX.x));
	plumage = mix(vec3(.024,.043,.081),vec3(.94,.88,.72),sea)*(1.-.94*wing);
	VERTEX.y += flap*wing*(.16+.11*rise);
	VERTEX.x *= 1.-.23*abs(flap)*wing;
	VERTEX *= .64+.85*sea;
	mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
	VERTEX.xz=turn*(VERTEX.xz-vec2(reach,0.));
	VERTEX.y += 6.7+INSTANCE_CUSTOM.z*.68+1.6*sin(angle*2.3+seed)+rise*(12.+seed*2.);
}
void fragment(){ ALBEDO=plumage; }
