shader_type spatial;
render_mode diffuse_burley, specular_disabled;
// Drei Spalten pro Gelenk, 32 Intervalle pro Zyklus. Die lineare Filterung
// mischt benachbarte Zeitpunkte ohne einen zweiten Satz Texturzugriffe.
uniform sampler2D motion : filter_linear, repeat_disable;
varying vec3 coat;
void vertex(){
	vec2 unit_px = 1.0/vec2(textureSize(motion,0));
	float phase = fract(INSTANCE_CUSTOM.y+TIME*INSTANCE_CUSTOM.z);
	float frame = INSTANCE_CUSTOM.x*33.0+phase*32.0;
	vec2 at = (vec2(round(CUSTOM0.x*255.0)*3.0,frame)+0.5)*unit_px;
	vec4 x = textureLod(motion,at,0.0);
	vec4 y = textureLod(motion,at+vec2(unit_px.x,0.0),0.0);
	vec4 z = textureLod(motion,at+vec2(unit_px.x*2.0,0.0),0.0);
	mat3 basis = transpose(mat3(x.xyz,y.xyz,z.xyz));
	VERTEX = basis*VERTEX+vec3(x.w,y.w,z.w);
	NORMAL = normalize(basis*NORMAL);
	coat = COLOR.rgb*INSTANCE_CUSTOM.w;
}
void fragment(){
	ALBEDO = coat;
	ROUGHNESS = 0.94;
}
