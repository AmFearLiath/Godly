shader_type canvas_item;
uniform float strength=0.;
void fragment(){
	vec2 q=(UV-vec2(.63,.98))*vec2(1.76,1.);
	float ring=(length(q)-.727)*11.;
	vec3 light=.5+.5*cos(ring*3.1+vec3(.0,2.1,4.2));
	COLOR=vec4(.19+.81*light,.225*strength*(1.-smoothstep(.02,1.,abs(ring)))*(1.-smoothstep(.26,.65,UV.y)));
}
