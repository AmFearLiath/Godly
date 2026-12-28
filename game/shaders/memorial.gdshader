shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "ground.gdshaderinc"
instance uniform float growth = 1.;
uniform bool embers;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D leaves : source_color, repeat_disable, filter_linear_mipmap;
varying vec3 local;
varying float shade;
void vertex(){
	local=VERTEX;
	float height=clamp(VERTEX.y/5.6,0.,1.);
	float grow=smoothstep(.57*height,.43+.57*height,growth);
	vec3 o=MODEL_MATRIX[3].xyz;
	shade=cloud_shade(o.xz);
	if(UV.x>.01){
		float t=TIME*(.61+omg_wind*.43);
		VERTEX.xz+=.033*omg_wind*vec2(sin(t*1.1+local.y),cos(t*1.3+local.x));
	}
	VERTEX.xz*=grow;
	VERTEX.y=min(VERTEX.y,0.)+max(0.,VERTEX.y)*grow-.29*(1.-grow);
}
void fragment(){
	vec3 base=COLOR.rgb;
	float snow=smoothstep(.3,.96,omg_year.z);
	if(UV.x>.01){
		vec4 card=texture(leaves,UV);
		if(card.a < mix(.405,.27,smoothstep(42.,135.,-VERTEX.z))) discard;
		float pink=step(.51,UV.y);
		vec3 frond=card.rgb*mix(vec3(2.2,1.49,2.28),vec3(1.23,1.15,1.16),pink);
		base*=frond;
		base=mix(base,vec3(.69,.78,.85)*(.27+.66*card.g),snow);
		EMISSION=base*.12;
		BACKLIGHT=base*.63;
	}else{
		vec2 grain=vec2(local.x+.62*local.z+sin(local.y*3.)*.063,local.y*.413);
		vec3 wood=texture(bark,grain).rgb;
		float detail=clamp(dot(wood,vec3(1.4,2.9,1.7)),.31,1.73);
		float metal=smoothstep(.69,.95,max(base.r,base.b));
		base=mix(base*(.36+.98*detail),base,metal);
		EMISSION=base*metal*(embers?.49:.31);
		if(embers){
			float crack=smoothstep(.754,.967,COLOR.r)*(.23+.61*smoothstep(.47,1.37,detail));
			EMISSION+=vec3(1.,.165,.014)*crack*1.13;
		}
	}
	ALBEDO=base*shade;
	ROUGHNESS=.82;
}
