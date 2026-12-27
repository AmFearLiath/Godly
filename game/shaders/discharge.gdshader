shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
instance uniform float pulse;
void vertex(){
	vec3 right = (inverse(mat3(MODEL_MATRIX))*INV_VIEW_MATRIX[0].xyz);
	VERTEX+=right*(2.*UV.x-1.)*UV2.x*(.68+.46*pulse);
}
void fragment(){
	float d=abs(2.*UV.x-1.);
	float core=1.-smoothstep(.042,.174,d);
	float corona=pow(1.-d,3.);
	ALBEDO=vec3(3.2,3.8,4.7)*core+vec3(.52,.63,2.4)*corona;
	ALPHA=pulse*(UV.y<.85?1.-.75*UV2.y:1.);
}
