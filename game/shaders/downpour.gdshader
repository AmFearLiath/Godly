shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
instance uniform float reach;
instance uniform bool calm;
instance uniform float opacity = 1.;
varying flat vec3 state;
float hash(float n){ return fract(n*.1031*fract(n*.0873)*113.37); }
void vertex(){
	float id=float(INSTANCE_ID)+1.;
	float rnd=hash(id);
	float a=2.39996323*id;
	vec2 disk=vec2(cos(a),sin(a))*sqrt(hash(id+127.));
	vec3 center=MODEL_MATRIX[3].xyz;
	vec2 delta=disk*reach;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec2 b=VERTEX.xy;
	float time=TIME*(calm?.19:1.);
	float phase=fract(time*(.84+.275*rnd)+hash(id+43.));
	if(id<=32.){
		vec2 cloud=delta*.71+vec2(sin(time*.25+a),cos(time*.28+a))*2.;
		VERTEX=vec3(cloud.x,28.+rnd*6.,cloud.y)+(b.x*right+b.y*up*.61)*(17.+rnd*12.);
		state=vec3(2.,rnd,a);
	}else{
		float ground=height_at(center.xz+delta)-center.y;
		VERTEX=vec3(delta.x,ground+.12,delta.y);
		if(id<=264.){
			VERTEX.xz+=b*(.24+.55*phase);
			state=vec3(1.,phase,rnd);
		}else{
			float h=max(3.,29.-ground)*(1.-phase);
			VERTEX+=right*b.x*(.043+.042*rnd)+vec3(.118,1.,.04)*(b.y*(.78+.54*rnd)+h);
			state=vec3(0.,phase,rnd);
		}
	}
}
void fragment(){
	vec2 p=UV*2.-1.;
	float q=dot(p,p);
	float alpha=0.;
	if(state.x>1.5){
		float n=texture(omg_noise,UV*.76+state.zy*.17).g;
		float shade=smoothstep(.04,1.,1.-UV.y+.32*n);
		ALBEDO=mix(vec3(.029,.044,.086),vec3(.32,.43,.58),shade)*(.6+.53*n);
		alpha=(1.-smoothstep(.05,.73+.53*n,q))*.56;
	}else if(state.x>.5){
		ALBEDO=vec3(.57,.85,1.3);
		alpha=(1.-smoothstep(.035,.18,abs(q-.6)))*(1.-state.y)*.65;
	}else{
		ALBEDO=vec3(.54,.77,1.2);
		alpha=smoothstep(3.,14.,-VERTEX.z)*max(0.,1.-q)*(.29+.41*state.z)*smoothstep(0.,.1,state.y);
	}
	ALPHA=alpha*opacity*(calm?.54:1.);
}
