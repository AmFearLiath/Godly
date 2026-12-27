shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float base;
uniform bool calm;
varying float heat;
varying float tip;
void vertex() {
	float t=calm?0.:TIME;
	float y=max(0.,VERTEX.y-base);
	tip=y*2.35;
	float seed=dot(MODEL_MATRIX[3].xz,vec2(4.,37.))+VERTEX.x*28.+VERTEX.z*17.;
	float flutter=sin(t*10.+seed)+.48*cos(t*17.+seed*2.);
	VERTEX.y=base+y*(.86+.29*flutter);
	VERTEX.x+=y*.136*sin(8.*t+seed);
	VERTEX.z+=y*.073*sin(11.*t);
	heat=clamp(.17+.5*tip+.17*flutter,0.,1.);
}
void fragment(){
	ALBEDO=mix(vec3(1.84,.49,.034),vec3(.97,.061,.002),heat)+vec3(1.05,.44,.066)*(1.-smoothstep(.0,.37,tip));
}
