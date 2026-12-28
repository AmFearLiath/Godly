#include "ground.gdshaderinc"
global uniform float omg_late;
uniform float vision=0.;
global uniform vec4 omg_glow : source_color;
uniform sampler2D oak : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lime : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic,repeat_enable;
#ifdef SHINGLES
#ifdef JOINED
varying flat int layer;
uniform sampler2D rock_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lime_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pane_relief : filter_linear_mipmap_anisotropic, repeat_enable;
#else
const int layer = 3;
#endif
uniform bool calm=false;
#else
uniform int layer = 0;
#endif
uniform vec3 danger = vec3(0.);
varying vec3 world;
varying vec3 local;
varying vec4 state;
varying vec3 normal_world;
varying vec2 influence;
varying float ground;
void vertex(){
	#ifdef JOINED
	layer=int(UV2.y+.5);
	#endif
	// Scharnier beider Türflügel. Beschläge und Bretter drehen sich gemeinsam.
	if(layer==1 && COLOR.a<.42 && danger.z>.001){
		float side=sign(VERTEX.x);
		float near=1.-step(57.,distance(MODEL_MATRIX[3].xz,danger.xy));
		float a=side*1.96159*danger.z*near;
		mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 pin=vec2(side*.53,.37);
		VERTEX.xz=turn*(VERTEX.xz-pin)+pin;
		NORMAL.xz=turn*NORMAL.xz;
	}
	#ifdef SHINGLES
	if(layer==3 && INSTANCE_CUSTOM.w>.24){
		float chance=smoothstep(.24,1.,INSTANCE_CUSTOM.w)*.39;
		if(fract(UV2.x+INSTANCE_CUSTOM.z)<chance) VERTEX=vec3(0.);
	}
	#endif
	local = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	state = INSTANCE_CUSTOM;
	influence = spread(world.xz);
	ground = world.y-height_at(world.xz);
}
void fragment(){
	vec2 plane = vec2(world.x+world.z,world.y);
	vec3 grain = texture(omg_noise,plane*.125).rgb;
	vec3 weather = texture(omg_noise,world.xz*.012 + world.y*.017).rgb;
	float foot = 1.-smoothstep(.2,1.35,ground+grain.r*.43);
	float charred = influence.y;
	float pale = influence.x;
	float variation = state.z-.5;
	float ao = layer==1 ? 1. : COLOR.a;
	float rough = .87;
	float depth = .65;
	vec3 base = COLOR.rgb;
	vec3 light = vec3(0.);
	vec2 uv = UV;
	if(layer==0 || layer==1 || layer==6){
		// Astlöcher und Maserung verlaufen immer längs der angeschnittenen Balken.
		uv = (layer==1 ? UV.yx : UV)*vec2(.62,.85)+vec2(.53,.71)*state.z;
		vec3 sample_oak = texture(oak,uv).rgb;
		vec3 ochre = mix(sample_oak,vec3(dot(sample_oak,vec3(.29,.50,.21))),.21);
		vec3 dye = layer!=1 ? clamp(base*vec3(3.2,5.1,7.3),vec3(.17),vec3(1.25)) : clamp(base*vec3(1.42,2.4,4.2),vec3(.15),vec3(1.3));
		base = ochre*dye*vec3(.94,1.04,1.23)*(.68+.56*grain.g);
		base *= .79+.39*weather.g+.32*variation;
		base += smoothstep(.3,.96,normal_world.y)*vec3(.056,.026,.008);
		if(layer==6){
			// Handgemalte Wegzeichen auf beiden Seiten der drei Brettchen.
			float middle = step(1.38,local.y)*(1.-step(1.68,local.y));
			vec2 p = vec2(local.x*(1.-2.*middle),abs(mod(local.y-1.08,.3)-.15));
			float end = local.y<1.38 ? .517 : .676;
			float line = (1.-smoothstep(.017,.024,p.y))*step(.178,p.x)*step(p.x,end-.037);
			float head = 1.-smoothstep(.013,.021,abs(p.x-end+p.y*1.35));
			float paint = max(head*(1.-smoothstep(.057,.071,p.y)),line);
			if(local.y>1.12 && local.y<1.94 && p.x>.108){
				vec3 stain = local.y>1.68 ? vec3(.024,.068,.107) : middle>0. ? vec3(.186,.029,.016) : vec3(.034,.083,.018);
				base = mix(base,stain*(.62+sample_oak.r),.82);
				base = mix(base,vec3(.87,.549,.162),paint*(.60+.37*grain.g));
			}
		}
		if(layer==1 && COLOR.a<.23){
			base=COLOR.rgb*(.58+.29*grain.g);
		}
		rough = .75;
		depth = .96;
	} else if (layer==2){
		uv = plane*.294+vec2(.37,.11)*state.z;
		vec3 plaster = texture(lime,uv).rgb;
		float beam = min(abs(abs(local.x)-1.),min(abs(local.y-2.85),abs(local.y)));
		float edge = 1.-smoothstep(.06,.3,beam);
		float shadow = smoothstep(2.19,2.88,local.y);
		float stain = smoothstep(.58,.8,weather.r*.42+grain.g*.58+edge*.15);
		base = plaster*vec3(.569,.567,.618)*(.79+.38*grain.b);
		base *= mix(vec3(1.),vec3(.46,.305,.204),stain*.84+foot*.12);
		base *= mix(vec3(.84,.9,1.03),vec3(1.1,.97,.86),weather.b);
		base *= (1.-.58*shadow)*(1.-.53*edge);
		ao *= 1.-.4*edge;
	} else if(layer==3){
		// Schiefer und gebrannter Ton. Bestehende Ziegel behalten ihre Geometrie.
		float clay = smoothstep(.03,.16,base.r-base.b);
		float sun = smoothstep(.05,.79,normal_world.y);
		float hue = clamp(.48+(weather.b-.5)*1.37+variation*.097+(grain.g-.5)*.8+(base.r-.33)*1.93,0.,1.);
		float firing = .62+.60*texture(omg_noise,world.xz*.052).g;
		vec3 red = mix(vec3(.045,.009,.012),vec3(.294,.069,.042),hue);
		red = mix(red,vec3(.209,.129,.072),smoothstep(.55,.70,weather.g)*.55);
		vec3 blue = mix(vec3(.029,.05,.083),vec3(.174,.176,.198),hue);
		base = mix(blue,red,clay)*firing;
		base *= mix(.5,1.38,texture(stone,UV*.71).r)*(.66+.58*grain.g);
		base *= (.19+.76*sun)*(.24+.78*ao);
		base = mix(base,vec3(.064,.087,.019),smoothstep(.60,.76,weather.r*.6+grain.g*.4)*.68);
		depth = .82;
	} else if(layer==4){
		uv = plane*.43 + state.z*.64;
		vec3 chips = texture(stone,uv).rgb;
		base = mix(vec3(.177,.133,.107),vec3(.47,.39,.286),grain.r) * (.36+1.6*chips.r);
		base *= .54+.46*weather.g+variation*.39;
		base *= (.34+.74*ao)*(.38+min(.73,COLOR.r));
	} else if(layer==8){
		// Feine Kalkadern, abgesetzte Kanten und patinierter Fuß am Wasser.
		uv=vec2(local.x+.6*local.z,local.y+.3*local.z)*.58;
		float grainy=texture(stone,uv).r;
		float veins=1.-smoothstep(.01,.058,abs(grain.g+grainy*.12-.53));
		float damp=1.-smoothstep(.70,.99,local.y+grainy*.09);
		float cut=1.-smoothstep(.0,.034,min(abs(local.y-.891),abs(local.y-.353)));
		vec3 rock=mix(vec3(.146,.15,.163),vec3(.45,.412,.331),.52*grainy+.42*grain.r);
		base=rock*(1.-veins*.24)*(1.-.23*damp);
		base=mix(base,vec3(.177,.10,.045),cut*float(local.y<1.));
		depth=.33;
		ao=.91;
	} else if(layer==7 || layer==9){
		// Zwei Wasserbögen, dazu laufen konzentrische Ringe in der Brunnenschale.
		float spray = step(.56,local.y);
		if(layer==9) spray=step(.739,local.y);
		float t = TIME*1.53;
		float radius = length(vec2(abs(local.x)-.093,local.z-.232));
		if(layer==9) radius=length(vec2(abs(local.x)-.4,local.z-1.72));
		float ring = sin(radius*61.-t*8.+grain.r*2.);
		float wave = texture(omg_noise,vec2(UV.x*.38,UV.y*.74-t*.21)).b;
		float flicker = mix(.36+.2*ring+.4*grain.b,.24+.65*wave+.16*sin(UV.y*42.-t*12.),spray);
		float fresnel = 1.-abs(dot(NORMAL,VIEW));
		base = mix(vec3(.015,.084,.162),vec3(.11,.52,.71),flicker);
		light = vec3(.34,.72,.92)*(.06+smoothstep(.68,.92,flicker)*.34+fresnel*fresnel*.42);
		uv += vec2(.0,-t*.29);
		rough = .19;
		if(layer==9){
			float pearl=smoothstep(.51,.87,flicker)*spray;
			base=mix(vec3(.014,.093,.132),vec3(.154,.467,.513),flicker);
			light*=.29+.21*spray;
			light+=vec3(.424,.613,.66)*pearl;
			rough=.146;
		}
		depth = .33;
	} else {
		// Die bernsteinfarbenen Scheiben leuchten am Abend ohne zusätzliche Lichtquellen.
		float glow = 1.-smoothstep(.19,.89,length(vec2(local.x*1.14,local.y-1.58)));
		float fire = (.56+.34*grain.g+.076*sin(TIME*2.35+world.x))*(.50+glow*.52+variation*.38);
		vec3 amber = mix(vec3(.58,.095,.013),vec3(1.,.452,.075),glow);
		base = mix(vec3(.084,.045,.023),vec3(.046,.089,.129),1.-glow)*fire;
		float room=fract(sin(dot(floor(MODEL_MATRIX[3].xz*.53),vec2(8.631,51.74)))*1234.53);
		float awake=1.-.955*omg_night*smoothstep(room,room+.069,omg_late*.93);
		light = mix(amber,vec3(1.,.083,.01),charred)*fire*(.72+3.06*omg_night)*awake;
		base*=.28+.72*awake;
		rough = .3;
		depth = .19;
	}
	base *= 1.-foot*.28;
	base = mix(base,base*vec3(1.16,1.09,.92)+.014,pale);
	base = mix(base,base*vec3(.48,.29,.26),charred);
	// Kleine Haarrisse werden zu breiten, rußigen Fugen. Die beschädigte
	// Schieferdeckung zeigt das dunkle Holz unter einzelnen Schindeln.
	float harm = max(state.x,state.w);
	if (harm>.058 && layer<=4){
		float seam = abs(grain.g*.67+weather.b*.33-.511);
		float crack = 1.-smoothstep(.002,.006+.024*harm,seam);
		float chip = 1.-smoothstep(.0,.046*harm,seam);
		float broken = smoothstep(.1,.37,harm);
		base = mix(base,vec3(.034,.017,.011),max(crack,chip*.62)*broken);
		base *= 1.-harm*.21;
		#ifndef SHINGLES
		if(layer==3){
			vec2 roof = floor(world.xz*vec2(2.6,3.8));
			float lost = fract(sin(dot(roof,vec2(74.38,4.14)))*357.84);
			float bare = step(lost,max(0.,harm-.35)*.72);
			base = mix(base,vec3(.062,.029,.012)*(.71+grain.r),bare);
			depth *= 1.-bare;
		}
		#endif
	}
	// Auf den Dachschrägen bleibt die Maserung unter der dünnen Schneedecke.
	if(omg_year.z+omg_year.w>.001 && layer!=7 && layer!=9 && layer!=5){
		float shelf=smoothstep(.32,.79,normal_world.y+.13*(grain.g-.4));
		float icy=max(omg_year.z,omg_year.w*.43);
		float snow=smoothstep(.1,.78,icy+.28*(grain.r-.5))*shelf*(1.-harm);
		base=mix(base,vec3(.53,.641,.768)*(.57+.57*grain.g),snow*(layer==3?.894:(layer==0?.91:.73)));
		rough=mix(rough,.785,snow);
		depth*=1.-.47*snow;
	}
	float ash = state.x*smoothstep(.22,.74,grain.b+state.x*.67);
	if(abs(vision)>.002 && layer<=4){
		float gilt = smoothstep(.44,.67,grain.b+.095*grain.r);
		vec3 moon = mix(vec3(.318,.427,.527),vec3(.884,.766,.501),gilt);
		vec3 ember = mix(vec3(.033,.016,.034),vec3(.43,.047,.009),gilt);
		base = mix(base, (vision>.0 ? moon : ember)*(.19+.92*grain.g)*(.39+base*1.69),abs(vision)*.64);
	}
	ALBEDO = mix(base,vec3(.017,.012,.014),ash)*cloud_shade(world.xz);
	ROUGHNESS = mix(rough,.184,omg_center.w*.82*smoothstep(.0,.63,normal_world.y));
	AO = ao;
	AO_LIGHT_AFFECT = .57;
	#ifdef JOINED
	if(layer==2) NORMAL_MAP=vec3(texture(lime_relief,uv).rg,1.);
	else if(layer==3 || layer==4) NORMAL_MAP=vec3(texture(rock_relief,uv).rg,1.);
	else if(layer==5) NORMAL_MAP=vec3(texture(pane_relief,uv).rg,1.);
	else NORMAL_MAP=vec3(texture(relief,uv).rg,1.);
	#else
	NORMAL_MAP = vec3(texture(relief,uv).rg,1.);
	#endif
	NORMAL_MAP_DEPTH = depth;
	SPECULAR = .27;
	#ifdef SHINGLES
	if(layer==3 && omg_center.w>.04 && omg_year.z<.4 && -VERTEX.z<38.){
		vec2 spot=world.xz*6.37;
		float seed=fract(sin(dot(floor(spot),vec2(34.15,81.79)))*418.263);
		float age=fract((calm?.0:TIME*1.98)+seed);
		vec2 local_drop=fract(spot)-vec2(.33+.34*seed,.37+.26*fract(seed*9.));
		float drop=(1.-smoothstep(.027,.064,abs(length(local_drop)-.24*age)))*(1.-age)*omg_center.w;
		ROUGHNESS=mix(ROUGHNESS,.084,drop);
		SPECULAR+=.44*drop;
		ALBEDO+=vec3(.143,.17,.205)*drop;
	}
	#endif
	EMISSION = light*(1.-ash)+omg_glow.rgb*state.y*(.11+1.2*pow(max(0.,1.-abs(dot(NORMAL,VIEW))),2.5));
}
