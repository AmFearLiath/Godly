shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform bool calm;
void vertex(){
	if(!calm && COLOR.b>.86 && COLOR.r>.91){
		float d = smoothstep(.0,2.1,5.04-VERTEX.y);
		VERTEX.z += d*(.25+.21*sin(TIME*3.+VERTEX.x+VERTEX.y*2.));
		VERTEX.x += .19*sin(TIME*2.+VERTEX.y*2.7)*d;
	}
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.78;
	EMISSION=COLOR.rgb*.22;
}
