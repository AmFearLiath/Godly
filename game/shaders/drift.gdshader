shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
uniform vec4 air;
uniform float slow = 1.;
varying vec4 tint;
varying float shape;
float hash(float n){return fract(sin(n*5.63+73.3)*3435.64);}
void vertex(){
	float id=float(INSTANCE_ID);
	float seed=hash(id+.4);
	float t=TIME*slow;
	vec2 origin=MODEL_MATRIX[3].xz;
	float p=hash(id+.86);
	bool snow=air.w>.001 && p<air.w*1.8;
	bool leaf=!snow && air.z>.01 && p<air.z+.1;
	bool fly=!snow && !leaf && air.y>air.x;
	float rate=snow?.19:leaf?.132:.055;
	float age=fract(seed+t*rate*(.68+.46*p));
	vec2 drift=vec2(.73,.41)*omg_wind*t*(fly?.06:.56)+vec2(sin(t+p*9.),cos(t+seed*11.))*.44;
	vec2 rel=mod(vec2(hash(id+.234),hash(id+.63))*50.+drift-origin+25.,50.)-25.;
	vec2 at=origin+rel;
	float ground=height_at(at);
	float trees=textureLod(omg_splat,map_uv(at),0.).r;
	float h=snow?(.04+(1.-age)*14.):leaf?(.05+(1.-age)*6.7):(.6+p*2.7+.31*sin(t+id));
	vec3 world=vec3(at.x,ground+h,at.y);
	float d=distance(CAMERA_POSITION_WORLD,world);
	float cover=(1.-smoothstep(17.,24.,length(rel)))*smoothstep(1.05,3.,d)*smoothstep(.0,.11,age)*(1.-smoothstep(.87,1.,age));
	float radius=snow?.072:leaf?.159:fly?.143:.071;
	float pulse=.5+.5*sin(t*(1.9+seed)+id);
	shape=leaf?1.:0.;
	if(snow) tint=vec4(.9,.95,1.,.79*min(1.,air.w*4.));
	else if(leaf) tint=vec4(mix(vec3(.64,.082,.01),vec3(.99,.48,.024),seed),air.z*(.18+.82*trees));
	else if(fly) tint=vec4(3.2,2.1,.38,air.y*pulse);
	else tint=vec4(1.45,1.16,.41,air.x*.58);
	tint.a*=cover*smoothstep(-.24,.32,ground);
	vec2 offset=VERTEX.xy*radius*(.54+.88*seed);
	float a=t*3.+id;
	if(leaf) offset=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*vec2(offset.x*(.56+.31*sin(a*1.61)),offset.y);
	VERTEX=(VIEW_MATRIX*vec4(world,1.)).xyz+vec3(offset,0.);
	POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	vec2 d=UV*2.-1.;
	float fade=1.-smoothstep(.074,.92,dot(d,d));
	if(shape>.5) fade=1.-smoothstep(.66,.93,abs(d.x)+abs(d.y)*.87);
	ALBEDO=tint.rgb;
	ALPHA=tint.a*fade;
}
