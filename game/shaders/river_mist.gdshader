shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
instance uniform float haze=0.;
instance uniform bool calm;
varying vec3 phase;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float r=INSTANCE_CUSTOM.y;
	float t=calm?0.:TIME;
	float d=distance(CAMERA_POSITION_WORLD,p);
	float w=min(34.,INSTANCE_CUSTOM.x*2.83+7.);
	phase=vec3(r,t*.017,smoothstep(3.,16.,d)*(1.-smoothstep(149.,246.,d)));
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 disk=right*((UV.x-.5)*w+1.78*sin(t*.21+r*6.28))+up*((.5-UV.y)*(3.76+2.93*r));
	VERTEX=phase.z>.001?disk:vec3(0.);
}
void fragment(){
	vec2 p=2.*UV-1.;
	vec3 wind=texture(omg_noise,UV*vec2(.73,.43)+phase.xy+phase.yx).rgb;
	float roll=1.-smoothstep(.0,.936,dot(p,p));
	ALBEDO=mix(vec3(.48,.591,.734),vec3(1.,.817,.653),wind.r);
	ALPHA=haze*phase.z*roll*(.012+.095*wind.g);
}
