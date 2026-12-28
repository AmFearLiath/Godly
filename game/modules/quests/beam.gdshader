shader_type spatial;
// Lichtsäule über dem Ziel einer Aufgabe: unten kräftig, nach oben auslaufend, von nah durchsichtig.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform bool calm;
varying float up;
varying float far;
void vertex() { up = 1.0 - UV.y * 2.0; float d = distance(CAMERA_POSITION_WORLD, NODE_POSITION_WORLD); far = smoothstep(20.0, 90.0, d); VERTEX.xz *= 1.0 + d * 0.004; }
void fragment() {
	float t = calm ? .68 : TIME;
	float ray = abs(dot(normalize(NORMAL), VIEW));
	float edge = smoothstep(.08,.99,ray);
	float core = pow(ray,12.);
	vec2 uv = vec2(UV.x*41.,up*84.-t*.78);
	vec2 cell = floor(uv);
	vec2 rnd = fract(sin(vec2(dot(cell,vec2(8.47,194.7)),dot(cell,vec2(41.3,83.8))))*4347.);
	float dust = 1.-smoothstep(.01,.154,length((fract(uv)-.26-.47*rnd)*vec2(.66,1.31)));
	dust *= smoothstep(.49,.74,rnd.x)*(.68+.32*sin(rnd.y*22.+t*2.7));
	float pulse=.91+.09*sin(t*1.78-up*8.);
	float spiral = .5+.5*cos(UV.x*18.84956+up*33.-t*1.27);
	float thread = pow(spiral,26.)*edge;
	float light = (.161*edge+.27*core+.157*thread)*pulse+1.49*edge*dust;
	ALBEDO = tint.rgb*light*(1.-smoothstep(.01,.68,up))*mix(.335,1.56,far)*smoothstep(-.02,.054,up);
}
