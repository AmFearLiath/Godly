shader_type canvas_item;
// Ein einziger Zeichenbefehl für Goldfassung, Stein, Licht und beide Plaketten.
uniform vec4 hue : source_color;
uniform bool cost;
uniform bool locked;
uniform bool active;
uniform bool hover;
uniform float radius = 41.;
float mask(float s) { return 1.-smoothstep(-.65,.65,s); }
void fragment(){
	vec2 p = (UV-.5)*(radius+11.)*2.;
	float r = length(p);
	float edge = r-radius;
	float a = atan(p.y,p.x+.0001);
	float gold = .55+.21*cos(a*3.+1.2)+.18*cos(a-4.3)+.08*cos(a*12.);
	vec3 bronze = vec3(.32,.147,.05);
	vec3 metal = mix(bronze,vec3(1.16,1.02,.58),gold);
	vec3 lip = locked ? vec3(.43,.39,.36) : (active ? hue.rgb : metal);
	vec3 slate = vec3(.037,.064,.125);
	vec3 color = slate+hue.rgb*pow(max(0.,1.-r/radius),1.26)*(locked?.06:(active||hover?.83:.44));
	color = mix(color,lip*.79,mask(abs(edge+5.8)-.47)*smoothstep(.0,.13,abs(sin(a*6.))));
	color = mix(color,lip,mask(length(vec2(edge+5.8,sin(a*6.)*radius/6.))-1.22));
	color = mix(color,bronze*.52,mask(-edge-3.85));
	color = mix(color,lip,mask(abs(edge+1.6)-1.7));
	color += vec3(.5,.4,.29)*mask(abs(edge+2.9)-.38);
	float alpha = mask(edge-1.);
	if(active || hover){
		color += hue.rgb*.36*mask(abs(edge+1.)-2.);
		color = mix(color,hue.rgb,mask(abs(edge-2.6)-.84));
		alpha = max(alpha,.8*mask(abs(edge-2.6)-.84));
		float gem = dot(abs(p+vec2(.0,radius)),vec2(1.2,1.));
		color = mix(color,lip,mask(gem-10.));
		color = mix(color,hue.rgb*(.94+.34*sign(-p.x)),mask(gem-7.));
		alpha = max(alpha,mask(gem-10.));
	}
	if(cost){
		vec2 base = abs(p-vec2(.0,radius-9.));
		float plaque = max(max(base.x-21.,base.y-11.),base.x+base.y*.55-21.);
		float key = length(p+vec2(radius-10.,radius-11.))-12.;
		float k = min(plaque,key);
		alpha = max(alpha,mask(k));
		color = mix(color,lip,mask(k));
		color = mix(color,slate,mask(k+1.7));
	}
	float shadow = .66*mask(length(p-vec2(0.,2.8))-radius-3.5);
	COLOR = vec4(mix(vec3(.016,.017,.041),color,alpha),max(alpha,shadow));
}
