shader_type canvas_item;
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
global uniform vec4 omg_gold : source_color;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
uniform vec2 extent;
uniform float deed = 0.;
uniform bool calm;
uniform bool bright_ink;
varying vec2 tile;

void vertex(){ tile=VERTEX; }

float seam(float x,float width){
	return 1.-smoothstep(width*.18,width,abs(x));
}

void fragment(){
	vec2 q=min(tile,extent-tile);
	float d=min(q.x,q.y);
	float t=calm ? 0. : TIME;
	float good=omg_divine;
	float dark=omg_infernal;
	float moon=max(0.,1.-good-dark);
	float glow=1.-smoothstep(2.,11.,d);
	float edge=1.-smoothstep(1.6,2.1,d);
	float gild=seam(d-4.1,.72);
	vec2 uv=tile*.0036;
	vec3 mist=texture(mineral,uv).rgb;
	vec3 quartz=texture(mineral,uv*2.7+.195*mist.rg).rgb;
	float cloud=smoothstep(.22,.77,mist.g*.65+quartz.b*.35);
	float vein=mist.r+.097*quartz.r+.04*quartz.b-.57;
	float crack=seam(vein,.011)+.34*seam(vein+.029*quartz.g,.005);
	float lace=seam(quartz.g+.106*mist.g-.53,.009);
	float wave=pow(max(0.,cos(tile.x*.014-t*.71+tile.y*.006)),22.);
	float flash=abs(deed);
	vec3 sun=mix(vec3(1.,.945,.703),vec3(1.,.335,.076),dark);
	vec3 c=COLOR.rgb;
	// Licht bleibt am Rand. Die Mitte hat unter der Schrift einen engen Helligkeitsbereich.
	if(d>1.8 && COLOR.a>.84){
		vec3 rock=(mist.b-.47)*vec3(.069,.055,.05);
		rock+=moon*(vec3(.045,.03,.004)*crack-vec3(.028,.021,.011)*lace);
		rock+=vec3(.084,.052,.006)*(cloud-.48)*good;
		rock+=dark*(.5-cloud)*vec3(.054,.031,.027);
		rock+=vec3(.086,.024,.002)*dark*crack;
		rock+=wave*good*.017;
		c+=clamp(rock,vec3(-.028),vec3(bright_ink?.024:.065));
		// Glas ist nur bei fester, dunkler Tinte durchscheinend.
		if(!bright_ink) COLOR.a*=1.-good*(.085+.059*cloud)*(1.-smoothstep(.0,.21,dark));
	}
	if(d>=0.){
		float level=sin(tile.x*.04+tile.y*.064+mist.b*2.4)*.5+.5;
		vec3 gold=mix(omg_gold.rgb*.62,sun,.18+.67*level);
		gold=mix(gold,vec3(.088,.063,.1),dark*.55);
		c=mix(c,gold,max(edge,gild*.59));
		c+=glow*(good*wave*.56+.15*gild+flash*.73)*mix(sun,omg_glow.rgb,step(deed,-.01));
		c+=glow*crack*vec3(1.,.23,.02)*dark*(.73+.24*sin(t*2.7+tile.y*.061));
		if(d<9.){
			float filigree=seam(d-4.6-2.*sin(tile.x*.113),.81);
			c=mix(c,gold,filigree*good*smoothstep(12.,32.,q.x)*.83);
			float arc=length(max(q-vec2(16.),vec2(0.)));
			float cell=floor(arc/17.);
			float x=fract((arc-t*(1.7+dark*2.))/17.)-.5;
			float y=(d-4.5-2.1*sin(6.7*cell+t))*.105;
			float star=seam(x*y,.007)*(1.-smoothstep(.0,.47,length(vec2(x,y))));
			float spark=smoothstep(.33,.86,.5+.5*sin(cell*7.9+t*2.2));
			c+=star*spark*(good+dark)*sun;
		}
	}
	COLOR.rgb=c;
}
