shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
global uniform vec4 omg_glow : source_color;
uniform sampler2D finish_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D finish_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool gilded;
varying vec3 world;
varying vec3 state;
varying vec2 influence;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	state = INSTANCE_CUSTOM.xyz;
	influence = spread(world.xz);
}

void fragment() {
	vec3 base = texture(finish_a,UV).rgb*COLOR.rgb;
	vec4 relief = texture(finish_n,UV);
	float good = influence.x, evil = influence.y;
	// Gebänderte Adern setzen sich über die Grenzen der Quader fort.
	vec2 p = vec2(world.x+.57*world.z,world.y-.31*world.z);
	vec3 grain = texture(omg_noise,p*.097).rgb;
	vec3 fleck = texture(omg_noise,p*.341+grain.gb*.13).rgb;
	float vein = grain.r*.64+fleck.g*.31+fleck.r*.05;
	float split = 1.-smoothstep(.004,.024,abs(vein-.479));
	float soot = state.x*smoothstep(.22,.74,grain.b+state.x*.67);
	float glow = split*smoothstep(.38,.63,grain.b);
	vec3 c = base*(.63+.29*grain.r+.23*state.z);
	float gloss = .76;
	float metal = .0;
	if(gilded){
		c = (.29+.5*base)*vec3(.97,.54,.106);
		c = mix(c,vec3(.94,.48,.086)*(.64+.55*fleck.g),good);
		c = mix(c,vec3(.254,.072,.016)*(.54+fleck.r),evil);
		metal=.73;
		gloss=.34;
		glow=.15+.22*fleck.r+glow*.35;
	} else {
		vec3 ivory = mix(vec3(.403,.382,.329),vec3(.77,.74,.671),grain.b);
		ivory *= .87+.2*fleck.r;
		c = mix(c,mix(ivory,vec3(.552,.295,.073),split*.85),good);
		c = mix(c,vec3(.056,.05,.058)*(.41+.58*grain.g+.23*fleck.b),evil);
		gloss -= good*.39+evil*.28;
		metal = good*.64*split;
	}
	ALBEDO = mix(c,vec3(.015,.009,.012),soot)*cloud_shade(world.xz);
	METALLIC = metal;
	ROUGHNESS = gloss;
	AO = COLOR.a*relief.a;
	NORMAL_MAP = vec3(relief.rg,1.);
	NORMAL_MAP_DEPTH = .75-.43*good;
	EMISSION = (vec3(2.84,.323,.037)*evil*glow+vec3(.13,.071,.016)*good*metal)*(1.-soot)
		+omg_glow.rgb*state.y*(.11+1.2*pow(max(0.,1.-abs(dot(NORMAL,VIEW))),2.5));
}
