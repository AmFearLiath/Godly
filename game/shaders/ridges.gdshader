shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "ground.gdshaderinc"
varying vec3 wp;
varying float range;
varying float top;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	top=abs(NORMAL.y);
	range=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
}
void fragment(){
	float fade=smoothstep(54.,89.,range)*(1.-smoothstep(530.,700.,range));
	if(fade<fract(dot(FRAGCOORD.xy,vec2(.7548,.5698)))) discard;
	float band=wp.y*1.34;
	float row=smoothstep(.018,.094,fract(band));
	row*=smoothstep(.028,.116,fract((wp.x+wp.z)*.81+floor(band)*.5));
	vec3 grain=texture(omg_noise,wp.xz*.052+wp.y*.03).rgb;
	vec3 c=COLOR.rgb*(.62+.77*grain.b)*(.69+.31*row);
	c=mix(c,vec3(.62,.694,.75),omg_year.z*smoothstep(.2,.82,top));
	float mist=smoothstep(94.,407.,range)*(.38+.5*(1.-smoothstep(11.,47.,wp.y)));
	ALBEDO=mix(c,vec3(.223,.263,.335),mist*.55)*cloud_shade(wp.xz);
	float warm=step(.24,COLOR.r)*.156;
	EMISSION=(vec3(.114,.162,.22)*mist+warm*c*vec3(1.,.844,.63))*(1.-omg_night);
	if(COLOR.r<.05) EMISSION+=vec3(.83,.367,.074)*smoothstep(.2,.8,omg_night);
	ROUGHNESS=.88;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
