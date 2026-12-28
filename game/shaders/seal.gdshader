shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "ground.gdshaderinc"
uniform sampler2D signs : filter_linear, repeat_disable;
instance uniform int symbol = -1;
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
	if(symbol>=0){
		// 16 Zeichen und 16 Bausteine der Werkstatt, mit Abstand zum nächsten Feld.
		vec2 cell=vec2(float(symbol%4),float(symbol/4));
		vec2 uv=clamp(p*(symbol>=16?1.63:.97)+.5,vec2(.02),vec2(.98));
		float icon=texture(signs,(cell+uv)*vec2(.25,.125)).a;
		float rim=symbol>=16?.311:.514;
		float ring=line(d-rim,.006,aa)+.37*line(d-rim-.032,.003,aa);
		float rune=(icon+.58*ring)*smoothstep(.0,.13,age);
		ALBEDO+=tint.rgb*(.86*rune+.22*wave)+vec3(.07)*rune;
	}
	ALPHA = fade*(1.-still*.53);
}
