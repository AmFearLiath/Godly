shader_type spatial;
// Zeiger über Dingen, die eine Aufgabe braucht: schwebt, dreht sich und leuchtet auch hinter Laub noch schwach.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_test_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform bool calm = false;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
varying float ring;
varying float edge;
void vertex() {
	ring = UV.x;
	edge = UV.y;
	float t = calm ? 0. : TIME;
	if (ring < .5) {
		float a = t * 1.6;
		float dist = length((MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz);
		VERTEX *= 1.+.135*smoothstep(56.,131.,dist);
		mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX.xz = turn * VERTEX.xz;
		NORMAL.xz = turn * NORMAL.xz;
		VERTEX.y += 3.1 + .28 * sin(t * 3.1 + float(INSTANCE_ID));
	} else {
		VERTEX.xz *= calm ? 1.2 : 1. + .35 * fract(t * .7);
		VERTEX.y += .12;
	}
}
void fragment() {
	float z = texture(depth, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z, 1.);
	float behind = step(-v.z / v.w + .25, -VERTEX.z);
	vec3 n = normalize(NORMAL);
	float shine = .62 + .38 * dot(n, normalize(vec3(-.35, .8, .5))) + .55 * pow(1. - abs(dot(n, VIEW)), 2.);
	float t = calm ? .4 : fract(TIME * .7);
	float crown=1.-smoothstep(.026,.073,abs(edge));
	float facet=pow(max(0.,dot(reflect(-VIEW,n),normalize(vec3(.32,.54,.8)))),10.);
	float fire=pow(max(0.,1.-abs(dot(n,VIEW))),4.);
	vec3 gold=vec3(2.2,1.23,.31);
	vec3 gem=mix(tint.rgb*shine*1.35,gold,crown*.88)+vec3(1.,.87,.67)*(facet*1.4+fire*.93);
	ALBEDO = ring < .5 ? gem : mix(tint.rgb * 1.35,gold,.3);
	ALPHA = (ring < .5 ? .96 : (1. - t) * smoothstep(0., .4, edge) * smoothstep(1., .75, edge)) * mix(1., .34, behind);
}
