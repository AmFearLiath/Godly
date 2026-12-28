shader_type canvas_item;
// Ein einziger Zeichenbefehl für Goldfassung, Stein, Licht und beide Plaketten.
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
global uniform vec4 omg_gold : source_color;
uniform bool calm;
uniform vec4 base : source_color;
uniform vec4 hue : source_color;
uniform bool cost;
uniform bool numbered = true;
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
	vec3 bronze = omg_gold.rgb*.44;
	vec3 metal = mix(bronze,vec3(1.16,1.02,.58),gold);
	vec3 lip = locked ? vec3(.43,.39,.36) : (active ? hue.rgb : metal);
	vec3 slate = base.rgb;
	float t = calm ? 0. : TIME;
	float shine = pow(max(0.,cos(a*3.+t)),8.)*omg_divine;
	float thorn = pow(max(0.,sin(a*8.+1.57)),8.)*omg_infernal;
	edge-=thorn*8.+omg_divine*2.*sin(12.*a);
	lip+=omg_glow.rgb*(.49*shine+omg_infernal*.29*sin(a*5.+t*3.));
	// Lapislazuli mit einem konkaven Lichtsaum und einem bewegten Reflex.
	float gemlight=1.-smoothstep(0.,radius*.84,length(p+vec2(.26,.41)*radius));
	slate+=vec3(.014,.047,.09)*gemlight;
	vec3 color = slate+hue.rgb*pow(max(0.,1.-r/radius),1.26)*(locked?.06:(active||hover?.83:.44));
	color = mix(color,lip*.79,mask(abs(edge+5.8)-.47)*smoothstep(.0,.13,abs(sin(a*6.))));
	color = mix(color,lip,mask(length(vec2(edge+5.8,sin(a*6.)*radius/6.))-1.22));
	color = mix(color,bronze*.52,mask(-edge-3.85));
	color = mix(color,lip,mask(abs(edge+1.6)-1.7));
	color += vec3(.5,.4,.29)*mask(abs(edge+2.9)-.38);
	color+=pow(max(.0,cos(a*2.-.7-t*.26)),13.)*vec3(.22,.255,.29)*mask(abs(edge+4.)-1.1);
	float alpha = mask(edge-1.);
	color+=omg_glow.rgb*mask(abs(edge+9.)-1.1)*(.51*omg_divine+.18*omg_infernal);
	color+=omg_glow.rgb*omg_infernal*pow(max(0.,sin(a*13.+r*.24)),21.)*.36*smoothstep(radius*.67,radius,r);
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
		vec2 plaque_uv = abs(p-vec2(.0,radius-9.));
		float plaque = max(max(plaque_uv.x-21.,plaque_uv.y-11.),plaque_uv.x+plaque_uv.y*.55-21.);
		float key = length(p+vec2(radius-10.,radius-11.))-12.;
		float k = numbered ? min(plaque,key) : plaque;
		alpha = max(alpha,mask(k));
		color = mix(color,lip,mask(k));
		color = mix(color,slate,mask(k+1.7));
	}
	float shadow = .66*mask(length(p-vec2(0.,2.8))-radius-3.5);
	COLOR = vec4(mix(vec3(.016,.017,.041),color,alpha),max(alpha,shadow));
}
