shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled;
global uniform float omg_infernal;
global uniform float omg_night;
uniform bool calm;
varying float pulse;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float a=float(INSTANCE_ID)*.781;
	float t=calm?0.:TIME;
	p+=vec3(cos(a+t),.314*sin(a*7.+t*.73),sin(a+t*.71))*.749;
	float d=distance(CAMERA_POSITION_WORLD,p);
	pulse=(1.-smoothstep(41.,83.,d))*(.63+.37*sin(t*1.57+a))*omg_night;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),vec4(INV_VIEW_MATRIX[1].xyz,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),vec4(p,1.));
}
void fragment(){
	float d=length(UV-.5);
	ALBEDO=mix(vec3(2.,2.46,.27),vec3(3.,.46,.028),omg_infernal);
	ALPHA=pulse*(.52*pow(1.-min(1.,d*2.),3.)+1.25*(1.-smoothstep(.046,.135,d)));
}
