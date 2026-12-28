shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D triptych : source_color, filter_linear_mipmap, repeat_disable;
global uniform float omg_infernal;
global uniform float omg_divine;
void fragment() {
	vec2 p = (UV-.5)*vec2(2.,2.46);
	float d = length(vec2(p.x,min(p.y+.12,0.)));
	float trim = max(d, p.y-.21);
	if(trim>1.) discard;
	float r = clamp(UV.x,.019,.981);
	vec3 day = texture(triptych,vec2(r/3.,UV.y)).rgb;
	vec3 mist = texture(triptych,vec2((1.+r)/3.,UV.y)).rgb;
	vec3 dusk = texture(triptych,vec2((2.+r)/3.,UV.y)).rgb;
	vec3 paint = mix(mix(mist,day,omg_divine),dusk,omg_infernal);
	vec3 rim = mix(vec3(.33,.145,.05),vec3(1.,.79,.39),.5+.5*cos(trim*245.));
	float jewel = step(.58,cos(atan(p.y+.12,p.x)*23.))*step(.967,trim);
	ALBEDO=mix(paint*.86,rim+vec3(.23,.41,.38)*jewel,smoothstep(.936,.94,trim));
}
