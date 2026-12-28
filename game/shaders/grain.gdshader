shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
#include "ground.gdshaderinc"
uniform bool calm;
uniform vec4 water=vec4(0.);
instance uniform int phase;
varying vec3 straw;
varying float height;

void vertex(){
	vec2 center = (MODEL_MATRIX*vec4(UV.x,0.,UV.y,1.)).xz;
	vec4 cover_at = textureLod(omg_cover,map_uv(center),0.);
	float rnd = COLOR.r;
	float k = float(phase);
	float stage = phase==0?.183:phase==1?.398:phase==2?.728:.955;
	float size = (1.-.71*omg_year.z)*stage*(.72+.47*rnd)*smoothstep(.38,.86,cover_at.b)*(1.-cover_at.a);
	float wake=.0;
	if(water.z>.01){
		float d=distance(center,water.xy)/water.z;
		wake=smoothstep(.0,.11,water.w-.17*d)*(1.-smoothstep(.47,1.,water.w))*(1.-smoothstep(.76,1.,d));
		if(!calm) size*=1.+.38*wake;
	}
	float h = height_at(center);
	height = VERTEX.y;
	float head = COLOR.b;
	float wind = calm?0.:sin(dot(center,vec2(.73,.41))-TIME*1.41)*(.045+.089*omg_wind);
	VERTEX.y = h-MODEL_MATRIX[3].y-.026+size*height;
	VERTEX.xz = UV+(VERTEX.xz-UV)*min(1.,size*4.) + vec2(.85,.38)*(wind+.058)*size*height*height;
	if(size<.01 || (head>.5 && phase<2)) VERTEX=vec3(0.);
	vec3 leaf = mix(vec3(.073,.159,.024),vec3(.243,.324,.041),k*.31);
	leaf = mix(leaf,vec3(.514,.259,.034),smoothstep(2.,3.,k));
	leaf=mix(leaf,vec3(.195,.48,.049),wake*.74);
	vec3 grain = phase==3?vec3(.632,.344,.046):vec3(.615,.646,.14);
	straw = mix(mix(leaf,grain,head),vec3(.58,.65,.71),omg_year.z)*(.52+.77*rnd)*(.37+.72*height)*cloud_shade(center);
}
void fragment(){
	ALBEDO = straw;
	BACKLIGHT = .44*straw;
	ROUGHNESS = .92;
	AO = .32+.63*height;
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz+.22*NORMAL);
}
