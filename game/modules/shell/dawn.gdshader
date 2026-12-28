shader_type canvas_item;
render_mode unshaded;
uniform sampler2D valley : source_color,filter_linear_mipmap,repeat_disable;
void fragment(){
	vec2 p=UV*vec2(.65,.716)+vec2(.128,.091);
	vec3 sky=textureLod(valley,p,2.4).rgb;
	vec2 d=(UV-vec2(.5,.32))*vec2(1.75,1.);
	float r=length(d);
	sky=mix(sky*vec3(1.,.839,.72),vec3(.923,.58,.322),.28);
	sky+=vec3(.63,.39,.135)*exp(-r*5.);
	sky+=vec3(1.,.91,.54)*(1.-smoothstep(.049,.054,r));
	sky*=.48+.52*smoothstep(0.,.236,UV.y);
	sky*=1.-.6*smoothstep(.71,.986,UV.y);
	COLOR=vec4(sky,1.);
}
