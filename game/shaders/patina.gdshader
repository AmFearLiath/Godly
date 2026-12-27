shader_type canvas_item;
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
global uniform vec4 omg_gold : source_color;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 extent;
uniform float deed = 0.;
uniform bool calm;
varying vec2 tile;
void vertex(){tile=VERTEX;}
void fragment(){
	vec2 q = min(tile,extent-tile);
	float d = min(q.x,q.y);
	float t = calm ? 0. : TIME;
	float mortal = max(0.,1.-omg_infernal-omg_divine);
	float border = 1.-smoothstep(3.,11.,d);
	vec3 stone = texture(grain,tile*.009).rgb;
	vec3 grainy = texture(grain,tile*vec2(.003,.084)+.054*stone.r).rgb;
	float veins = 1.-smoothstep(.0,.017,abs(stone.g+.04*grainy.r-.53));
	float crack = 1.-smoothstep(.004,.023,abs(stone.r+.107*grainy.g-.51));
	float pulse = .76+.24*sin(t*4.2+stone.b*15.);
	float glint = pow(max(0.,cos(tile.x*.029+tile.y*.013-t*1.72)),11.);
	float heat = clamp(omg_infernal+max(0.,-deed),0.,1.);
	vec3 c = COLOR.rgb;
	c *= 1.+(.5-grainy.r)*mortal*.167-omg_divine*veins*.047+omg_infernal*(stone.g-.5)*.49;
	c = mix(c,omg_gold.rgb,.066*mortal*border);
	c += border*(glint*omg_divine*.32+max(0.,deed)*.84)*omg_gold.rgb;
	c += (border+.035)*crack*heat*omg_glow.rgb*(.43+.75*pulse+abs(deed));
	COLOR.rgb=c;
}
