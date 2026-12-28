shader_type canvas_item;
uniform vec4 tint : source_color;
uniform bool locked;
uniform bool calm;
uniform float crop=.78;
void fragment() {
	vec2 p = abs(UV*2.-1.);
	float t=calm?0.:TIME;
	float rim=pow(p.x,2.1)+pow(p.y,2.0);
	float edge=sqrt(rim);
	float shine=pow(abs(cos(atan(UV.x-.5,UV.y-.5)*2.-t*.52)),26.);
	vec3 art=texture(TEXTURE,vec2(UV.x,(UV.y-.5)*crop+.5)).rgb;
	float v=dot(art,vec3(.22,.64,.14));
	if(locked) art=mix(vec3(.029,.049,.18)+vec3(.56,.63,.87)*v,art,.31);
	art*=1.-smoothstep(.59,.95,edge)*.49;
	float gold=(1.-smoothstep(.005,.021,abs(edge-.924)))+(1.-smoothstep(.0,.009,abs(edge-.967)))*.89;
	vec3 leaf=mix(vec3(.89,.51,.17),vec3(1.,.925,.67),.4+.3*sin(24.*UV.x)+.33*shine);
	art=mix(art,leaf,gold);
	art+=tint.rgb*(.18+.65*shine)*exp(-45.*abs(edge-.925));
	COLOR=vec4(art,1.-smoothstep(.971,1.005,edge));
}
