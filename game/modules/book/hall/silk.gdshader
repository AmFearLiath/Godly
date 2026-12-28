shader_type spatial;
render_mode cull_disabled,shadows_disabled;
uniform bool ruin;
uniform float clock;
varying vec3 local;
void vertex(){
	local=VERTEX;
	float gain=smoothstep(.0,4.7,5.8-VERTEX.y);
	VERTEX.z+=.28*gain*sin(clock*1.6+VERTEX.y*1.45+VERTEX.x*1.33);
	VERTEX.x+=.19*gain*sin(clock*1.11+VERTEX.y+VERTEX.x*.59);
}
void fragment(){
	vec3 dye=ruin?vec3(.36,.012,.029):vec3(.98,.92,.78);
	float braid=step(.73,cos(14.*local.x+1.4*local.y));
	ALBEDO=mix(dye,vec3(.88,.52,.11),braid*smoothstep(4.7,5.7,local.y));
	ROUGHNESS=.72;
	EMISSION=ALBEDO*.21;
}
