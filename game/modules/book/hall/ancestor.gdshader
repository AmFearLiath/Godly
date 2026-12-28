shader_type canvas_item;
render_mode unshaded;
uniform vec4 fur : source_color;
uniform float mask_strength;
uniform float horns;
uniform float ape;
uniform float gone;
uniform bool reverse_face;
void fragment() {
	vec2 p=UV;
	if(reverse_face) p.x=1.-p.x;
	vec2 face=(p-vec2(.5,.53))*1.13+vec2(.5);
	vec4 pic=texture(TEXTURE, vec2((clamp(face.x,.006,.994)+ape)*.5,clamp(face.y,.0,1.)));
	vec3 c=pic.rgb;
	// Leinwand und die beiden warmen Augen bleiben hell.
	float value=dot(c,vec3(.27,.57,.16));
	float colour=1.-smoothstep(.13,.33,c.r-c.b);
	float lock=abs(face.x-mix(.63,.32,ape)-.08*(face.y-.32));
	float blaze=1.-smoothstep(.015,.07+mask_strength*.16,lock);
	float mask=blaze*(1.-smoothstep(.27,.46,face.y));
	c=mix(c,c*mix(vec3(1.),.26+1.34*fur.rgb,.85),colour);
	c=mix(c,vec3(.99,.88,.71),mask*.76*mask_strength);
	float cheek=smoothstep(.12,.3,abs(face.x-.5))*smoothstep(.36,.6,face.y);
	c*=1.-cheek*mask_strength*.52*smoothstep(.29,.76,sin(54.*face.y-abs(face.x-.5)*22.));
	float alpha=pic.a*step(.0,face.y)*step(face.y,1.);
	// Die Hornlänge folgt dem Gen. Gebogene Spitzen sitzen vor der Mähne.
	float base_x=mix(.5+.056*(1.-ape),.455,ape);
	float h=clamp((.309-p.y)/(.115+.106*horns),0.,1.);
	float center=.132+.112*h-.062*h*h*h;
	float dx=abs(p.x-base_x)-center;
	float width=.062*(1.-h*h)+.001;
	float taper=1.-smoothstep(width-.009,width+.007,abs(dx));
	float horn=taper*smoothstep(.0,.09,h)*(1.-smoothstep(.93,1.,h));
	float highlight=exp(-130.*abs(dx+.014));
	vec3 ivory=mix(vec3(.076,.056,.12),vec3(.98,.77,.41),.24+.38*h+.14*sin(h*22.)+.26*highlight);
	c=mix(c,ivory,horn);
	alpha=max(alpha,horn);
	c=mix(c,vec3(.094,.227,.49)+vec3(.65,.689,.597)*value,gone*.925);
	COLOR=vec4(c,alpha);
}
