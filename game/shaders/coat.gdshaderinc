// Gemeinsame Grundlage von Unterwolle (fur) und langen Strähnen (strand): Farbe, Nässe, Schmutz und Leuchtzeichnung aus der Ruhelage.
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform float omg_night;
global uniform vec4 omg_glow : source_color;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D mark_tex : filter_linear_mipmap, repeat_disable;                                    // art/zeichen.py: links Flanke, rechts Stirn
instance uniform vec4 coat : source_color, instance_index(0) = vec4(0.27, 0.225, 0.19, 1.0);        // Grundfarbe
instance uniform vec4 belly : source_color, instance_index(1) = vec4(0.72, 0.68, 0.61, 1.0);        // Bauch und Gesicht
instance uniform vec4 stripe : source_color, instance_index(2) = vec4(0.075, 0.058, 0.052, 1.0);    // Rückenstreif und Mähne
instance uniform vec4 gene : instance_index(3) = vec4(1.0, 1.0, 0.5, 0.0);                           // Felllänge, Dichte, Musterung, Glanz
instance uniform vec4 state : instance_index(4) = vec4(0.0, 0.0, 0.0, 0.0);                          // Leuchten, Nässe, Schmutz, Frieren
// Aktiv nur an der Kreatur. Die beiden Berater teilen dieselbe Materialkette.
instance uniform vec4 spell : instance_index(9) = vec4(0.);
instance uniform vec2 breeze : instance_index(10) = vec2(0.);
instance uniform float lean : instance_index(13) = 0.;
instance uniform float ringel : instance_index(14) = 0.;
// Federweg des Kopfes, trockene Erde, Kreatur. Die Berater behalten ihre eigene Beleuchtung.
instance uniform vec4 pelage : instance_index(15) = vec4(0.);
vec3 mane(vec3 p){
	float long_hair = smoothstep(1.19,2.13,p.y)*(1.-smoothstep(-.68,.64,p.z));
	return vec3(-pelage.x,-pelage.y,.57*pelage.y)*long_hair;
}
vec3 sky_fibers(vec3 c,vec3 p,float tip,vec3 n,vec3 v,vec3 tangent,float up,float seed){
	if(pelage.w<.5) return vec3(0.);
	float edge = 1.-clamp(dot(n,v),.0,1.);
	float fine = 1.-abs(dot(v,tangent));
	float face = smoothstep(1.25,1.94,p.y)*(1.-smoothstep(-.91+.46*ringel,-.11,p.z));
	float light = (1.-.72*omg_night)*(.74+.26*up);
	vec3 ambient = mix(vec3(.69,.831,1.),vec3(1.,.672,.49),omg_infernal*.75);
	float tint = dot(c,vec3(.3,.58,.12));
	vec3 veil = sqrt(max(c,vec3(.0)))*(.076+.137*face)+ambient*(.009+.014*face);
	float rim = edge*edge*(.36+.64*tip)*(.61+seed*.49)*(.42+.64*fine*fine);
	return (veil+ambient*rim*(.104+.168*tint+.091*state.y))*light;
}
float brushed(vec3 p){
	if(breeze.x<.0) return breeze.x*smoothstep(1.7,2.1,p.y)*(1.-smoothstep(.0,.6,abs(p.z+.7)));
	return breeze.x*smoothstep(2.35,2.61,p.y)*(1.-smoothstep(.0,.54,abs(p.z+1.6-.61*ringel)));
}
vec3 element_light(vec3 p,float grain){
	if(spell.w<=.001) return vec3(0.);
	float fore=1.-smoothstep(-.77,-.32,p.z);
	float mask=fore*(1.-smoothstep(.22,.6,p.y))+smoothstep(1.86,2.19,-p.z)*(1.-smoothstep(2.02,2.24,p.y));
	float arc=.5+.5*sin(p.z*8.+p.y*6.-TIME*6.+grain*3.);
	return spell.rgb*spell.w*(mask*(.12+arc*grain*1.35)+.33*pow(arc,5.)*fore);
}
// z: Farbkanäle des Netzes (Verdeckung, Bauchton, Muster, Zeichenfläche), n: weiches Rauschen
vec3 coat_color(vec4 z, vec4 n) {
	float k = z.b * mix(0.35, 1.25, gene.z) * smoothstep(0.15, 0.75, n.r + z.b * 0.45);
	vec3 c = mix(coat.rgb, belly.rgb, clamp(z.g * 1.15 - 0.08 + (n.b - 0.5) * 0.22, 0.0, 1.0));
	if(ringel>.5) {
		k = clamp(.014+z.b+.19*(n.g-.5),0.,1.);
		c = mix(c,vec3(.008,.66,.68),smoothstep(.06,.68,z.a));
	}
	return mix(c, stripe.rgb, clamp(k, 0.0, 1.0) * (1.0 - z.g * 0.6));
}
// Alter (coat.a: 1 jung, 0 alt): Schnauze und Brauen ergrauen zuerst, dann einzelne Haare am ganzen Körper.
vec3 aged(vec3 c, vec3 p, vec4 n) {
	float old = 1. - coat.a;
	// Flaum und eine hellere, weichere Zeichnung nur bei Jungtieren.
	float cub = max(0.,pelage.w-1.);
	c = mix(c, c*.90+vec3(.097,.079,.062), cub*(.55+.45*n.g));
	if(old < .01) return c;
	float face = smoothstep(1.35,2.,p.y)*(1.-smoothstep(-1.62+.5*ringel,-.82+.5*ringel,p.z));
	float k = old*clamp(.2+.72*face+.42*(1.-smoothstep(.30,.60,n.r)),0.,.93);
	return mix(c, mix(vec3(dot(c,vec3(.3,.58,.12))),vec3(.56,.57,.6),.66), k);
}
// Witterung und Gesinnung; tip: 0 Wurzel, 1 Spitze
vec3 coat_state(vec3 c, float tip, float y, vec4 n) {
	c = mix(c, vec3(.32,.147,.05)*(.61+.51*tip),pelage.z*smoothstep(.22,.62,n.b+.39-y*.49)*.84);
	c = mix(c, c * 0.57, state.y); c = mix(c, vec3(.039,.027,.025)*(.7+tip), state.z*smoothstep(.22,.74,n.r+.5-y*.17));
	c = mix(c, vec3(.79,.86,1.)*(.67+.42*tip),state.w*smoothstep(.5,.91,n.r+tip*.3)*smoothstep(.33,2.51,y));
	c = mix(c, c * vec3(1.10, 1.07, 0.98) + 0.012, omg_divine); return mix(c, c * vec3(0.74, 0.55, 0.53), omg_infernal * 0.75);
}
// Leuchtzeichnung: x Kern, y Hof
vec2 coat_mark(vec3 p, float area) {
	if (area < 0.01) return vec2(0.0);
	if(ringel>.5) return vec2(area*.46,area*.24);
	vec2 u = p.y > 2.30 && abs(p.x) < 0.32 ? vec2(0.5 + (p.x + 0.4) / 0.8 * 0.5, -1.0 - p.z) : vec2((p.z + 1.5) / 3.0 * 0.5, (2.4 - p.y) / 2.2);
	return texture(mark_tex, u).rg * area;
}
vec3 coat_glow(vec2 m, float strand) {
	float beat = 0.86 + 0.14 * sin(TIME * 1.3); float power = (0.75 + state.x * 1.5) * mix(1.0, 1.5, max(omg_night, omg_infernal)) * beat; vec3 g = pow(omg_glow.rgb, vec3(2.3));
	g=mix(g*mix(.19,1.,omg_night),spell.rgb*1.14,spell.w);
	return (g * m.y * 0.26 * strand + g * m.x * mix(0.5, 2.3, strand)) * power;
}
