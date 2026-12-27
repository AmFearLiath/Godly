shader_type spatial;
render_mode blend_add,unshaded,depth_draw_never;
uniform float clock;
void vertex(){
	float id=float(INSTANCE_ID);
	VERTEX.y+=mod(clock*(.25+fract(id*.511)*.6)+id*5.13,15.)/MODEL_MATRIX[0][0]-7.5/MODEL_MATRIX[0][0];
	VERTEX.x+=sin(id+clock*.79)*.42/MODEL_MATRIX[0][0];
	COLOR.a=.45+.45*sin(id*14.+clock*2.);
}
void fragment(){
	vec2 d=abs(UV*2.-1.);
	float r=length(d);
	float star=exp(-min(d.x,d.y)*18.)*(1.-smoothstep(.0,.82,r));
	ALBEDO=COLOR.rgb*(exp(-r*4.)*6.+star*2.);
	ALPHA=COLOR.a*(1.-smoothstep(.4,1.,r));
}
