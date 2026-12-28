shader_type fog;
// Gemeinsames Volumengitter der Sonne. Die Nebeldecke folgt der Höhenkarte.
global uniform sampler2D omg_noise : filter_linear_mipmap,repeat_enable;
global uniform sampler2D omg_height : filter_linear,repeat_disable;
global uniform sampler2D omg_damp : filter_linear,repeat_disable;
global uniform sampler2D omg_splat : filter_linear,repeat_disable;
global uniform vec4 omg_map;
uniform float phase;
uniform float strength;
uniform vec3 village;
uniform vec3 light_dir;
uniform float flare;
uniform float sunlight;

void fog(){
	vec3 p = WORLD_POSITION;
	vec2 uv = ((p.xz+omg_map.x)/omg_map.y+.5)/omg_map.z;
	float ground = max(.0,textureLod(omg_height,uv,.0).r);
	float h = p.y-ground;
	float veil = .0;
	if (strength>.0 && h<7. && h>-2.) {
		vec2 wind = vec2(.93,.37)*phase;
		float wet = max(1.-smoothstep(.0,2.4,ground),textureLod(omg_damp,p.xz/(omg_map.x*2.)+.5,.0).r);
		vec2 ripple = (p.xz-wind)*vec2(.009,.021);
		float billow = textureLod(omg_noise,ripple,1.).r*.7+textureLod(omg_noise,p.xz*.043-wind*.018+vec2(h*.039),1.).g*.3;
		float layer = .48+2.34*wet+4.57*smoothstep(.31,.77,billow);
		float path = textureLod(omg_splat,uv,.0).g;
		float drift = smoothstep(.373,.664,billow);
		veil = strength*(.002+.225*drift*drift)*(.97+wet*.71)*(1.-.81*path)
			*(1.-smoothstep(layer-1.6,layer+.91,h))*smoothstep(-2.,-.3,h);
	}
	float beam = .0;
	if (flare>.0) {
		vec3 rel = p-village;
		vec2 delta = rel.xz-light_dir.xz*rel.y/max(.5,light_dir.y);
		float dist = length(delta);
		beam = flare*(1.-smoothstep(2.,11.,dist))*smoothstep(-1.,3.,rel.y)*(1.-smoothstep(33.,84.,rel.y));
		beam *= .3+.7*textureLod(omg_noise,delta*.1,1.).r;
	}
	DENSITY = veil + beam*.028;
	ALBEDO = vec3(.82,.914,.98);
	EMISSION = vec3(.061,.099,.149)*sunlight + beam*vec3(2.84,1.98,.67);
}
