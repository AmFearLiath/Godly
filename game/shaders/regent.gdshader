shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float breakage = 0.;
uniform float wrath = 0.;
uniform float pulse = 0.;
varying vec3 local;
varying vec3 pigment;
void vertex(){
	local=VERTEX;
	pigment=COLOR.rgb;
}
void fragment(){
	float metal=step(.73,pigment.r)*(1.-step(.61,pigment.b));
	float opal=step(.81,pigment.g)*step(.76,pigment.b)*(1.-step(.25,pigment.r));
	float glow=0.;
	if(breakage>0.) {
		vec3 cube=floor(local*11.);
		float shard=fract(sin(dot(cube,vec3(3.128,8.678,54.229)))*754.6);
		if(shard<breakage) discard;
		glow=1.-smoothstep(0.,.09,shard-breakage);
	}
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 frost=vec3(.11,.95,.89);
	vec3 magic=mix(frost,vec3(1.,.26,.035),wrath);
	ALBEDO=mix(pigment,magic,opal);
	METALLIC=metal*.51;
	ROUGHNESS=mix(.59,.27,metal);
	EMISSION=magic*(1.44*glow+opal*(.62+.54*pulse)+rim*.08)+pigment*.095;
}
