shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D riverbank : filter_linear_mipmap, repeat_disable;
uniform sampler2D vista : source_color, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform float omg_divine;
global uniform float omg_infernal;
uniform float time;
uniform float open;
uniform float aspect;
uniform vec2 travel;
uniform float flash;

void vertex() {
	// Projektionsfläche. Der Talboden liegt näher als die Berge am Horizont.
	float near_bank = smoothstep(.47,1.,UV.y)*(.24+abs(UV.x-.5)*1.48);
	float depth = 1.-.49*near_bank;
	VERTEX = VERTEX*depth + vec3(travel*near_bank, 1.-depth);
}

// Alle Strömungen liegen in den Koordinaten der Talbühne. Felsen, Brücke
// und Bauwerke bleiben vor den dahinter ziehenden Wetterfronten stehen.
float channel(vec2 p, vec2 a, vec2 b, float w) {
	vec2 d=b-a;
	float u=dot(p-a,d)/dot(d,d);
	float side=length(p-a-d*clamp(u,0.,1.));
	return 1.-smoothstep(w*.27,w,side);
}

vec3 weather(vec2 uv,vec3 land,float t) {
	float h=1.-smoothstep(.275,.386,uv.y);
	float sky=h*smoothstep(.22,.62,land.g+land.b)*(1.-smoothstep(.063,.21,land.r-land.b));
	// Die linke Seite ist vom Tempel und vom Blütenzweig eingerahmt.
	sky*=smoothstep(.208,.36,uv.x)*(1.-smoothstep(.688,.768,uv.x));
	vec2 ray=vec2(uv.x*2.,uv.y);
	vec2 a=ray*vec2(.65,1.22)-vec2(.016,.0007)*t;
	vec2 b=ray*vec2(1.37,2.)-vec2(.032,.002)*t;
	float farther=texture(noise_tex,a).r;
	float nearer=texture(noise_tex,b+farther*.125).g;
	float fine=texture(noise_tex,b*2.75-nearer*.12).b;
	float body=farther*.52+nearer*.35+fine*.13;
	float wisp=smoothstep(.448,.596,body);
	float rim=smoothstep(.485,.563,body)*(1.-smoothstep(.549,.612,body));
	vec3 shade=mix(vec3(.86,.91,1.),vec3(.32,.147,.273),smoothstep(.45,.741,uv.x));
	land=mix(land,shade*(.31+.64*nearer),sky*wisp*.55);
	land+=sky*rim*vec3(.39,.248,.17);
	float billow=texture(noise_tex,uv*vec2(2.6,2.1)+vec2(-.021,.038)*t+body*.184).r;
	float plume=1.-smoothstep(.04,.152,length((uv-vec2(.906,.101))*vec2(.88,1.48)));
	land=mix(land,vec3(.156,.051,.089)*(.62+farther),plume*smoothstep(.42,.68,billow)*.55);
	land+=plume*vec3(.94,.146,.014)*smoothstep(.39,.67,billow)*smoothstep(.085,.18,uv.y)*(1.-smoothstep(.11,.2,uv.y));
	float shafts=texture(noise_tex,vec2(atan(uv.x-.118,uv.y-.1)*.52+t*.009,.321)).g;
	land+=vec3(1.,.693,.323)*exp(-length((uv-vec2(.116,.097))*vec2(1.88,1.))*5.1)*pow(shafts,2.5)*.81;
	return land;
}

