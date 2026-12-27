shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform float omg_divine;
global uniform float omg_infernal;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D vista : source_color,filter_linear_mipmap;
uniform int part;
uniform bool plain = false;
uniform float pulse = 0.;
uniform float clock = 0.;
varying vec3 p;

void vertex() { p = VERTEX; }

void fragment(){
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float fleck = texture(grain,p.xy*1.7+p.z*.06).r;
	float cloud = texture(grain,p.xy*.34).g;
	float band = dot(n,vec3(-.44,.78,.28));
	float polish = exp(-abs(band-.67)*16.)+exp(-abs(band+.54)*28.)*.55;
	float ray = exp(-abs(p.x-.46*p.y+5.*sin(clock*.47))*7.);
	float day = omg_divine;
	float dusk = omg_infernal;
	float edge = 1.-abs(n.z);
	vec3 gold = mix(vec3(.105,.022,.006),vec3(1.65,.71,.12),clamp(.3+band+.4*(cloud-.5),0.,1.));
	gold += vec3(2.5,2.1,1.35)*(polish+.4*ray+max(0.,band-.7)*4.);
	vec3 c = gold;
	if (part==0) { // Ziselierte Schauseite mit einer dunklen Horizontspiegelung.
		float h = clamp(p.y>1.41 ? (p.y-1.42) : (p.y+.39)*.58,0.,1.);
		float valley = exp(-abs(h-.422)*12.);
		vec3 face = mix(vec3(1.03,.371,.021),vec3(1.84,1.23,.54),smoothstep(.44,.94,h));
		face = mix(face,vec3(.42,.075,.004),valley*.86);
		face += vec3(.84,.51,.18)*exp(-abs(h-.17)*10.);
		face *= .72+fleck*.3+cloud*.3;
		c = mix(face,gold,smoothstep(.01,.18,edge))+ray*vec3(1.3,1.1,.72);
		c += pulse*vec3(1.4,.74,.19);
	} else if(part==1 || part==9) {
		c = vec3(.015,.006,.009)+vec3(.09,.038,.018)*max(band,0.);
	} else if(part==2 || part==10){
		c = gold*vec3(.44,.26,.16);
	} else if(part==3){
		vec2 uv = vec2(.5-p.x*.136,.5-(p.y-1.)*.169);
		c = texture(vista,uv).rgb*.8;
		float rim=length((uv-.5)*2.);
		c*=1.-.84*smoothstep(.73,1.,rim);
		if(!plain) c*=mix(.016,1.,smoothstep(1.04,2.57,abs(p.y-1.)+.06*abs(p.x)));
	} else if(part==4){
		c=vec3(.068,.005,.009)+gold*vec3(.42,.096,.06)*(.3+cloud);
	} else if(part==5){
		c=mix(vec3(.006,.04,.16), vec3(.05,.81,2.7), smoothstep(-.25,.84,band)) + vec3(.55,1.,1.4)*polish;
	} else if(part==6){
		c=mix(vec3(.15,.16,.25),vec3(1.5,1.33,1.02),clamp(.34+band*.66+fleck*.26,0.,1.));
		c+=vec3(.85,.82,.77)*polish;
	} else if(part==7){
		c=vec3(.72,.018,.009)*(.15+cloud*.9+fleck*.33+max(band,0.));
	}
	if(part!=1){
		c *= mix(vec3(1.),vec3(1.18,.49,.39),dusk*.82);
		c = mix(c,c*vec3(1.16,1.12,1.32)+vec3(.08,.063,.032),day*.8);
	}
	ALBEDO=c;
}
