shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "ground.gdshaderinc"
varying vec3 world;
varying float up;
void vertex(){
	vec3 origin = MODEL_MATRIX[3].xyz;
	float d = distance(origin,CAMERA_POSITION_WORLD);
	float blade = step(COLOR.r,COLOR.g);
	VERTEX *= 1.-smoothstep(68.-31.*blade,101.-32.*blade,d);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up = VERTEX.y;
	VERTEX.y += height_at(world.xz)-origin.y;
}
void fragment(){
	if(!FRONT_FACING) NORMAL = -NORMAL;
	vec3 noise = texture(omg_noise,world.xz*.87).rgb;
	vec3 c = COLOR.rgb*(.62+noise.g*.68)*(.59+.45*smoothstep(-.01,.087,up));
	ALBEDO=mix(c,vec3(.78,.83,.94),omg_year.z*.91)*cloud_shade(world.xz);
	ROUGHNESS=.88;
}
