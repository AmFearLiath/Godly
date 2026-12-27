shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
instance uniform float strength = 1.;
instance uniform bool calm = false;
varying vec2 stern;

void vertex(){
	// Höhe und Dämpfung wie auf dem Meer. Beide Kämme lösen sich zum Heck hin auf.
	vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	stern = vec2(VERTEX.x,11.5-VERTEX.z);
	float deep = max(abs(p.x),abs(p.y))>omg_map.x-6.?1.:clamp(-height_at(p)/8.,0.,1.);
	float w = sin(p.x*.11+TIME*.9)*.16+sin(p.y*.17-TIME*1.1+p.x*.05)*.13+sin((p.x+p.y)*.31+TIME*1.7)*.05;
	float d = stern.y;
	float crest = abs(stern.x)-.24*d-.62*(1.-exp(-d));
	VERTEX.y = w*deep+.085+.21*strength*exp(-abs(crest)*3.-d*.18);
}
void fragment(){
	float t = calm?0.:TIME;
	float d = stern.y;
	float x = abs(stern.x);
	vec2 q = vec2(stern.x,d);
	vec3 lace = texture(omg_noise,q*vec2(.32,.23)-vec2(.04,.44)*t).rgb;
	vec3 spray = texture(omg_noise,q*vec2(1.67,.88)-vec2(.0,1.45)*t).rgb;
	float crest = x-.24*d-.62*(1.-exp(-d))+(lace.r-.5)*(.35+d*.06);
	float width = .24+.059*d;
	float line = 1.-smoothstep(.0,width,abs(crest));
	float second = 1.-smoothstep(.0,.63*width,abs(crest+width*1.48));
	float wake = (1.-smoothstep(.12,1.97,x))*smoothstep(8.,11.,d);
	float lather = (line+.56*second+.72*wake)*(.46+lace.b)+.66*spray.b+.48*lace.g;
	float foam = smoothstep(.82,1.57,lather)*min(1.,line+second+wake);
	float trail = smoothstep(.32,1.96,d)*(1.-smoothstep(4.,22.8,d))*(1.-smoothstep(5.1,6.45,x));
	ALBEDO = mix(vec3(.085,.46,.54),vec3(.84,.95,1.),foam);
	ROUGHNESS = .64;
	ALPHA = strength*trail*min(1.,foam*.86+.15*(line+wake))*(.48+.52*smoothstep(.22,.74,spray.g));
}
