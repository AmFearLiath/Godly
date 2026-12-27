shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
varying float strength;
varying float age;
void vertex(){
	float seed = fract(INSTANCE_CUSTOM.z);
	float frame = fract(TIME*(.31+.096*seed)+seed*13.);
	age = clamp(frame*2.7,0.,1.);
	float puff = smoothstep(.0,.13,age)*(1.-smoothstep(.21,1.,age));
	float stout = smoothstep(.16,.88,fract(seed*17.31));
	vec3 p = (MODEL_MATRIX*vec4(.061*age,1.535-.132*stout+.16*age,.246+.48*age,1.)).xyz;
	float d = distance(p,CAMERA_POSITION_WORLD);
	strength = .37*puff*omg_year.z*(1.-smoothstep(8.,17.,d));
	vec3 center = (VIEW_MATRIX*vec4(p,1.)).xyz;
	center.xy += VERTEX.xy*vec2(.55,.41)*(.27+.91*age)*length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX*vec4(center,1.);
}
void fragment(){
	vec2 d=UV*2.-1.;
	float n=texture(omg_noise,UV*.18+age*.068).g;
	ALBEDO=vec3(.86,.939,1.);
	ALPHA=strength*(1.-smoothstep(.04,.91,dot(d,d)))*(.15+1.32*n);
}
