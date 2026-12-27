shader_type spatial;
// Bewohner: Skelettbewegung aus einer Textur, damit Hunderte Figuren in einem Aufruf laufen.
// CUSTOM0 Knochen, CUSTOM1 Gewichte. INSTANCE_CUSTOM: Bewegung (+16 * vorige + Restanteil), Phase, Aussehen, Beruf (+0.5 alt).
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform sampler2D cloth_n : filter_linear_mipmap, repeat_enable;
uniform vec4 clips[16];               // erste Zeile, Zeilen, Dauer, Schrittlänge in m (0 = im Stand)
uniform int detail = 2;               // 2 vier Knochen mit Zwischenbild, 1 zwei Knochen, 0 ein Knochen
varying float tunic; varying vec3 tone; varying float rough; varying vec3 back; varying vec3 lp;
mat4 bone(int b, int row) { vec4 x = texelFetch(bones, ivec2(b * 3, row), 0), y = texelFetch(bones, ivec2(b * 3 + 1, row), 0), z = texelFetch(bones, ivec2(b * 3 + 2, row), 0); return mat4(vec4(x.x, y.x, z.x, 0.0), vec4(x.y, y.y, z.y, 0.0), vec4(x.z, y.z, z.z, 0.0), vec4(x.w, y.w, z.w, 1.0)); }
mat4 pose(ivec4 b, vec4 w, int row) { if (detail == 0) return bone(b.x, row); mat4 m = bone(b.x, row) * w.x + bone(b.y, row) * w.y; if (detail == 1) return m / max(w.x + w.y, 0.01); return m + bone(b.z, row) * w.z + bone(b.w, row) * w.w; }
vec3 ramp(vec3 a, vec3 b, vec3 c, vec3 d, float t) { t = fract(t) * 4.0; return t < 1.0 ? a : t < 2.0 ? b : t < 3.0 ? c : d; }
// clips.w > 0: Schrittbewegung, INSTANCE_CUSTOM.y ist die Phase aus der zurückgelegten Strecke. Sonst läuft sie nach der Uhr.
mat4 play(vec4 c, ivec4 pb, vec4 pw, float look, float phase) {
	float f = fract((c.w > 0.5 ? 0.0 : TIME * (0.92 + look * 0.16) / c.z) + phase) * c.y; int a = int(f); mat4 m = pose(pb, pw, int(c.x) + a);
	if (detail == 2) { int n = a + 1 >= int(c.y) ? 0 : a + 1; m = m * (1.0 - fract(f)) + pose(pb, pw, int(c.x) + n) * fract(f); } return m;
}
void vertex() {
	int code = int(INSTANCE_CUSTOM.x + 0.001); float left = fract(INSTANCE_CUSTOM.x + 0.001); float look = INSTANCE_CUSTOM.z; ivec4 pb = ivec4(CUSTOM0 * 255.0 + 0.5); vec4 pw = CUSTOM1;
	mat4 m = play(clips[code & 15], pb, pw, look, INSTANCE_CUSTOM.y); if (detail == 2 && left > 0.02) { float k = left * left * (3.0 - 2.0 * left); m = m * (1.0 - k) + play(clips[(code >> 4) & 15], pb, pw, look, INSTANCE_CUSTOM.y) * k; }
	lp = VERTEX;
	int reg = int(COLOR.a * 16.0); int job = int(INSTANCE_CUSTOM.w); float old = fract(INSTANCE_CUSTOM.w) > 0.4 ? 1.0 : 0.0; float r1 = fract(look * 17.31), r2 = fract(look * 41.77), r3 = fract(look * 97.13);
	// Knollennasen, kräftige Silhouetten und ein federnder Gang. Die Stiefel
	// bleiben auf dem Skelett, damit die zurückgelegte Strecke weiter passt.
	float stout = smoothstep(.1,.92,r1);
	float torso = smoothstep(.32,.94,lp.y)*(1.-smoothstep(1.19,1.55,lp.y));
	if(pb.x==6) {
		VERTEX.xz *= .91+.16*r2;
		VERTEX.y = 1.67+(VERTEX.y-1.67)*(.93+.15*r3);
		if (reg==0 && lp.z>.19) VERTEX.z += .019*r2;
	}
	if (reg==13) {
		float beat = fract(TIME*.28+look);
		VERTEX.y = 1.697+(VERTEX.y-1.697)*smoothstep(.0,.017,abs(beat-.5));
	}
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(m)*NORMAL);
	VERTEX.xz *= 1.11 + torso*(.13+stout*.33);
	VERTEX.y -= (.19+.125*stout)*smoothstep(.15,1.13,VERTEX.y);
	if ((code & 15)==1 || (code & 15)==2) {
		float stride = INSTANCE_CUSTOM.y*6.2831853;
		VERTEX.y += (1.-cos(stride*2.))*.027*smoothstep(.18,1.,lp.y);
		VERTEX.x += .048*sin(stride)*smoothstep(.75,1.68,lp.y);
	}
	vec3 col = COLOR.rgb; rough = 0.85; back = vec3(0.0); vec2 sp = spread((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz);
	if (reg == 0) { col *= mix(vec3(1.16, 1.12, 1.08), vec3(0.42, 0.34, 0.30), pow(r1, 1.4)); rough = 0.55; back = vec3(0.30, 0.07, 0.04) * 0.4; }
	else if (reg <= 3 || reg == 10) { vec3 h = ramp(vec3(0.055, 0.032, 0.020), vec3(0.020, 0.015, 0.013), vec3(0.30, 0.165, 0.060), vec3(0.20, 0.055, 0.018), r2 + r1 * 0.3); h = mix(h, vec3(0.52, 0.51, 0.50), old); col *= h * 1.6; rough = 0.6; if (reg == 1 && r3 > 0.55 || reg == 2 && r3 <= 0.55 || reg == 3 && r2 > 0.45 + old * 0.4) VERTEX = vec3(0.0, 0.0, 0.0); }
	else if (reg == 4) {
		vec3 d = ramp(vec3(0.36, 0.13, 0.075), vec3(0.10, 0.18, 0.28), vec3(0.33, 0.25, 0.10), vec3(0.13, 0.22, 0.11), r3);
		if (job == 1) d = mix(vec3(0.42, 0.33, 0.17), vec3(0.24, 0.30, 0.13), r3); else if (job == 2) d = mix(vec3(0.14, 0.20, 0.10), vec3(0.24, 0.14, 0.07), r3); else if (job == 3) d = mix(vec3(0.28, 0.27, 0.26), vec3(0.20, 0.22, 0.26), r3); else if (job == 4) d = mix(vec3(0.45, 0.24, 0.08), vec3(0.30, 0.18, 0.10), r3); else if (job == 5) d = mix(mix(vec3(0.60, 0.57, 0.50), vec3(0.74, 0.62, 0.34), sp.x), vec3(0.16, 0.02, 0.02), sp.y); else if (job == 6) d = mix(vec3(0.17, 0.12, 0.28), vec3(0.09, 0.24, 0.26), r3); else if (job == 8) d = mix(vec3(0.42, 0.07, 0.05), vec3(0.22, 0.05, 0.06), r3); else if (job == 7) d = ramp(vec3(0.55, 0.20, 0.10), vec3(0.14, 0.32, 0.42), vec3(0.58, 0.42, 0.11), vec3(0.24, 0.38, 0.14), r3);
		col = max(vec3(.015),d*1.32-.064);
		if (lp.y>1.55) col = ramp(vec3(.66,.043,.018),vec3(.01,.28,.33),vec3(.47,.115,.38),vec3(.065,.16,.51),r2);
		if (lp.y>1.55 && job==4) col = vec3(.43,.16,.03);
		if (lp.y<.69 && job!=6) col *= vec3(.51,.43,.37);
	}
	else if (reg == 5) { vec3 d = ramp(vec3(0.62, 0.56, 0.44), vec3(0.30, 0.22, 0.14), vec3(0.42, 0.36, 0.27), vec3(0.22, 0.24, 0.27), r2); if (job == 5) d = mix(vec3(0.66, 0.48, 0.16), vec3(0.40, 0.05, 0.03), sp.y); col *= d * 1.25; }
	else if (reg == 7) rough = 0.4; else if (reg == 9) rough = 0.12;

	if (reg==14 && job!=4) VERTEX = vec3(0.);
	if (reg==11 && job!=1 && job!=2) VERTEX = vec3(0.);
	if (reg==12 && (job==1 || job==2 || job==4)) VERTEX = vec3(0.);
	if (reg==13) rough = .27;
	if (sp.y > 0.0 && reg >= 4) col *= mix(vec3(1.0), vec3(0.55, 0.42, 0.42), sp.y);
	tunic = float(reg==4 || reg==5);
	tone = col * cloud_shade((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz);
}
void fragment() { vec3 n = texture(cloth_n, lp.xy * 1.9 + lp.zy * 0.7).rgb; ALBEDO = tone * mix(0.86, 1.10, n.b); if(tunic>.5 && lp.y<1.46) {
		if (lp.z>.07 && lp.y>1.085 && abs(lp.x)<.15) {
			float seam = abs(abs(lp.x)-(.016+(lp.y-1.09)*.315));
			float lace = 1.-smoothstep(.004,.012,seam);
			ALBEDO = mix(ALBEDO,vec3(.11,.032,.011),1.-smoothstep(.012,.024,seam));
			ALBEDO = mix(ALBEDO,vec3(.87,.41,.062),lace);
			float button = length(vec2(lp.x,mod(lp.y,.059)-.03));
			ALBEDO = mix(ALBEDO,vec3(1.,.55,.14),1.-smoothstep(.009,.014,button));
		}
		float stitch = sin((lp.x+lp.z)*86.);
		float hem = min(abs(lp.y-.765),abs(lp.y-.31));
		float braid = abs(hem-.025-stitch*.012);
		float gold = (1.-smoothstep(.005,.011,braid))*(1.-smoothstep(.003,.018,fwidth(lp.y)));
		ALBEDO *= 1.-.49*(1.-smoothstep(.034,.056,hem));
		ALBEDO = mix(ALBEDO,vec3(.91,.48,.12),gold*.88);
	}
	ROUGHNESS = rough; SPECULAR = 0.3; BACKLIGHT = back; if (!FRONT_FACING) NORMAL = -NORMAL; }
