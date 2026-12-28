shader_type spatial;
// Bewohner: Skelettbewegung aus einer Textur, damit Hunderte Figuren in einem Aufruf laufen.
// CUSTOM0 Knochen, CUSTOM1 Gewichte. INSTANCE_CUSTOM: Bewegung + Restanteil der vorigen, Phase, Aussehen + Last (0 leer, 1 Nahrung, 2 Holz, 3 Stein), Beruf + 16 * vorige Bewegung (+0.5 alt).
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform sampler2D cloth_n : filter_linear_mipmap, repeat_enable;
uniform vec4 clips[48];               // erste Zeile, Zeilen, Dauer, Schrittlänge in m (0 = im Stand)
uniform int detail = 2;               // 2 mit Zwischenbild, 1 ohne Zwischenbild, 0 nur Hauptknochen
uniform sampler2D ribbon : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D hide_a : source_color, filter_linear_mipmap,repeat_enable;
uniform sampler2D weave : source_color,filter_linear_mipmap,repeat_enable;
uniform int figure;
uniform bool calm=false;
uniform int party=0;
uniform vec4 walkers[4];
uniform vec4 volleys[4]; // x, z, Sekunden seit Wurfbeginn, Steigung
uniform vec4 cure=vec4(0.);
uniform vec4 notice = vec4(0.0); // Dorf x,z, Stärke, Anlass
uniform vec3 alarm_at = vec3(0.0);
instance uniform bool injured = false;
instance uniform bool ringer = false;
instance uniform vec3 rite_l = vec3(0.);
instance uniform vec3 rite_r = vec3(0.);
instance uniform vec2 vigil=vec2(0.);
instance uniform bool scout=false;
instance uniform bool outlaw=false;
instance uniform bool mist_people=false;
instance uniform vec3 transition=vec3(0.);
varying flat float mix_lod;
varying flat int cloth;
varying flat vec3 features;

