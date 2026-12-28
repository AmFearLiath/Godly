shader_type spatial;
render_mode diffuse_burley,specular_disabled;
uniform sampler2D flecks:filter_linear_mipmap,repeat_enable;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 uv=local.xz+local.y*vec2(.39,.115);
	float a=texture(flecks,uv*.729).b;
	float b=texture(flecks,uv*4.37).r;
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	float green=step(tint.r*.984,tint.g);
	tint*=mix(vec3(.84,.72,.56),vec3(.39,.56,.47),green);
	float shadow=1.-.49*(1.-smoothstep(.85,1.94,length(vec2(abs(local.x)-3.13,local.z))));
	ALBEDO=tint*(.42+.69*a+.44*b)*shadow;
	ROUGHNESS=.88;
}
