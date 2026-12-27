shader_type canvas_item;
uniform float level;
uniform bool still;
uniform vec4 hue : source_color;
void fragment(){
	vec2 p = UV*2.-1.;
	float d = length(p);
	float t = still ? 0. : TIME*1.7;
	float y = p.y-1.+2.*level+sin(3.14159*level)*(.046*sin(5.*p.x+t)+.021*sin(9.*p.x-t));
	vec3 c = vec3(.026,.06,.135)+hue.rgb*(.18*d*d+.76*smoothstep(-.018,.018,y));
	c += hue.rgb*.72*exp(-19.*abs(y));
	c *= 1.-.73*smoothstep(.71,.99,d);
	c += .51*pow(max(0.,1.-length((p+vec2(.31,.55))*vec2(1.,1.87))),3.);
	c += .59*exp(-85.*abs(length(p+.048)-.77))*smoothstep(.0,.48,-p.y);
	COLOR = vec4(c,1.-smoothstep(.96,1.,d));
}