vec3 currents(vec2 uv,vec3 base,float t) {
	vec2 m = uv*vec2(1024.,576.);
	float river=smoothstep(.15,.83,textureLod(riverbank,uv,1.56).r);
	if(uv.x<.39 && uv.y>.37 && uv.y<.69){
		float pours=channel(m,vec2(155.,243.),vec2(159.,313.),17.)
			+channel(m,vec2(292.,234.),vec2(299.,291.),13.)
			+channel(m,vec2(256.,282.),vec2(265.,348.),12.)
			+channel(m,vec2(343.,322.),vec2(353.,365.),10.);
		vec2 q=vec2(m.x-m.y*.102,m.y);
		float striae=texture(noise_tex,q*vec2(.071,.011)-vec2(0.,t*.82)).g;
		float drops=texture(noise_tex,q*vec2(.25,.023)-vec2(0.,t*1.95)).r;
		float jet=clamp(.65*striae+.65*drops,0.,1.);
		base=mix(base,vec3(.14,.37,.467)+vec3(1.08,1.22,1.39)*smoothstep(.39,.89,jet),pours*river*.78);
		float mist=channel(m,vec2(134.,307.),vec2(182.,317.),19.)+channel(m,vec2(245.,354.),vec2(289.,351.),18.)+channel(m,vec2(305.,289.),vec2(329.,295.),16.);
		float spray=texture(noise_tex,uv*vec2(6.7,5.4)+vec2(-.126,.21)*t).b;
		base+=vec3(.87,.99,1.)*mist*river*smoothstep(.31,.73,spray)*.76;
	}
	if(uv.y>.53 && river>.001){
		float depth=smoothstep(.52,1.,uv.y);
		float flow=log(max(.048,uv.y-.493));
		vec2 q=vec2(uv.x*mix(41.,10.,depth),flow*14.);
		vec2 swell=texture(noise_tex,q*.29-vec2(0.,t*.38)).rg-.5;
		vec2 small=texture(noise_tex,q*.65+swell*.39-vec2(0.,t*.85)).gb-.5;
		vec2 ripple=(swell+.46*small)*vec2(.0021,.0087)*(.11+.89*depth);
		vec3 reflection=textureLod(vista,uv+ripple*river,0.).rgb;
		float spark=smoothstep(.384,.55,small.x+swell.y*.61)*smoothstep(.06,.32,base.b);
		base=mix(base,reflection+vec3(.39,.335,.248)*spark*(.23+depth),river*.89);
	}
	if(uv.x>.62 && uv.y>.12){
		// Das Abendrot hat dieselbe Farbe wie die Lava. Den Himmel ausnehmen.
		float volcano=1.-smoothstep(.056,.097,length((uv-vec2(.929,.222))*vec2(1.05,.82)));
		float cliff=smoothstep(.325,.406,uv.y)*smoothstep(.654,.742,uv.x);
		float hot=smoothstep(.18,.62,base.r-base.b)*max(volcano,cliff)*(1.-river);
		float run=channel(m,vec2(803.,260.),vec2(796.,294.),12.)+channel(m,vec2(795.,294.),vec2(737.,318.),11.)+channel(m,vec2(927.,247.),vec2(931.,277.),8.)+channel(m,vec2(878.,335.),vec2(851.,379.),9.);
		vec2 slope=vec2(m.x*.023,m.y*.024-m.x*.006);
		float flux=texture(noise_tex,slope-vec2(-.061,.281)*t).r;
		float crust=texture(noise_tex,slope*2.4-vec2(-.094,.69)*t+flux*.18).g;
		float current=smoothstep(.38,.75,.49*crust+.51*flux);
		float flicker=.5+.5*sin(t*4.6+uv.y*23.);
		float pool=hot*(.42+.58*clamp(run,0.,1.));
		base=mix(base,vec3(.399,.021,.005),pool*(1.-current)*.87);
		base+=vec3(2.22,.58,.026)*pool*(current+.14*flicker);
		base+=vec3(.95,.196,.03)*(1.-smoothstep(.0,.076,length(uv-vec2(.908,.17))))*flicker;
	}
	return base;
}

void fragment(){
	vec2 uv=UV;
	vec2 p=(uv-.5)*vec2(aspect,1.);
	float t=time;
	vec2 cloud = texture(noise_tex,uv*vec2(1.6,1.1)+vec2(t*.012,0.)).rg;
	float smoke=texture(noise_tex,p*vec2(1.3,1.9)+cloud*.51+vec2(.02*t,-.017*t)).g;
	float core=exp(-dot(p,p)*7.);
	vec3 dusk=mix(vec3(.015,.091,.18),vec3(.31,.044,.019),smoothstep(-.25,.25,p.x+cloud.r*.18));
	vec3 c=vec3(.003,.004,.014)+dusk*(.23+core*3.1)*pow(smoke*1.36,3.);
	c+= vec3(.23,.18,.11)*core*cloud.g;
	if(open>.001){
		vec3 land=texture(vista,uv).rgb;
		if(uv.y<.47) land=mix(land,weather(uv,land,t),1.-smoothstep(.34,.47,uv.y));
		land=currents(uv,land,t);
		land*=mix(vec3(1.),vec3(1.14,1.06,.92),omg_divine);
		land*=mix(vec3(1.),vec3(.98,.52,.56),omg_infernal);
		land*=1.-.46*smoothstep(.37,.99,length(p));
		c=mix(c,land,smoothstep(.0,.68,open*1.5-.48*length(p)+.11*(smoke-.5)));
	}
	ALBEDO=c+vec3(1.,.66,.22)*flash*core;
}
