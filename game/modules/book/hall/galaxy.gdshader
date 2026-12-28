shader_type canvas_item;
// Lichtband hinter der Ahnenreihe. Eine Schicht über der vorhandenen Kuppel.
render_mode unshaded;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform float time;
uniform float appear;
float spark(vec2 xy, float grain, float seed) {
	vec2 cell=xy*grain;
	vec2 box=floor(cell);
	vec3 r=fract(vec3(box.xyx)*vec3(.1031,.11369,.13787)+seed);
	r+=dot(r,r.yzx+19.19);
	r=fract((r.xxy+r.yzz)*r.zyx);
	vec2 d=abs(fract(cell)-.15-r.xy*.7);
	float core=1.-smoothstep(.0,.13,length(d));
	float ray=max(0.,1.-d.x*25.-d.y*4.)+max(0.,1.-d.y*26.-d.x*5.);
	return step(.67,r.z)*(.68+.32*cos(time*(.5+r.y)+r.x*300.))*(core*.86+step(.976,r.z)*ray);
}
void fragment() {
	vec2 p=UV*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	vec2 v=vec2(p.x,p.y+.51*p.x-.098*sin(p.x*3.46));
	vec3 grain=texture(cloud,v*.79+vec2(time*.00066,0.)).rgb;
	vec3 wisps=texture(cloud,v*vec2(2.36,3.8)-vec2(.0,.00081*time)).rgb;
	float band=abs(v.y-.51*SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x-.075+(grain.b-.5)*.136);
	float haze=exp(-6.3*band)*smoothstep(.18,.92,grain.r*.72+.49*wisps.g);
	float stream=exp(-18.*band)*smoothstep(.33,.86,wisps.b+grain.g*.12);
	vec3 night=mix(vec3(.032,.038,.112),vec3(.096,.081,.224),grain.g);
	night+=mix(vec3(.18,.11,.44),vec3(.03,.41,.69),grain.b)*haze;
	night+=vec3(.42,.27,.25)*stream*.7;
	float points=spark(p,44.,.02)+.82*spark(p,77.,.61);
	night+=vec3(.96,.84,.64)*points*(.57+haze);
	float margin=smoothstep(.22,.46,UV.x)*(1.-smoothstep(.75,1.,UV.y));
	COLOR=vec4(mix(vec3(.029,.026,.097),night,margin),appear*(.82+.13*margin));
}
