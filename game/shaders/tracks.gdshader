shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
#include "ground.gdshaderinc"
instance uniform float date;
varying flat float kind;
varying flat float strength;
void vertex(){
	kind=INSTANCE_CUSTOM.x;
	strength=1.-smoothstep(3.,16.,date-INSTANCE_CUSTOM.y);
	vec3 wp=MODEL_MATRIX[3].xyz;
	strength*=1.-smoothstep(.15,.83,textureLod(omg_splat,map_uv(wp.xz),0.).g);
	if(strength<.01) VERTEX*=.0;
}
float oval(vec2 p, vec2 r){return length(p/r);}
void fragment(){
	vec2 p=UV*2.-1.;
	p.x=abs(p.x);
	float d;
	if(kind<.5){
		d=oval(p-vec2(.238+.09*p.y,.0),vec2(.185,.73));
	} else if(kind==2.){
		d=min(oval(p-vec2(.0,-.27),vec2(.38,.57)),oval(p-vec2(.0,.54),vec2(.32,.26)));
	} else {
		d=oval(p-vec2(.0,.28),vec2(.56,.46));
		d=min(d,oval(p-vec2(.226,-.535),vec2(.188,.26)));
		d=min(d,oval(p-vec2(.626,-.252),vec2(.163,.221)));
		if(kind>2.5) d=min(d,oval(p-vec2(.789,.154),vec2(.126,.172)));
	}
	ALBEDO=mix(vec3(.065,.108,.174),vec3(.69,.85,.96),smoothstep(.72,1.04,d));
	ROUGHNESS=.9;
	ALPHA=.77*strength*(1.-smoothstep(.98,1.24,d));
}
