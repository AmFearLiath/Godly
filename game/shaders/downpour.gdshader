shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
instance uniform float reach;
instance uniform bool calm;
instance uniform float opacity = 1.;
instance uniform float gather = 0.;
instance uniform float clearing = 0.;
instance uniform float poison = 0.;
instance uniform float bow = 0.;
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
	float time=calm?0.:TIME;
	float phase=fract(time*(.84+.275*rnd)+hash(id+43.));
	float close=calm?1.:smoothstep(.0,1.,gather);
	if(id<=32.){
		vec2 cloud=delta*mix(1.63,.69,close)+vec2(sin(time*.25+a),cos(time*.28+a))*2.;
		VERTEX=vec3(cloud.x,28.+rnd*6.+4.*(1.-close),cloud.y)+(b.x*right+b.y*up*.61)*(16.+rnd*11.);
		state=vec3(2.,rnd,a);
	}else if(id==33.){
		vec3 side=normalize(vec3(right.x,0.,right.z));
		float span=min(reach*1.35,19.5);
		VERTEX=side*b.x*span*2.+vec3(0.,(.5+b.y)*span,0.);
		state=vec3(6.,0.,0.);
		if(bow<.5 || clearing<=.0 || calm || poison>.42) VERTEX=vec3(0.);
	}else{
		float ground=height_at(center.xz+delta)-center.y;
		VERTEX=vec3(delta.x,ground+.12,delta.y);
		if(id<=57.){
			float h=max(3.,29.-ground);
			VERTEX+=right*b.x*(2.5+3.*rnd)+vec3(.057,1.,.017)*h*(b.y+.5);
			state=vec3(3.,phase,rnd);
		}else if(id<=93.){
			VERTEX+=(right*b.x+up*b.y)*(2.6+clearing*4.)+vec3(0.,.5+clearing*(4.+4.*rnd),.0);
			state=vec3(5.,rnd,a);
			if(clearing<=.0 || calm) VERTEX=vec3(0.);
		}else if(id<=159.){
			VERTEX.xz+=b*vec2(1.27+rnd*1.8,.74+.85*rnd);
			VERTEX.y=height_at(center.xz+VERTEX.xz)-center.y+.056;
			state=vec3(4.,rnd,a);
		}else if(id<=349.){
			VERTEX.xz+=b*(.24+.71*phase);
			state=vec3(1.,phase,rnd);
		}else{
			float h=max(3.,29.-ground)*(1.-phase);
			VERTEX+=right*b.x*(.043+.042*rnd)+vec3(.093,1.,.04)*(b.y*(.78+.54*rnd)+h);
			state=vec3(0.,phase,rnd);
		}
	}
}
void fragment(){
	vec2 p=UV*2.-1.;
	float q=dot(p,p);
	float alpha=0.;
	float falling=smoothstep(.33,.96,gather)*(1.-smoothstep(.0,.24,clearing));
	vec3 light=mix(vec3(.54,.77,1.2),vec3(.47,1.48,.083),poison);
	if(state.x>5.5){
		vec2 u=vec2(p.x,1.-UV.y);
		float k=(length(u)-.79)*6.;
		ALBEDO=.64+.53*cos((k+vec3(.0,.33,.67))*6.283);
		alpha=(1.-smoothstep(.35,.52,abs(k)))*smoothstep(.0,.29,u.y)*sin(clearing*3.14159)*.54;
	}else if(state.x>4.5){
		float n=texture(omg_noise,UV*.76+state.zy*.17).g;
		ALBEDO=light*1.16;
		alpha=(1.-smoothstep(.04,.54+.41*n,q))*sin(clearing*3.14159)*.29;
	}else if(state.x>3.5){
		float n=texture(omg_noise,UV*.34+state.zy*.17).r;
		float rim=smoothstep(.09,.47,q-.27*n);
		ALBEDO=mix(light*.18,light*.95,rim*rim);
		alpha=(1.-rim)*smoothstep(.62,1.,gather)*(1.-smoothstep(.05,.81,clearing))*.56;
	}else if(state.x>2.5){
		float n=texture(omg_noise,vec2(UV.x*1.64,UV.y*.061-state.y*.061)+state.z).g;
		ALBEDO=light;
		alpha=falling*(1.-p.x*p.x)*(1.-p.y*p.y)*.27*smoothstep(.22,.74,n);
	}else if(state.x>1.5){
		float n=texture(omg_noise,UV*.76+state.zy*.17).g;
		float shade=smoothstep(.04,1.,1.-UV.y+.32*n);
		ALBEDO=mix(vec3(.029,.044,.086),light*.49,shade)*(.6+.53*n);
		alpha=(1.-smoothstep(.05,.73+.53*n,q))*.56*smoothstep(.0,.64,gather)*(1.-smoothstep(.0,.33,clearing));
	}else if(state.x>.5){
		ALBEDO=light*1.26;
		alpha=(1.-smoothstep(.035,.18,abs(q-.6)))*(1.-state.y)*.71*falling;
	}else{
		ALBEDO=light;
		alpha=smoothstep(3.,14.,-VERTEX.z)*max(0.,1.-q)*(.29+.41*state.z)*smoothstep(0.,.1,state.y)*falling;
	}
	ALPHA=alpha*opacity*(calm?.54:1.);
}
