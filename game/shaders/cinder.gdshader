shader_type spatial;
render_mode unshaded, shadows_disabled;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
uniform bool calm;
varying vec3 globe;
void vertex(){
	globe=normalize(VERTEX);
}
void fragment(){
	vec3 p=normalize(globe);
	float t=calm?0.:TIME;
	// Zwei Projektionen über die Kugel vermeiden einen sichtbaren Längsschnitt.
	vec2 a=p.xy*.49+p.z*.28+vec2(.12,-.43)*t;
	vec2 b=p.zy*.63+p.x*.34-vec2(.19,.62)*t;
	float eddy=texture(omg_noise,a*.66).r;
	float grain=texture(omg_noise,b+.39*eddy).g;
	float crust=texture(omg_noise,a*1.35+.32*grain).b;
	float heat=.58*eddy+.22*grain+.2*crust;
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float vein=1.-smoothstep(.006,.058,abs(heat-.49));
	vec3 lava=mix(vec3(.23,.009,.002),vec3(1.7,.16,.012),smoothstep(.28,.65,heat));
	lava+=vec3(2.6,.84,.06)*vein;
	lava+=vec3(2.8,.47,.008)*rim*rim;
	ALBEDO=lava;
}
