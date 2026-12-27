shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float base;
uniform bool calm;
varying float heat;
varying float tip;
varying vec3 local;
varying float age;

void vertex() {
	local=VERTEX-vec3(0.,base,0.);
	age=(calm?0.:TIME)+dot(MODEL_MATRIX[3].xz,vec2(.73,.41));
	float y=max(0.,local.y);
	tip=y*2.35;
	float seed=local.x*28.+local.z*17.;
	float flutter=sin(age*10.+seed)+.48*cos(age*17.+seed*2.);
	VERTEX.y=base+y*(.93+.26*flutter);
	VERTEX.x+=y*.113*sin(8.*age+seed);
	VERTEX.z+=y*.073*sin(11.*age);
	heat=clamp(.17+.5*tip+.17*flutter,0.,1.);
}

void fragment() {
	// Mehrere kurze Zungen aus derselben Glut. Der Rand steigt mit der Hitze.
	vec2 p=local.xz;
	float flow=age*6.37-tip*4.86;
	float licks=sin(p.x*71.+flow)*sin(p.y*59.-flow*.79);
	float edge=.55+.19*licks+.132*sin(p.x*46.+p.y*38.+flow);
	if(tip>edge) discard;
	float rim=smoothstep(.0,.214,edge-tip);
	vec3 fire=mix(vec3(1.43,.061,.003),vec3(2.92,.817,.032),rim*(1.-heat*.63));
	float coal=smoothstep(.029,.283,tip);
	vec3 embers=mix(vec3(.157,.012,.003),vec3(1.31,.154,.003),.58+.32*licks);
	ALBEDO=mix(embers,fire,coal);
}