varying float local_ao; varying vec3 tone; varying float rough; varying vec3 back; varying vec3 lp;
mat4 bone(int b, int row) { vec4 x = texelFetch(bones, ivec2(b * 3, row), 0), y = texelFetch(bones, ivec2(b * 3 + 1, row), 0), z = texelFetch(bones, ivec2(b * 3 + 2, row), 0); return mat4(vec4(x.x, y.x, z.x, 0.0), vec4(x.y, y.y, z.y, 0.0), vec4(x.z, y.z, z.z, 0.0), vec4(x.w, y.w, z.w, 1.0)); }
// Die Schnitte binden jeden Punkt an höchstens zwei Knochen.
mat4 pose(ivec4 b, vec4 w, int row) {
	mat4 first = bone(b.x,row);
	if (detail==0 || w.y<=0.) return first;
	return first*(1.-w.y)+bone(b.y,row)*w.y;
}
vec3 ramp(vec3 a, vec3 b, vec3 c, vec3 d, float t) { t = fract(t) * 4.0; return t < 1.0 ? a : t < 2.0 ? b : t < 3.0 ? c : d; }
// clips.w > 0: Schrittbewegung, INSTANCE_CUSTOM.y ist die Phase aus der zurückgelegten Strecke. Sonst läuft sie nach der Uhr.
mat4 play(vec4 c, ivec4 pb, vec4 pw, float look, float phase) {
	float f = fract((c.w > 0.5 ? 0.0 : TIME * (0.92 + look * 0.16) / c.z) + phase) * c.y; int a = int(f); mat4 m = pose(pb, pw, int(c.x) + a);
	if (detail == 2) { int n = a + 1 >= int(c.y) ? 0 : a + 1; m = m * (1.0 - fract(f)) + pose(pb, pw, int(c.x) + n) * fract(f); } return m;
}
// Tragen bleibt auch während der kurzen Pause am Lager sichtbar. Der Sprung
// der Kinder und das Zappeln in der Hand besitzen verschiedene Plätze.
int movement(int code,int job){
	if(code==3 && job==2) return 28;
	if(code==5) return 29;
	return clamp(code,0,47);
}
int implement(int code, int job, int load){
	if(load>0 && (code==0 || code==1 || code==2 || code==11 || (code>=21 && code<=23))) return 4+load;
	if(code==16 && job==1) return 1;
	if(code==17 && job==3) return 2;
	if(code==18 || code==29) return 3;
	if(code==20 && job==8) return 4;
	if(job==9 && (code<=2 || code==20)) return 4;
	if(code==32 || code==33) return 27;
	if(code==34) return 28;
	if(code==24) return 8;
	if(code==25) return 9;
	if(code==28) return 10;
	return 0;
}
void vertex() {
	mix_lod=0.;
	if(transition.z!=0.){
		vec2 dist=MODEL_MATRIX[3].xz-MAIN_CAM_INV_VIEW_MATRIX[3].xz;
		mix_lod=transition.z*(1.+clamp((dot(dist,dist)-transition.x)*transition.y,0.,1.));
	}
	int job = int(INSTANCE_CUSTOM.w)&15;
	int code = movement(int(INSTANCE_CUSTOM.x+.001),job);
	if(scout) code=code==2?30:31;
	float left = fract(INSTANCE_CUSTOM.x+.001);
	float look = (floor(fract(INSTANCE_CUSTOM.z)*256.)+.5)/256.;
	int load = int(INSTANCE_CUSTOM.z);
	int before = movement(int(INSTANCE_CUSTOM.w)>>4,job);
	ivec4 pb = ivec4(CUSTOM0*255.+.5);
	vec4 pw = CUSTOM1;
	int gear=scout?19:outlaw?(load==1?5:21):implement(code,job,load);
	float travel=.0;
	if(party>0 && detail>0 && !outlaw && !scout){
		for(int j=0;j<party;j++){
			vec2 off=MODEL_MATRIX[3].xz-walkers[j].xy;
			if(abs(floor(look*256.)-walkers[j].z)<.1 && dot(off,off)<4.) travel=walkers[j].w;
		}
	}
	bool bundle=travel!=.0 && (pb.z==33 || (pb.z==34 && gear==0));
	bool angler=job==10 || (code>=32 && code<=34);
	bool coat=pb.z==26 && angler && !scout && !outlaw;
	bool line=pb.z==29 && gear==27;
	bool defence = !outlaw && code==25 && detail>0 && figure!=2;
	if(defence) gear = pb.z==25?25:22+int(look*3.);
	bool seed=pb.z>=11 && pb.z<=18 && gear==1 && !calm;
	if(pb.z==20 && omg_night>.16) gear=20;
	if(gear==0 && (code==1 || code==2) && look<.59 && omg_night>.47 && figure!=2) gear=32;
	int reg=int(COLOR.a*16.);
	float old=fract(INSTANCE_CUSTOM.w)>.4 ? 1. : 0.;
	float r1=fract(look*17.31);
	float r2=fract(look*41.77),r3=fract(look*97.13);
	bool highland=(mist_people || fract(INSTANCE_CUSTOM.w*2.)>.41) && !(scout || outlaw);
	bool mantle=highland && (pb.z==30 || (pb.z==31 && !angler && job!=9 && (r3>.39 || omg_year.z>.34)));
	bool cape=(reg==13 || reg==2) && (scout || (job!=5 && job!=8 && job!=9 && omg_year.z<.24+.44*r2));
	bool extras=pb.x==6 && ((reg==3 && r2>.48+old*.49) || (reg==15 && old<.5 && job!=6) || (reg==11 && (job!=1 || r1<.52) && !angler));
	if(pb.x==6 && figure==1 && reg==12 && r3>.28) extras=true;
	if(highland && pb.x==6 && (reg==11 || reg==12)) extras=true;
	if(pb.x==6 && figure==2 && (reg==4 || reg==6) && (highland || r2<.78)) extras=true;
	if (cape || extras || (!bundle && !mantle && pb.z!=0 && pb.z!=gear && !seed && !coat && !line)){
		// Unsichtbare Geräte vor dem ersten Texturzugriff zusammenziehen.
		VERTEX=vec3(0.,1.,0.);
	} else {
	bool hunter=job==9 && !scout && !outlaw;
	float shot=-1.,slope=.1;
	vec3 rest_normal=NORMAL;
	vec3 bind=VERTEX;
	if(hunter && code==20){
		float nearest=.81;
		for(int j=0;j<4;j++){
			vec2 off=MODEL_MATRIX[3].xz-volleys[j].xy;
			float d=dot(off,off);
			if(volleys[j].z>=0. && d<nearest){
				nearest=d;
				shot=volleys[j].z;
				slope=volleys[j].w;
			}
		}
	}
	if(pb.z==32) pb.x=10;
	bool held=hunter && pb.z==4;
	if(held){
		pb.x=10;
		pw=vec4(1.,0.,0.,0.);
		VERTEX=vec3(.843,1.409,-.051);
	}
	// Gezackter Fellrand über dem grünen Jagdrock, auch im Sommer.
	if(hunter && reg==13){
		float hem=1.-smoothstep(1.25,1.405,VERTEX.y);
		VERTEX.xz*=1.+.109*hem;
		VERTEX.y-=hem*(.058+.071*fract(17.*UV.x));
	}
	bool upper = (pb.x>=2 && pb.x<=10) || (pb.x>=15 && pb.x<=18) || pb.x==23;
	int act = hunter && code==20 ? 0 : (gear>=5 && gear<=7 && upper) ? 16+gear : code;
	// Bei den fliehenden Wegelagerern bleibt die Beute am Oberkörper,
	// die Beine laufen mit ihrer längeren Schrittweite weiter.
	float phase = act!=code && code==0?.28:INSTANCE_CUSTOM.y;
	float respond=0.;
	int mood=int(notice.w);
	if(notice.z>.01 && !scout && !outlaw && !ringer && detail>0 && gear==0 && (code==0 || code==1 || code==7 || code==11 || code==26)){
		float d = distance(MODEL_MATRIX[3].xz,notice.xy);
		respond=(1.-smoothstep(41.,55.,d))*notice.z;
		if(mood==2) respond=notice.z*(1.-smoothstep(10.,17.,distance(MODEL_MATRIX[3].xz,alarm_at.xz)));
	}
	// Anteil der Schrittbewegung, damit auch das Wippen des Körpers mit dem Übergang ein- und ausklingt.
	float gait=(code==1 || code==2 || code==26)?1.:0.;
	mat4 m;
	if(calm && code==27) m=pose(pb,pw,int(clips[27].x));
	else m=play(clips[act],pb,pw,look,phase);
	if(detail>0 && left>.01 && before!=code && (pb.z==0 || coat)){
		float k=left*left*left*(10.+left*(-15.+6.*left));
		if(gear!=0 && upper) k*=smoothstep(.72,1.,left);
		m = m*(1.-k)+play(clips[hunter && before==20?0:before],pb,pw,look,INSTANCE_CUSTOM.y)*k;
		gait = mix(gait,(before==1 || before==2 || before==26)?1.:0.,k);
	}
	if(respond>.0 && upper && mood==2) m=m*(1.-respond)+play(clips[9],pb,pw,look,phase)*respond;
	lp=VERTEX;
	if(pb.z==23 && VERTEX.y>.803){
		float a=calm?.22:.61+.81*sin(TIME*6.28/clips[25].z+phase*6.28);
		VERTEX.yz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.yz-vec2(.81,0.))+vec2(.81,0.);
	}
	if(pb.z==24 && VERTEX.y>.551){
		if(!calm) VERTEX.z+=.055*sin(TIME*15.+VERTEX.x*14.)*smoothstep(.61,.91,VERTEX.y);
	}
	cloth = (pb.z==32 && COLOR.r>.96)?18:(pb.z>0 && reg==7 && COLOR.b>COLOR.r*.67)?17:(pb.z==20 && reg==8 && COLOR.r>.95)?16:reg;

	// Die unteren drei freien Bits folgen Alter und Herkunft. 0 nutzt die Dorfreaktion.
	int face = int(round(fract(INSTANCE_CUSTOM.w)*32.))&7;
	if(face==0 && respond>.1) face=mood==2?2:(mood==3?1:4);
	if(face==0 && (code==2 || code==9)) face=2;
	if(travel!=.0) face=travel<.0?2:1;
	features=vec3(old,look,r1);
	if(detail>0 && !calm && (reg==13 || reg==14 || reg==10)){
		float hem=clamp((1.29-lp.y)*1.61,.0,1.);
		float wind=sin(phase*6.283+lp.x*5.+lp.y*3.);
		VERTEX.z+=hem*(.009*sin(TIME*2.7+look*9.)+gait*(.055*wind-.033)*sign(lp.z));
		VERTEX.x+=.035*hem*wind*gait;
	}
	float stout = smoothstep(.19,.8,r1);
	float torso = smoothstep(.31,.96,lp.y)*(1.-smoothstep(1.16,1.56,lp.y));
	if(angler){
		if(reg==11){
			float rim = smoothstep(.167,.271,length(lp.xz));
			VERTEX.xz *= 1.+.21*rim;
			VERTEX.y -= rim*(.054+.037*sin(lp.x*12.+look));
		}
		if((pb.x==12 || pb.x==20) && lp.y<.46){
			VERTEX.x += .017*sign(lp.x);
			VERTEX.z *= 1.16;
		}
	}
	if(pb.x==6) {
		if(reg==12 && figure==1){ VERTEX.xz*=1.067; VERTEX.y+=.018; }
		// Augenlider und Iris schließen gemeinsam. Die Haarwurzeln folgen der Kopfform.
		if(reg==9){
			float blink = smoothstep(.001,.017,abs(fract(TIME*.265+look)-.5));
			float open_eye=face==2?1.26:face==3?.63:face==4?1.33:face==1?.86:1.;
			VERTEX.y = 1.68+(VERTEX.y-1.68)*blink*open_eye;
			VERTEX.x += .003*sin(look*64.+floor(TIME*.65))*step(.15,lp.z);
		}
		if(detail>0 && reg==1 && lp.z>.118 && lp.y>1.697 && lp.y<1.755){
			float arch=1.-smoothstep(.015,.096,abs(lp.x));
			VERTEX.y+=face==4?.023:face==2?.027*arch:face==3?.023*arch-.016:face==1?.009:.0;
		}
		if(detail>0 && pb.w==0 && reg==1 && lp.y>1.565 && (lp.z<.113 || lp.y>1.75)){
			// Acht Schnitte vom kurzen, glatten Schopf bis zum hohen Lockenkamm.
			int cut=int(look*8.);
			float crest=smoothstep(1.72,1.889,lp.y);
			float ends=(1.-crest)*smoothstep(.091,.161,abs(lp.x));
			if(cut==0){ VERTEX.xz*=1.+.139*crest; VERTEX.y-=.041*crest; }
			if(cut==1){ VERTEX.y+=.084*crest; VERTEX.x*=1.-.33*crest; }
			if(cut==2){ VERTEX.x+=.075*crest; VERTEX.y+=.038*crest; }
			if(cut==3){ VERTEX.x*=1.+.24*ends; VERTEX.y-=.084*ends; }
			if(cut==4){ VERTEX.z-=.127*crest; VERTEX.y+=.064*crest; }
			if(cut==5){ VERTEX.xz*=1.-.142*crest; VERTEX.y-=.032*crest; }
			if(cut==6){ VERTEX.x-=.081*crest; VERTEX.y-=.108*ends; }
			if(cut==7){ VERTEX.xz*=1.+.135*crest; VERTEX.y+=.068*crest+.016*sin(lp.x*91.)*crest; }
		}
		// Unterschiedliche Scheitel, Lockenlänge, Bartfülle und Mimik.
		if(pb.w==0 && (reg==1 || (figure==1 && (reg==4 || reg==7)))){
			if (r3>.59) { VERTEX.x = -VERTEX.x; NORMAL.x = -NORMAL.x; }
			if (lp.y>1.744 && job!=1 && !angler) {
				float fringe = smoothstep(1.744,1.874,lp.y);
				VERTEX.y += (.055*r1-.023)*fringe;
				VERTEX.x += (r2-.5)*.11*fringe;
			}
		}
		if(pb.w==0 && reg==1 && figure==0 && job!=1 && r1>.68){
			float crest=smoothstep(1.7,1.89,lp.y);
			VERTEX.xz*=1.-.24*crest;
			VERTEX.y+=.083*crest;
		}
		if(reg==1 && pb.w==0 && lp.y>1.75 && ((figure==1 && r3<=.28) || (figure==2 && r2>=.78) || (highland && r3>.39))){
			float tucked=smoothstep(1.75,1.874,lp.y);
			VERTEX.y-=.061*tucked;
			VERTEX.xz*=1.-.19*tucked;
		}
		if (reg==3){
			float chin=smoothstep(.0,.185,1.576-lp.y);
			VERTEX.y-=(.122*old+.153*r3-.032)*chin;
			VERTEX.x*=1.-chin*.53*r3;
		}
		if (reg==8 && lp.y<1.608 && abs(lp.x)<.091 && lp.z>.126){
			float corner=smoothstep(.018,.075,abs(lp.x));
			VERTEX.y+=(face==1?.012:face==2?-.038:face==3?-.034:face==4?-.024:.0)*corner;
			if(face==4 || face==2){ VERTEX.x*=.67; VERTEX.y-=.017*(1.-corner); }
			if(face==3) VERTEX.y=1.582+(VERTEX.y-1.582)*.56;
			float laugh = .5+.5*sin(TIME*1.41+look*64.);
			VERTEX.y += (.018*old+.012*r3-.004)*smoothstep(.0,.08,abs(lp.x));
			VERTEX.y -= .011*laugh*smoothstep(.0,.038,1.592-lp.y);
		}
		float girth = figure==2 ? 1.215 : figure==0 ? 1.076 : 1.;
		VERTEX.xz *= girth*(.935+.15*r2);
		VERTEX.y = 1.671+(VERTEX.y-1.671)*(.955+.10*r3);
		if(figure==2) VERTEX.y+=.037;
	}
	if((pb.x==10 || pb.x==18) && gear!=0){
		// Finger schließen sich um Stiel oder Rand.
		float curl=smoothstep(.86,.949,abs(lp.x));
		VERTEX.x-=sign(lp.x)*.044*curl;
		VERTEX.y-=.046*curl;
	}
	bool flame = pb.z==24 && VERTEX.y>.551;
	VERTEX = (m * vec4(VERTEX, 1.)).xyz;
	if(pb.z==32 || pb.z==34){
		// In der freien Gangart gibt es keinen Werkzeuganker. Der Bügel
		// folgt dem Handballen, die Laterne hängt senkrecht darunter.
		VERTEX=(m*vec4(.843,1.409,-.051,1.)).xyz+vec3(.049,-.003,.022)+lp;
	}
	if(line) {
		vec3 anchor=(m*vec4(0.,2.35,0.,1.)).xyz;
		VERTEX = anchor+vec3(lp.x,-lp.z+.1*(lp.y-2.35),lp.y-2.35+.37*lp.z);
	}
	if(pb.z==25){
		vec3 handle=vec3(.834,1.41,-.047);
		VERTEX=(m*vec4(handle,1.)).xyz+vec3(.034,-.043,.056)+(lp-handle)*.87;
	}
	if(flame) cloth=18;
	if(pb.z!=25) NORMAL = normalize(mat3(m)*NORMAL);
	float arm = float((pb.x>=7 && pb.x<=10) || (pb.x>=15 && pb.x<=18));
	if(pb.x==23) {
		torso=0.;
		arm=1.;
	}
	VERTEX.xz *= 1.04+torso*(-.084+stout*.525);
	VERTEX.x *= 1.+arm*(.021+.186*stout);

	VERTEX.y -= (.066+.132*stout)*smoothstep(.15,1.17,VERTEX.y);
	// Altersbedingte Haltung folgt dem Brustkorb, nicht den Füßen.
	if(upper && (old>.5 || figure==2)){
		float angle=(old>.5?.268:-.098)*smoothstep(.77,1.29,VERTEX.y);
		float ca=cos(angle),sa=sin(angle);
		mat2 tilt=mat2(vec2(ca,sa),vec2(-sa,ca));
		VERTEX.yz=tilt*(VERTEX.yz-vec2(.91,0.))+vec2(.91,0.);
		NORMAL.yz=tilt*NORMAL.yz;
		if(figure==2 && !calm) VERTEX.x+=.025*sin(INSTANCE_CUSTOM.y*6.283+look*11.)*smoothstep(.8,1.64,lp.y);
	}
	if(seed){
		float id=float(pb.z-11);
		float t=(fract(TIME*(.92+look*.16)/clips[16].z+phase)-.837)*12.6-id*.021;
		vec3 shot=vec3(.445,1.081,.44)+vec3(.51-id*.121,.5,.32+fract(id*.37)*.92)*t;
		shot.y-=1.62*t*t;
		VERTEX=(t<0. || t>1.)?vec3(0.):lp+shot;
	}
	if(pb.z!=0 && !held) VERTEX=mix(m[3].xyz,VERTEX,smoothstep(.0,.32,1.-left));
	if(!calm && load==0 && gait>.0) {
		float stride = INSTANCE_CUSTOM.y*6.2831853;
		VERTEX.y += (1.-cos(stride*2.))*.019*gait*smoothstep(.22,1.,lp.y);
		VERTEX.x += .033*gait*sin(stride)*smoothstep(.75,1.68,lp.y);
	}
	if(injured && code==2 && !calm){
		float hitch=pow(max(0.,sin(phase*6.283)),2.);
		VERTEX.y-=.151*hitch*smoothstep(.22,1.,lp.y);
		VERTEX.x+=.107*hitch*smoothstep(.55,1.6,lp.y);
		if(pb.x>=19 && pb.x<=22) VERTEX.y+=.135*hitch*(1.-smoothstep(.1,.76,lp.y));
	}
	if(cure.z>.01 && upper && !scout && !outlaw){
		float zone=distance(MODEL_MATRIX[3].xz,cure.xy)/cure.z;
		float t=cure.w-.23*zone;
		float lift=smoothstep(.02,.29,t)*(1.-smoothstep(.45,.77,t));
		float rise=lift*(1.-smoothstep(.79,1.,zone))*smoothstep(.63,1.51,lp.y);
		float inhale=sin(smoothstep(.04,.71,t)*3.141593)*rise;
		VERTEX.y+=.13*rise-.042*inhale;
		VERTEX.x*=1.+.069*inhale*torso;
		VERTEX.z+=.047*inhale*smoothstep(1.04,1.3,lp.y);
		if(pb.x==6) VERTEX.z-=.037*inhale;
		VERTEX.z-=.084*rise;
		if(arm>.5) VERTEX.y+=.25*rise*smoothstep(.21,.76,abs(lp.x));
	}
	if(respond>0. || ringer){
		float s=sign(lp.x);
		float u=clamp((abs(lp.x)-.185)/.68,0.,1.);
		float wave=calm?0.:sin(TIME*15.+look*22.);
		if((mood==3||mood==4) && !ringer){
			if(upper) {
				VERTEX.y-=respond*(.081+.092*float(mood==4))*smoothstep(.86,1.68,lp.y);
				VERTEX.x+=respond*.018*wave*float(mood==3);
			}
			if(arm>.5){
				vec3 folded=vec3(s*(.19+.165*sin(3.14*u)-.179*u),1.267-.252*sin(3.14*u)+.176*u,.334*u);
				folded.y+=lp.y-1.42-.35*float(mood==4)*u+.036*s*wave*u;
				folded.z+=lp.z+.061;
				VERTEX=mix(VERTEX,folded,respond*smoothstep(.12,.29,abs(lp.x)));
			}
		} else if(ringer && pb.x>=16 && pb.x<=18){
			vec3 grip=vec3(-.233+lp.z,1.313+lp.y-1.42+u*(.24+.216*(calm?0.:sin(TIME*8.))),u*.48);
			VERTEX=mix(VERTEX,grip,smoothstep(.11,.29,abs(lp.x)));
		} else if(mood==1 && arm>.5 && look>.27){
			vec3 dir=normalize(transpose(mat3(MODEL_MATRIX))*(alarm_at-MODEL_MATRIX[3].xyz)+vec3(.001));
			if(dir.x*s>0. && dir.z>-.41){
				vec3 point=vec3(.195*s,1.31,-.033)+u*vec3(.73*dir.x,.21+.03*wave,.73*dir.z);
				point.y+=lp.y-1.42;
				point.xz+=vec2(dir.z,-dir.x)*(lp.z+.06);
				VERTEX=mix(VERTEX,point,respond*smoothstep(.155,.298,abs(lp.x)));
			}
		}
	}
	if(held){
		mat3 carry=mat3(vec3(1.,0.,0.),vec3(.0,.22,.975),vec3(.0,-.975,.22));
		VERTEX+=carry*((bind-vec3(.0,.25,.0))*vec3(.76,.783,.76));
		NORMAL=carry*rest_normal;
	}
	// Die Ellenbogen führen vor dem Abwurf. Nach dem Öffnen der Finger
	// schwingt der rechte Arm aus, der linke fängt die Drehung ab.
	if(hunter && code==20 && shot>=0.){
		float coil=smoothstep(0.,.243,shot);
		float snap=smoothstep(.268,.456,shot);
		float follow=smoothstep(.45,.736,shot);
		float rest=smoothstep(.798,1.36,shot);
		float weight=smoothstep(.0,.175,shot)*(1.-rest);
		float unit=1./max(.1,length(MODEL_MATRIX[1].xyz));
		vec3 release=vec3(.272,1.534,.594)*unit;
		vec3 R=mix(vec3(.497,1.653,-.443),release,snap);
		R+=vec3(.11,.214,.0)*4.*snap*(1.-snap);
		R=mix(R,vec3(-.083,.991,.446),follow);
		vec3 L=mix(vec3(-.307,1.389,.566),vec3(-.527,1.059,-.119),snap);
		vec3 roll=vec3(.0,-.077*follow,-.106*coil+.251*snap-.087*rest);
		if(pb.z==4){
			float pitch=mix(.305,slope,snap);
			float along=sqrt(max(.0,1.-pitch*pitch));
			mat3 spin=mat3(vec3(1.,0.,0.),vec3(.0,pitch,along),vec3(0.,-along,pitch));
			vec3 dart=R+spin*((bind-vec3(.0,.25,.0))*vec3(.76,.783,.76))*unit;
			VERTEX=mix(VERTEX,dart,weight);
			if(shot>=.45) VERTEX=mix(vec3(0.,1.,0.),VERTEX,smoothstep(1.18,1.37,shot));
		} else if(arm>.5){
			float side=sign(lp.x);
			vec3 shoulder=vec3(.238*side,1.33,-.046)+roll;
			vec3 hand=side>0.?R:L;
			vec3 elbow=(hand+shoulder)*.5;
			elbow+=side>0.?mix(vec3(.197,-.086,-.108),vec3(.063,.109,-.041),snap):vec3(-.131,-.073,-.03);
			float u=abs(lp.x);
			vec3 center=mix(shoulder,elbow,clamp((u-.224)/.245,0.,1.));
			center=mix(center,hand,clamp((u-.469)/.374,0.,1.));
			vec3 axis=normalize(u<.469?elbow-shoulder:hand-elbow);
			vec3 crossarm=normalize(cross(axis,abs(axis.y)>.99?vec3(0.,0.,1.):vec3(0.,1.,0.)));
			vec3 off=vec3(max(u-.843,.0),lp.y-1.42,lp.z+.061);
			if(pb.x==10){
				float grip=1.-smoothstep(.428,.493,shot);
				off.x-=grip*.076*smoothstep(.86,.965,u);
				off.y+=grip*(.018-.049*smoothstep(.9,.969,u));
			}
			mat3 turn=mat3(axis,cross(crossarm,axis),crossarm);
			VERTEX=mix(VERTEX,center+turn*off,weight*smoothstep(.132,.285,u));
			NORMAL=normalize(mix(NORMAL,turn*rest_normal,weight));
		} else {
			float lean=smoothstep(.6,1.27,lp.y);
			VERTEX+=weight*lean*(roll+vec3(.0,.0,lp.x*(snap-.46)*.59));
			if(pb.x>=11 && pb.x<=22){
				VERTEX.z-=weight*sign(lp.x)*.181*(1.-smoothstep(.12,.89,lp.y));
			}
		}
	}
	if(travel<.0 && upper){
		float peer=calm?.31:sin(TIME*2.35+look*14.);
		float tuck=smoothstep(.78,1.63,lp.y);
		if(pb.x==6) {
			float a=peer*.816;
			mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
			VERTEX.xz=turn*VERTEX.xz;
			NORMAL.xz=turn*NORMAL.xz;
		}
		VERTEX.y-=.187*tuck;
		VERTEX.z+=.237*tuck;
	}
	// Im Vorspiel sitzen die Betenden auf den Fersen. Der Blick geht zuerst
	// hoch, dann folgen die Schultern, zuletzt strecken sich die Knie.
	if(vigil.x>.0){
		float lower=vigil.x;
		float answer=vigil.y;
		float angle=(.47-.95*answer)*smoothstep(1.33,1.65,lp.y);
		mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		vec3 bow=VERTEX;
		if(pb.x==6) {
			bow.yz=turn*(bow.yz-vec2(1.32,.0))+vec2(1.32,.0);
			NORMAL.yz=turn*NORMAL.yz;
		}
		if((pb.x>=11 && pb.x<=13) || (pb.x>=19 && pb.x<=21)){
			float leg=lp.y-.46;
			bow.y=.103+max(leg,.0)*.75+.28*lp.z;
			bow.z=.229+min(leg,.0)*1.12-max(leg,.0)*.56+.58*lp.z;
			bow.x=lp.x*1.14;
		}else{
			bow.y-=.50*smoothstep(.04,.561,lp.y);
			bow.y=max(.034,bow.y);
			bow.z+=.21*(1.-answer)*smoothstep(.72,1.51,lp.y);
		}
		VERTEX=mix(VERTEX,bow,lower);
	}
	// Nur Solisten. Von der Schulter bis zu den Fingern in den Griff am Instrument drehen.
	if(rite_l.y>0. && arm>.5){
		float side=sign(lp.x);
		vec3 shoulder=vec3(.238*side,1.33,-.046);
		vec3 hand=side>0.?rite_r:rite_l;
		vec3 elbow=(hand+shoulder)*.5+vec3(.115*side,-.16,-.042);
		float u=abs(lp.x);
		vec3 center=mix(shoulder,elbow,clamp((u-.224)/.245,0.,1.));
		center=mix(center,hand,clamp((u-.469)/.374,0.,1.));
		vec3 axis=normalize(u<.469?elbow-shoulder:hand-elbow);
		vec3 across=normalize(cross(axis,abs(axis.y)>.99?vec3(0.,0.,1.):vec3(0.,1.,0.)));
		vec3 off=vec3(max(u-.894,.0),lp.y-1.42,lp.z+.061);
		mat3 twist=mat3(axis,cross(across,axis),across);
		VERTEX=mix(VERTEX,center+twist*off,smoothstep(.132,.285,u));
		NORMAL=twist*rest_normal;
	}
	vec3 col = COLOR.rgb;
	rough = .8;
	back = vec3(0.);
	vec2 pos = MODEL_MATRIX[3].xz;
	if(reg==0) {
		col *= mix(vec3(1.12,1.05,1.),vec3(.46,.371,.342),pow(r1,1.65));
		rough = .6;
		back = vec3(.117,.029,.014);
		if(pb.x==6) back+=vec3(.39,.091,.042)*max(smoothstep(.136,.172,abs(lp.x)),smoothstep(.144,.192,lp.z));
	} else if (reg==1 || reg==3) {
		vec3 h = ramp(vec3(.115,.039,.014),vec3(.055,.028,.019),vec3(.276,.113,.034),vec3(.34,.075,.016),r2+.29*r1);
		col *= mix(h,vec3(.49,.408,.31),old)*1.08;
		rough = .56;
	} else if (reg==4 || reg==12 || reg==13 || reg==14) {
		vec3 dye = ramp(vec3(.149,.031,.023),vec3(.037,.074,.127),vec3(.092,.034,.075),vec3(.047,.072,.036),r3);
		if(job==2) dye = mix(vec3(.104,.048,.019),vec3(.149,.038,.024),r1);
		if(job==3) dye = mix(vec3(.037,.061,.092),vec3(.087,.068,.084),r1);
		if(job==4) dye = mix(vec3(.06,.076,.12),vec3(.141,.03,.021),r2);
		if(job==5) dye = vec3(.045,.088,.027);
		if(job==8) dye = outlaw?mix(vec3(.029,.05,.058),vec3(.119,.069,.027),r1):vec3(.24,.027,.014);
		if(job==9) dye = mix(vec3(.039,.133,.052),vec3(.094,.14,.026),r1);
		if(angler) dye = mix(vec3(.015,.106,.152),vec3(.034,.25,.227),r2);
		if(job==6) dye = mix(vec3(.086,.042,.12),vec3(.054,.125,.11),r2);
		if(reg==13) col *= outlaw?vec3(.058,.034,.018):dye*.79;
		else if(reg==14) col = mix(col*(.64+r2),dye*1.14,float(job==6||job==8||job==9||r3>.69));
		else col *= dye*1.6;
	} else if (reg==5) col *= mix(vec3(.69,.66,.57),vec3(1.04,.99,.94),r3);
	else if (reg==7 || reg==2) rough=.34;
	else if (reg==9) rough=.22;
	if(hunter && reg==13){
		float strand=fract(17.*UV.x);
		float edge=1.-smoothstep(1.287,1.345,lp.y-.044*strand);
		col=mix(vec3(.206,.074,.025),vec3(.799,.506,.247),edge)*(.63+.52*strand);
		cloth=19;
	}
	if(angler && reg==11) col *= vec3(.27,.58,.67);
	if(angler && (pb.x==12 || pb.x==20 || pb.x==13 || pb.x==21) && lp.y<.481) col=vec3(.083,.035,.02);
	if(hunter && reg==5) col*=vec3(.84,.354,.139);
	if(highland && !angler && (reg==4 || reg==12 || reg==13 || reg==14)){
		vec3 pine=mix(mix(vec3(.034,.191,.136),vec3(.052,.358,.438),omg_divine),vec3(.064,.021,.07),omg_infernal);
		vec3 berry=mix(mix(vec3(.37,.036,.047),vec3(.83,.69,.38),omg_divine),vec3(.505,.012,.014),omg_infernal);
		col=COLOR.rgb*mix(pine,berry,step(.49,fract(r3+float(figure)*.35)));
		if(reg==14) col=col*.53+pine*.39;
	}
	if(highland && (pb.z==30 || pb.z==31)){
		if (reg==8 && pb.z==31){
			vec3 cap = figure==1 ? vec3(.38,.6,.77) : vec3(.058,.383,.415);
			col=mix(mix(col,cap,omg_divine),vec3(.132,.009,.036),omg_infernal);
		}
		if(reg==5) col*=mix(mix(vec3(1.),vec3(.82,1.,1.35),omg_divine),vec3(.49,.26,.23),omg_infernal);
		if(reg==7) col+=vec3(.43,.025,.0)*omg_infernal;
	}
	if(highland && reg==11) col*=mix(mix(vec3(1.),vec3(.77,.97,1.12),omg_divine),vec3(.61,.32,.28),omg_infernal);
	tone = col*cloud_shade(pos);
	local_ao = 1.;
	if (pb.z==0 && lp.y<1.53 && abs(lp.x)<.31) {
		local_ao -= .38*smoothstep(1.33,1.475,lp.y);
		local_ao -= .3*exp(-abs(lp.y-.975)*18.);
	}
	}
}
void fragment() {
	if(mix_lod<0. || mix_lod>1.){
		float order=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if((order<abs(mix_lod)-1.)==(mix_lod>0.)) discard;
	}
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float rim = pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	vec2 uv = UV;
	vec3 col = tone;
	if (detail>0 && (cloth==4||cloth==5||cloth==6||cloth==10||cloth==11||cloth==12||cloth==13||cloth==14)){
		// Leinwand, gewachstes Leder und die gewebte Rautenborte.
		bool is_hide = cloth==6 || cloth==14;
		if(!is_hide && lp.y<1.22 && detail==2){
			float seam=1.-smoothstep(.68,.92,lp.y);
			float dirt=texture(omg_noise,lp.xy*1.14+features.y).r;
			col=mix(col,col*vec3(.67,.54,.42),seam*dirt);
			vec2 patch_uv=abs((lp.xy-vec2(.121,.857))*vec2(8.,6.6));
			float edge=max(patch_uv.x,patch_uv.y);
			if(features.y>.46 && lp.z>.0 && edge<.46){
				col=mix(col,col.bgr*1.22,.55);
				col+=.18*step(.35,edge)*step(.51,fract((lp.x+lp.y)*54.));
			}
		}
		vec3 pattern = is_hide ? texture(hide_a,uv*2.1).rgb : texture(weave,uv*2.65).rgb;
		vec3 thread = texture(cloth_n,uv*3.1).rgb;
		float grain = dot(pattern,vec3(.44,.42,.14));
		float mottling = texture(omg_noise,uv*1.71).g;
		float wash = texture(omg_noise,uv*.71).r;
		float speck = texture(omg_noise,uv*12.).b;
		col *= clamp(.19+grain*1.57,.39,1.48)*(.55+.65*mottling)*(.56+.62*wash)*(.58+.84*speck);
		col *= .6+.44*smoothstep(.0,.08,abs(lp.y-.992));
		col = mix(col,vec3(.24,.119,.044),smoothstep(.76,.9,speck)*.24);
		n = normalize(n+vec3((thread.xy-.5)*.89,0.));
		bool belt = cloth==6 && abs(lp.y-1.026)<.05 && abs(lp.x)<.26;
		if(!outlaw && (cloth==13 || cloth==12 || cloth==10 || cloth==14 || cloth==4 || belt)) {
			float hem = cloth==13 ? 1.339 : belt ? 1.025 : cloth==12 ? .317 : cloth==10 ? .486 : cloth==14 ? .664 : .708;
			float row = cloth==13 ? .626 : belt ? .874 : cloth==10 ? .383 : cloth==14 ? .626 : .126;
			float local = (lp.y-hem)*(belt?10.9:12.4);
			float alpha = 1.-smoothstep(.44,.49,abs(local));
			vec3 stitch = texture(ribbon,vec2(UV.x*2.45,row-local*.244)).rgb;
			col = mix(col,stitch*(.45+.70*mottling),alpha*.96);
		}
	}
	if(cloth==19 && detail>0){
		vec2 grain=texture(omg_noise,vec2(UV.x*4.9+UV.y*.56,UV.y*.45)).gb;
		col*=.42+1.18*grain.x;
		vec2 patch=fract(vec2(UV.x*16.,UV.y*9.)+vec2(.31,grain.x*.4))-.5;
		float spots=(1.-smoothstep(.0,.09,dot(patch,patch)))*smoothstep(.49,.65,grain.y);
		col=mix(col,vec3(.8,.521,.31),spots*.86);
		n=normalize(n+vec3((grain-.5)*.49,.0));
	}
	if(cloth==1 || cloth==3){
		float streak = texture(omg_noise,UV*vec2(.82,.063)).b;
		float fine = texture(omg_noise,UV*vec2(2.42,.105)).g;
		col *= (.21+1.28*streak)*(.28+fine*1.45);
		col *= mix(.64,1.02,smoothstep(.04,.45,UV.y));
		float strand = sin(UV.x*641.+11.*fine+UV.y*29.);
		col *= 1.+strand*.18;
		EMISSION=col*(.066+.114*rim);
		n = normalize(n+vec3((fine-.5)*.38,0.,0.));
		col += (.016+col*.25)*rim;
	}
	if(cloth==0 && detail>0){
		vec3 p = lp-vec3(0.,1.671,.005);
		if(detail==2 && p.y>-.196 && p.z>.063){
			float cheek=1.-smoothstep(.013,.072,length(vec2(abs(p.x)-.083,p.y+.039)));
			float spot=texture(omg_noise,p.xy*3.13+features.y).r;
			float dot_=smoothstep(.634,.737,spot)*step(.31,features.y);
			col=mix(col,col*vec3(1.21,.65,.59),cheek*(.48+.38*features.z));
			col*=1.-.46*cheek*dot_;
			if(figure==0) col=mix(col,col.bgr*.54,smoothstep(.074,.143,-p.y)*(.24+.44*features.z));
			float fold=abs(sin((p.y+.04*sin(p.x*11.)+.011*spot)*214.));
			float corner=smoothstep(.078,.12,abs(p.x))*(1.-smoothstep(.0,.074,abs(p.y)));
			col*=1.-.24*features.x*max(corner,smoothstep(.061,.099,p.y))*smoothstep(.7,.99,fold);
		}
		EMISSION=col*(.181-.111*omg_night);
	}
	if(cloth==0 && detail==2){
		float grain = texture(omg_noise,uv*2.7).b;
		col *= .88+.25*grain;
		col = mix(col,vec3(.96,.43,.20),.11*rim);
	}
	if(cloth==9){
		// Augenweiß und kleine Glanzpunkte auch unter der Hutkrempe lesen.
		EMISSION=col*mix(.224,.073,omg_night)+vec3(.8)*smoothstep(.82,.98,col.b);
		if(col.b>.73) EMISSION+=vec3(.39,.34,.26);
	}
	if(cloth==17){
		// Schmiedehaut mit vereinzelten blanken Scharten, kaum Himmelsreflex.
		float cut=texture(omg_noise,vec2(lp.y*11.,lp.z*5.+lp.x*7.)).g;
		col*=.69+.55*cut;
		col+=vec3(.094,.083,.061)*smoothstep(.72,.86,cut);
	}
	if(cloth==18) EMISSION=vec3(3.7,1.04,.054)*(calm?1.:.9+.1*sin(TIME*17.));
	if(cloth==16) EMISSION=vec3(3.9,1.49,.32)*smoothstep(.16,.67,omg_night);
	ALBEDO = col;
	AO = local_ao;
	AO_LIGHT_AFFECT = .48;
	ROUGHNESS = cloth==17?.65:cloth==9?.28:rough;
	SPECULAR = cloth==0?.114:.27;
	METALLIC = cloth==17?.22:(cloth==7 || cloth==2) ? .64 : 0.;
	BACKLIGHT = back;
	NORMAL = n;
}
