shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "ground.gdshaderinc"
uniform bool calm;
varying float shade;
void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float t = calm?0.:TIME*(1.+omg_wind*.47);
	float wind = .079+.048*sin(t*3.71+VERTEX.x*3.+p.z*1.14)+.058*cos(t*2.39+UV.y*5.71);
	VERTEX.z+=UV.y*wind+.019*cos(UV.x*18.);
	VERTEX.y+=UV.y*wind*.13;
	shade=cloud_shade(p.xz)*(.865+.14*sin(UV.x*18.));
}
void fragment(){
	float band=1.-smoothstep(.012,.036,abs(UV.y-.866));
	float thread = texture(omg_noise,UV*4.63).g;
	float stitch = step(.5,fract(UV.x*13.+.5));
	ALBEDO=mix(COLOR.rgb,vec3(.84,.683,.387),band*(.43+.4*stitch))*shade*(.731+thread*.551);
	ROUGHNESS=.88;
	BACKLIGHT=COLOR.rgb*.22;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
