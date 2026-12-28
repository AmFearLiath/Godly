shader_type spatial;
// Lange Fellsträhnen als gebogene Bänder (art/kreatur.py, `strands`). UV.y und CUSTOM0.w: Weg von der Wurzel zur Spitze.
// Das Licht folgt der Haarrichtung: weicher Übergang, zwei Glanzstreifen und leuchtende Ränder im Gegenlicht.
render_mode cull_disabled, specular_disabled, alpha_to_coverage;
#include "coat.gdshaderinc"
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 rp; varying float way; varying vec4 own; varying vec3 dir;
void vertex() {
	rp = CUSTOM0.xyz; way = CUSTOM0.w; own = CUSTOM1; vec3 t = normalize(TANGENT);
	float grow = mix(1.0, gene.x, 0.65) * (1.0 - 0.25 * state.y); VERTEX += t * own.y * way * (grow - 1.0);
	vec2 w = textureLod(noise_tex, rp.xz * 0.31 + vec2(TIME * 0.06, TIME * 0.045) + own.x * 0.04, 0.0).rg - 0.5;
	VERTEX += (vec3(w.x, -abs(w.y) * 0.4, w.y) * 0.55 - NORMAL * 0.30 * state.y) * way * way * own.y; VERTEX += (vec3(w.x,.48+w.y,.42)*breeze.y-t*.64*brushed(rp))*own.y*way*way;
	VERTEX += mane(rp)*own.y*way*way*1.52;
	VERTEX += (NORMAL*.27-t*.19)*max(pelage.w-1.,0.)*own.y*way;
	dir = (MODELVIEW_MATRIX * vec4(t, 0.0)).xyz;
}
void fragment() {
	vec4 s = texture(strands, UV); vec4 nz = texture(noise_tex, rp.zy * 0.23 + rp.x * 0.11);
	// Ferne Strähnen dürfen beim Verkleinern nicht ausdünnen.
	vec2 px = fwidth(UV * vec2(textureSize(strands, 0))); float mip = max(0.5 * log2(max(dot(px, px), 1e-4)), 0.0);
	ALPHA = clamp(s.a * (1.0 + mip * 0.30), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.31+own.x*.12; ALPHA_ANTIALIASING_EDGE = 0.30; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(strands, 0));
	if(lean>.0) ALPHA*=1.-lean*smoothstep(.45,.71,nz.g+.29*own.x);
	// Durchsichtige Flügel eines Haarbands brauchen keine zweite Lichtrechnung.
	if (ALPHA < 0.15) discard;
	// Einzelne Fasern entlang des Haarverlaufs trennen. Ausblenden, bevor
	// der Abstand kleiner als ein Bildpunkt wird.
	float near_fur=1.-smoothstep(5.,12.,-VERTEX.z);
	float lane=UV.x*141.+own.x*21.+way*way*(own.x-.5)*3.;
	float fine=near_fur*(1.-smoothstep(.15,.55,fwidth(lane)));
	float thread=fract(lane);
	float fiber=smoothstep(.02,.23,thread)*(1.-smoothstep(.83,1.,thread));
	ALPHA*=mix(1.,.26+.74*fiber,fine*smoothstep(.03,.46,way));
	float deep = smoothstep(0.0, 0.50, way); vec3 c = aged(coat_color(COLOR, nz), rp, nz) * mix(0.66, 1.30, own.x) * mix(0.30, 1.30, smoothstep(0.25, 1.0, s.r));
	c *= mix(0.22, 1.0, deep) * mix(1.0, 1.32, smoothstep(0.55, 1.0, way)); c*=1.+fine*(fiber-.72)*.51; c = coat_state(c, way, rp.y, nz); ALBEDO = c;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = .8-.36*state.y; AO = COLOR.r * mix(0.30, 1.0, deep); AO_LIGHT_AFFECT = 0.65;
	EMISSION = coat_glow(coat_mark(rp + vec3(0.0, 0.0, (own.x - 0.5) * 0.02), COLOR.a), way * s.r * 1.35)+element_light(rp,nz.g);
	float up = clamp((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y,0.,1.);
	EMISSION += sky_fibers(c,rp,way,NORMAL,VIEW,dir,up,nz.g);
	ALBEDO *= 1.+.22*way*pelage.w;
}
void light() {
	vec3 t = normalize(dir); float nl = dot(NORMAL, LIGHT), tl = dot(t, LIGHT), tv = dot(t, VIEW); float sl = sqrt(max(1.0 - tl * tl, 0.0)), sv = sqrt(max(1.0 - tv * tv, 0.0));
	vec3 l = LIGHT_COLOR * ATTENUATION / PI; DIFFUSE_LIGHT += l * clamp((nl + 0.28) / 1.28, 0.0, 1.0) * mix(0.72, 1.0, sl);
	float h = max(sl * sv - tl * tv, 0.0), on = smoothstep(-0.15, 0.45, nl); SPECULAR_LIGHT += l * on * (pow(h, 42.0) * 0.055 + ALBEDO * pow(h, 11.0) * 0.42) * (.74 + gene.w+state.y*.71);
	// Gegenlicht scheint durch die Spitzen
	float back = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 3.0) * way; DIFFUSE_LIGHT += l * back * 0.85;
}
