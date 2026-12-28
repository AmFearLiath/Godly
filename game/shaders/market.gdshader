shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
uniform bool garden = false;
instance uniform bool eagle = false;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(garden && COLOR.g>COLOR.r && VERTEX.y>2.) VERTEX.x+=.048*sin(TIME*1.76+world.z+VERTEX.y)*omg_wind;
}
void fragment(){
	vec2 sp=spread(world.xz);
	vec3 grain=texture(omg_noise,world.xz*.19).rgb;
	vec3 c=COLOR.rgb;
	if(!garden){
		float moss=smoothstep(.55,.769,grain.g+grain.b*.184);
		c*=.77+texture(stone,world.xz*.51).r*.74;
		c=mix(c,vec3(.113,.149,.046),moss*.62);
		c*=mix(vec3(1.),vec3(.75,.78,.85),sp.y);
	}else if(c.g>c.r){
		c=mix(c,vec3(.68,.214,.02),omg_year.y*.84);
		c=mix(c,vec3(.23,.054,.03),sp.y*.74);
		c+=vec3(.17,.089,.012)*sp.x;
	}
	if(eagle) {
		if(!garden){
			float brass=smoothstep(.15,.23,COLOR.r-COLOR.b);
			c=mix(c,mix(c*vec3(1.19,1.55,1.78)+vec3(.067,.098,.12),vec3(.86,.53,.105),brass),omg_divine);
			c=mix(c,mix(c*vec3(.46,.29,.45),vec3(.46,.084,.026),brass),omg_infernal);
		}else if(COLOR.g>COLOR.r){
			c=mix(c,mix(vec3(.06,.38,.26),vec3(.97,.64,.71),smoothstep(.51,.68,grain.b)),omg_divine);
			c=mix(c,vec3(.28,.019,.052)*(.36+grain.b),omg_infernal);
		}
	}
	c=mix(c,vec3(.758,.816,.907),omg_year.z*smoothstep(.34,.81,grain.r+NORMAL.y*.15));
	ALBEDO=c*cloud_shade(world.xz);
	ROUGHNESS=garden?.91:mix(.926,.181,omg_center.w*(.76+.24*grain.g));
	if(garden && COLOR.g>COLOR.r) {
		if(!FRONT_FACING) NORMAL=-NORMAL;
		BACKLIGHT=c*.46;
		ALBEDO*=.73+grain.r*.47;
	}
}
