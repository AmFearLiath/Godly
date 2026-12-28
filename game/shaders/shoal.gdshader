shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "ground.gdshaderinc"
uniform bool calm;
instance uniform float bite=1.;
varying vec3 tone;
varying float leap;

void vertex(){
	float id = float(INSTANCE_ID);
	float t = calm ? 0. : TIME;
	float a = t*.57+id*.058;
	vec2 dir = vec2(cos(a),-sin(a));
	vec2 side = vec2(-dir.y,dir.x);
	vec2 at = side*(3.46+sin(id*2.7)*1.45)+dir*cos(id*1.77);
	float hop = calm || id>floor(bite*2.42-.63) || omg_year.z>.62 ? -1. : fract(t*.079+id*.37+.19)*27.-1.;
	float air = max(0.,1.-hop*hop);
	float size = (.91+.26*cos(id*7.))*(1.+air*.5);
	vec3 p = VERTEX*size;
	p.x += .093*sin(t*16.+id)*smoothstep(.0,.32,-p.z);
	float pitch = -clamp(hop,-1.,1.)*smoothstep(.0,.27,air);
	leap = smoothstep(.0,.21,air);
	float h = .073+air*1.17+p.y*(.09+.77*leap)+p.z*pitch;
	tone = mix(vec3(.006,.049,.043),mix(vec3(.092,.36,.484),vec3(.887,.949,.831),step(p.y,.0)),smoothstep(.0,.27,air));
	at += dir*p.z+side*p.x;
	vec2 q = MODEL_MATRIX[3].xz+at;
	float depth = -height_at(q);
	float ripple = sin(q.x*.11+TIME*.9)*.16+sin(q.y*.17-TIME*1.1+q.x*.05)*.13+sin((q.x+q.y)*.31+TIME*1.7)*.05;
	VERTEX = vec3(at.x,h+ripple*clamp(depth/8.,0.,1.)*(1.-.68*omg_year.z),at.y);
	if(depth<.49 || omg_year.z>.34) VERTEX = vec3(0.,-1.,0.);
}
void fragment(){ ALBEDO=tone; ALPHA=.58+.42*leap; }
