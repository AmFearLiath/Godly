shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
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

float fall(vec2 uv,vec2 origin,float w,float h){
	vec2 q=(uv-origin)/vec2(w,h);
	return smoothstep(0.,.09,q.y)*(1.-smoothstep(.72,1.,q.y))*(1.-smoothstep(.37,.63,abs(q.x-.19*q.y)));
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
		float stream=fall(uv,vec2(.151,.412),.029,.13)+fall(uv,vec2(.286,.40),.023,.13)+fall(uv,vec2(.247,.483),.021,.138)+fall(uv,vec2(.334,.556),.017,.082);
		float water=texture(noise_tex,uv*vec2(36.,5.)-vec2(0.,t*.74)).r;
		float river=smoothstep(.04,.26,land.g-land.r)*smoothstep(.64,.77,uv.y)*(1.-smoothstep(.08,.19,abs(uv.x-.5)));
		land+=vec3(.48,.65,.76)*stream*(water+smoke*.4);
		land+=vec3(.65,1.,1.)*river*smoothstep(.56,.78,texture(noise_tex,uv*vec2(6.,95.)+vec2(0.,t*.9)).g);
		float lava=smoothstep(.57,.84,land.r-land.b)*smoothstep(.32,.43,uv.y)*smoothstep(.61,.76,uv.x);
		land+=vec3(1.,.22,.025)*lava*water;
		land+=vec3(.22,.15,.13)*smoothstep(.52,.9,smoke)*(1.-smoothstep(.38,.57,uv.y));
		land*=mix(vec3(1.),vec3(1.14,1.06,.92),omg_divine);
		land*=mix(vec3(1.),vec3(.98,.52,.56),omg_infernal);
		land*=1.-.46*smoothstep(.37,.99,length(p));
		c=mix(c,land,smoothstep(.0,.68,open*1.5-.48*length(p)+.11*(smoke-.5)));
	}
	ALBEDO=c+vec3(1.,.66,.22)*flash*core;
}
