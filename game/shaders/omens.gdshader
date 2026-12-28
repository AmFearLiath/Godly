shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
instance uniform float age = 0.;
instance uniform float reach = 10.;
instance uniform vec4 dye = vec4(1.);
instance uniform int motif = 0;
uniform sampler2D signs : filter_linear,repeat_disable;
instance uniform vec4 parts=vec4(-1.);
instance uniform int stages=0;
uniform vec3 ink[16];
varying flat int accent;
varying flat float beat;
varying flat float picture;
varying flat vec3 state;
float hash(float n){ return fract(n*.1071*fract(n*.0893)*131.77); }
void vertex(){
	float id=float(INSTANCE_ID)+1.;
	float rnd=hash(id);
	float a=2.39996323*id;
	float t=fract(rnd+age*1.35);
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec2 size=vec2(.24+rnd*.13,2.1+rnd*1.4);
	float radius=sqrt(hash(id+127.))*.88;
	float h=t*(4.+4.*rnd);
	// 1 Heilfäden, 2 Segensregen, 3 Nebel, 4 Blätter,
	// 5 Schleuderfunken, 6 Lichtsäule, 7 Festgirlande, 8 Gewitter.
	if(motif==2){
		h=(1.-t)*13.;
		size=vec2(.14,.93);
	}else if(motif==3){
		size=vec2(4.+t*4.);
		h=t*6.;
		radius*=.58+.5*t;
	}else if(motif==4){
		size=vec2(.47,.68)*(.7+.5*rnd);
		h=t*11.;
		a+=age*3.1;
		radius*=.48+t*.62;
	}else if(motif==5){
		t=clamp(age*(1.6+.77*rnd),0.,1.);
		h=4.*t*(1.-t)*(2.+rnd*3.);
		radius*=t*1.4;
		size=vec2(.18,.48);
	}else if(motif==6){
		size=vec2(.42,9.+rnd*14.);
		h=4.+t*11.;
		radius*=.36;
		a+=age*3.;
	}else if(motif==7){
		a+=age*1.37;
		h=2.8+1.25*sin(5.*a+age*4.);
		radius=.56+.12*age;
		size=vec2(.43,.58);
	}else if(motif==8){
		a+=age*1.4;
		h=12.+5.*sin(a*3.);
		size=vec2(.12,3.);
	}else{
		a+=age*.47;
	}
	picture=-1.;
	accent=-1;
	beat=1.;
	if(parts.x>=0.){
		int which=INSTANCE_ID%(stages>0 ? stages : 4);
		int effect=int(parts[which]);
		if(stages>0){
			beat=smoothstep(.0,.09,age-float(which)*.1116);
		}
		if(effect<0) effect=int(parts.x);
		bool rune=INSTANCE_ID%13==0;
		float arc=4.*t*(1.-t);
		if(effect==0){
			// Vom Wurzellicht zum offenen Kelch. Bei dunkler Heilung zieht die
			// zweite Spirale einen Teil des Lichts als blutroten Funken ab.
			float price=step(.51,dye.r)*step(dye.g,.38)*float(INSTANCE_ID%3==0);
			t=clamp(1.61*age-.38*rnd,.0,1.);
			h=(1.-cos(1.57*t))*(6.+5.7*rnd);
			radius*=.83-.38*t+price*.86*t;
			a+=t*(1.9-4.1*price);
			size=mix(vec2(.43,3.8),vec2(.34,.62),t);
		}
		if(effect==1){ h=4.+sin(a+age*6.); a+=age*3.; radius=.45+.21*rnd; }
		if(effect==2){ h=(1.-t)*17.; size=vec2(.19,3.8); }
		if(effect==3){ h=arc*2.7; radius*=1.-t; size=vec2(.36,.71); }
		if(effect==4){ h=t*4.2; a+=t*.92; size=vec2(.41,.89); }
		if(effect==5){ h=9.*(1.-t)*(1.-t); size=vec2(.51,.68); }
		if(effect==6){ h=floor(t*6.)*.73; a=floor(a*2.)*.5; size=vec2(1.13,.42); }
		if(effect==7){ h=2.+arc*4.; a+=age*2.4; radius*=t; size=vec2(.61,.8); }
		if(effect==8){ h=t*15.; radius*=1.-t; size=vec2(.34,3.1); }
		if(effect==9){ h=.4+sin(t*3.14); radius=t; size=vec2(.81,.29); }
		if(effect==10){ h=2.+sin(a*4.+age*7.); radius=.71; size=vec2(.24,2.9); }
		if(effect==11){ h=t*10.; radius=.84; size=vec2(.39,4.2); }
		if(effect==12){ h=(1.-t)*14.; radius*=.28; size=vec2(.15,5.); }
		if(effect==13){ h=t*t*7.; radius*=.67; a+=t; size=vec2(.47,1.9); }
		if(effect==14){ h=arc*3.; radius=sqrt(t); size=vec2(.58,.58); }
		if(effect==15){ a+=age*9.; h=t*9.; radius=.14+t*.69; size=vec2(.23,1.52); }
		if(stages>0 && !rune && int(id)%5<2){
			accent=effect;
			size=vec2((.72+.42*rnd)*clamp(reach*.128,.92,1.66));
			if(effect==12 || effect==13)size.y*=1.6;
			if(effect==3 || effect==6 || effect==8)size.x*=1.27;
		}
		if(rune){
			picture=float(effect);
			size=vec2(clamp(reach*.105,.87,1.93));
		}
	}
	vec2 disk=vec2(cos(a),sin(a))*radius*reach;
	vec2 xz=MODEL_MATRIX[3].xz+disk;
	VERTEX=vec3(disk.x,h+.22+height_at(xz)-MODEL_MATRIX[3].y,disk.y);
	VERTEX+=right*size.x*(UV.x-.5)+up*size.y*(.5-UV.y);
	state=vec3(t,rnd,a);
}
// Silhouetten für die kurze zweite Bewegung einer Werkstattzutat.
// Weiche Kante hält auch die kleinen Formen bei größerem Abstand lesbar.
float flourish(int k, vec2 p) {
	float r=length(p);
	vec2 q=abs(p);
	float d=0.;
	if(k==0){ d=min(max(q.x-.19,q.y-.73),max(q.y-.19,q.x-.73)); }
	else if(k==1){ d=sqrt(q.x)+sqrt(q.y)-.92; }
	else if(k==2){ d=length(vec2(p.x*(1.65-.81*p.y),p.y))-.79; }
	else if(k==3){ d=abs(length(p*vec2(1.,1.61))-.74)-.098; }
	else if(k==4){ d=min(length(vec2((q.x-.37+p.y*.62)*2.34,p.y*1.63))-.68,max(q.x-.051,abs(p.y-.34)-.48)); }
	else if(k==5){ d=min(length(vec2(q.x-.296,p.y-.18))-.271,length(p+vec2(.0,.39))-.32); }
	else if(k==6){ d=max(q.x-.81,q.y-.49)+.23*max(q.x+q.y-.94,.0); }
	else if(k==7){ d=length(vec2(p.x,p.y-.19+.66*sqrt(q.x)))-.73; }
	else if(k==8){ d=abs(p.y+.55*sin(q.x*2.7))-.24*(1.-q.x); }
	else if(k==9){ d=max(r-.81,.71-length(p-vec2(.34,-.14))); }
	else if(k==10){ d=r-.58-.132*cos(8.*atan(p.y,p.x+.0001)); }
	else if(k==11){ d=max(q.x-.09-.46*fract((p.y+.87)*1.69),q.y-.87); }
	else if(k==12){ d=max(abs(p.x+.62*p.y-.37*sign(p.y))-.23*(1.-.86*q.y),q.y-.84); }
	else if(k==13){ d=length(vec2((p.x+.18*sin(5.*p.y+state.z))*(1.61-.76*p.y),p.y))-.82; }
	else if(k==14){ d=max(q.y-.93,q.x*1.63-.43-p.y*.42); }
	else { d=abs(sin(atan(p.y,p.x+.0001)+5.7*r-state.z))-.54*(1.-r); }
	return (1.-smoothstep(-.072,.053,d))*(1.-smoothstep(.76,1.,r));
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=dot(p,p);
	float strength=sin(state.x*3.141593);
	float fade=smoothstep(.0,.13,age)*(1.-smoothstep(.59,1.,age));
	vec3 hue=dye.rgb;
	float v=0.;
	if(picture>=0.){
		vec2 cell=vec2(mod(picture,4.),4.+floor(picture/4.));
		vec4 stamp=texture(signs,(cell+UV)*vec2(.25,.125));
		v=stamp.a;
		hue=stamp.rgb*1.72;
	}else if(accent>=0){
		hue=ink[accent]*2.33+.14;
		v=flourish(accent,p)+.39*exp(-3.4*d);
	}else if(motif==3){
		float n=texture(omg_noise,UV*.63+state.yz*.4+age*.25).g;
		v=(1.-smoothstep(.04,.51+n*.67,d))*.24;
	}else if(motif==4 || motif==7){
		vec2 q=vec2(p.x+.43*sin(state.z)*p.y,p.y);
		v=1.-smoothstep(.73,1.,abs(q.x)+q.y*q.y);
		hue=mix(hue,vec3(1.,.72,.19),state.y*.63)*1.6;
	}else{
		float bent=p.x-.33*sin(p.y*1.96+state.z);
		float beam=exp(-19.*bent*bent);
		v=(1.-smoothstep(.22,1.,p.y*p.y))*(.54*beam+.29*max(0.,1.-d));
		v+=.92*exp(-20.*dot(vec2(bent,p.y-.5),vec2(bent,p.y-.5)));
		hue*=motif==6 ? 1.6 : 3.1;
		if(motif==6) v*=.32;
	}
	ALBEDO=hue;
	ALPHA=min(1.,v*strength*fade*beat);
}
