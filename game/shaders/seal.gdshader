shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "ground.gdshaderinc"
instance uniform vec4 tint = vec4(1.);
instance uniform float age = 0.;
instance uniform float still = 0.;
void vertex(){
	vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y = height_at(w.xz)-w.y+.15;
}
float line(float d,float w,float aa){
	return 1.-smoothstep(w,w+aa,abs(d));
}
void fragment(){
	vec2 p = UV*2.-1.;
	float d = length(p);
	float a = atan(p.y,p.x+.00001);
	float t = age*(1.-still);
	float pulse = mix(1.-pow(1.-age,4.),1.,still);
	float aa = max(.001,fwidth(d));
	float band = line(d-.95,.003,aa)+.48*line(d-.99,.0015,aa);
	float theta = abs(fract((a+t*.22)*1.90986+.5)-.5);
	float facet = theta*.43+abs(d-.87);
	float crest = line(facet-.081,.004,aa)*step(.76,d)+line(facet,.022,aa);
	float spokes = pow(max(0.,cos(24.*a-t*5.)),8.)*smoothstep(.74,.97,d);
	float wave = exp(-24.*abs(d-.95*pulse));
	float power = (band+crest+spokes*.44)*smoothstep(.0,.15,age)+wave*.76;
	float fade = (1.-smoothstep(.50,1.,age))*(1.-smoothstep(.995,1.,d));
	ALBEDO = tint.rgb*(power*2.7+.17*wave+.045) + vec3(.57)*power*power;
	ALPHA = fade*(1.-still*.53);
}
