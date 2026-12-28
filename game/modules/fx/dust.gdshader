shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform bool calm;
varying float phase;
void vertex() {
	float t=calm?0.:TIME;
	float k=float(INSTANCE_ID)*1.107;
	phase=fract(k+.161*t);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy+=vec2(.31*sin(k+t),3.7*phase);
}
void fragment() {
	float d=length(UV-.5);
	ALBEDO=vec3(3.2,1.67,.42);
	ALPHA=(1.-smoothstep(.0,.49,d))*sin(phase*3.14159)*.72;
}
