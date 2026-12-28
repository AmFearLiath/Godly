shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "ground.gdshaderinc"
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cam;
uniform float after_rain = 0.;
uniform bool distant_grass = true;
uniform mat4 pads = mat4(0.);
uniform vec4 renew = vec4(0.);
instance uniform float cell = 1.0;
instance uniform float half_size = 64.0;
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 d = abs(w.xz - cam.xz);
	float k = clamp((max(d.x, d.y) / half_size - 0.80) / 0.16, 0.0, 1.0);
	vec2 g = w.xz / (cell * 2.0); w.xz -= fract(g) * cell * 2.0 * k;
	w.y = height_at(w.xz);
	if(pads[0].w>.0 && distance(pads[0].xy,w.xz)<17.) {
		float pressure=.0;
		for(int j=0;j<4;j++) {
			vec2 delta = (w.xz-pads[j].xy)*pads[j].w;
			pressure=max(pressure,pads[j].z*(1.-smoothstep(.08,1.67,dot(delta,delta))));
		}
		w.y -= .107*pressure*(1.-textureLod(omg_splat,map_uv(w.xz),0.).g);
	}
	wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = vec3(0.0, 1.0, 0.0);
}
struct Lay { vec3 c; float h; vec2 n; float r; float ao; };
Lay smp(vec2 uv, float i) { vec4 a = texture(tex_a, vec3(uv, i)); vec4 b = texture(tex_n, vec3(uv, i)); return Lay(a.rgb, a.a, b.rg * 2.0 - 1.0, b.b, b.a); }
void lay_add(inout Lay a, Lay b, float w) { a.c += b.c * w; a.h += b.h * w; a.r += b.r * w; a.ao += b.ao * w; }
// Felsfläche ohne sichtbare Wiederholung: zwei verschieden gedrehte Ausschnitte wechseln sich nach Rauschen und Höhe ab
Lay face(vec2 p, float layer, float far) {
	vec4 w = textureLod(omg_noise, p * 0.0047 + 0.31, 4.5); p += (w.rg - 0.5) * 14.0;
	p.y+=1.17*sin(.169*p.x+4.*w.b)+.014*p.x;
	p.x+=.38*sin(.461*p.y+7.*w.a); Lay a = smp(p * vec2(0.054, -0.054), layer); Lay b = smp(p.yx * vec2(0.036, 0.047) + 0.37, layer); b.n = b.n.yx * vec2(1.0, -1.0);
	float k = smoothstep(0.39, 0.67, w.b + (b.h - a.h) * 0.35); a.c = mix(a.c, b.c, k); a.h = mix(a.h, b.h, k); a.n = mix(a.n, b.n, k); a.r = mix(a.r, b.r, k); a.ao = mix(a.ao, b.ao, k);
	if (far > 0.0) { Lay q = smp(p * vec2(0.013, -0.0125) + 0.11, layer); a.c = mix(a.c, q.c, far); a.h = mix(a.h, q.h, far); a.n = mix(a.n, q.n, far); a.ao = mix(a.ao, q.ao, far); }
	return a;
}
void add(inout vec4 c, inout vec4 n, inout float r, Lay l, float w) { float k = w * (l.h * 0.8 + 0.25); k *= k; c += vec4(l.c * mix(0.55, 1.0, l.ao), 1.0) * k; n += vec4(l.n, l.ao, 1.0) * k; r += l.r * k; }
// Nur auf dem sichtbaren Weg. Grassäume und Kies gehen mit dem Weg in die
// Wiese über. Eingedrückte Sohlen bleiben auf unbefestigten Flecken sichtbar.
vec2 scatter(vec2 cell_id) {
	vec3 key = fract(cell_id.xyx*vec3(.1031,.1030,.0973));
	key += dot(key,key.yxz+33.33);
	return fract((key.xx+key.yz)*key.zy);
}

void roadside(inout Lay road, vec2 world, float coverage, float cobble, vec3 tint, vec4 grain, float dist) {
	float close = 1.-smoothstep(19.,48.,dist);
	float verge = smoothstep(.07,.31,coverage)*(1.-smoothstep(.49,.85,coverage));
	vec2 ground = mat2(vec2(.894,.448),vec2(-.448,.894))*world;
	if (verge>.01) {
		vec2 tile = ground*4.28+grain.rg*.92;
		vec2 seed = scatter(floor(tile));
		vec2 q = fract(tile)-.5-(seed-.5)*.49;
		vec2 rim = q*vec2(1.,1.47);
		float r = length(rim);
		float radius = .11+.135*seed.x;
		float pebble = (1.-smoothstep(radius-.043,radius+.046,r))*smoothstep(.51,.68,seed.y);
		float tuft = smoothstep(.41,.69,grain.b+seed.y*.08-r*.29);
		float t = close*verge;
		road.c = mix(road.c,tint*(.42+.5*seed.x),tuft*t*(1.-cobble)*mix(.51,.12,smoothstep(.22,.38,coverage)));
		vec3 rock = mix(vec3(.128,.093,.069),vec3(.55,.426,.318),seed.x)*(.87-rim.y);
		road.c = mix(road.c,rock,pebble*t);
		road.n += rim*pebble*t*1.76;
	}
	if(cobble<.92) {
		vec2 tile = ground*vec2(.91,.78)+grain.gb*.11;
		vec2 seed = scatter(floor(tile));
		vec2 p = fract(tile)-.5-(seed-.5)*.42;
		// Flachgedrückte Halme in der Mitte der Erdspur, keine Geometrie im Weg.
		vec2 track=abs(fract((world+omg_map.x)/omg_map.y+.5)-.5);
		float strip=(1.-smoothstep(.043,.16,min(track.x,track.y)))*smoothstep(.32,.44,coverage);
		float blade=smoothstep(.22,.37,abs(fract(ground.x*28.+ground.y*6.+grain.g)-.5));
		float fresh=strip*blade*close*smoothstep(.44,.67,grain.b)*(1.-smoothstep(.52,.67,coverage));
		road.c=mix(road.c,tint*.92,fresh*.87);
		// In jeder kleinen Gruppe stehen linke und rechte Sohle versetzt.
		vec2 along = normalize(seed-.5+vec2(.0001));
		p = vec2(dot(p,vec2(-along.y,along.x)),dot(p,along));
		p -= (p.y<0.?-1.:1.)*vec2(.077,.151);
		vec2 toes = (p-vec2(.0,.032))*vec2(16.5,15.);
		vec2 heel = (p+vec2(.0,.051))*vec2(23.,26.);
		float mark = min(dot(toes,toes),dot(heel,heel));
		float worn = (1.-smoothstep(.49,1.42,mark))*smoothstep(.42,.71,seed.x+grain.g*.26);
		worn *= (1.-cobble)*close*smoothstep(.22,.62,coverage);
		road.c *= 1.-worn*.32;
		road.n -= p*worn*2.15;
	}
}

// Unregelmäßige Feldsteine mit gebrochenen Kanten, im Wegbett versenkt.
// Die Wegmaske kommt aus der Welt, Ackerfurchen bleiben frei.
void paving(inout Lay road, vec2 world, float strength, vec4 grain, float dist) {
	vec3 chips = texture(omg_noise,world*.942).rgb;
	vec2 p = world*vec2(2.07,2.82)+(grain.rg-.5)*.84+(chips.rg-.5)*.204;
	// Jede Steinreihe hat eine andere Breite, die Kanten folgen dem ausgetretenen Bett.
	p.x *= .90+.13*sin(floor(p.y)*.87);
	p.x += floor(p.y)*.47 + sin(floor(p.y)*3.78)*.19;
	vec2 id = floor(p);
	vec2 local = fract(p)-.5;
	vec2 hash = scatter(id);
	vec2 side = abs(local)+hash*.045+vec2(chips.b-.5)*.062;
	float edge = max(max(side.x,side.y),dot(side,vec2(.568+hash.x*.124)));
	float stone = (1.-smoothstep(.415,.535,edge))*strength;
	float tone = (.41+.51*hash.x+.44*grain.g+.43*chips.b)*mix(.48,1.,1.-smoothstep(.32,.49,edge));
	vec3 slab = mix(vec3(.128,.109,.106),vec3(.344,.286,.232),hash.y)*tone;
	slab *= mix(vec3(.93,.975,1.18),vec3(1.2,1.024,.82),grain.r);
	slab *= .69+.43*road.ao;
	float fade = smoothstep(24.,85.,dist);
	road.c = mix(road.c*.76,slab,stone*(.75+.25*chips.g));
	road.c = mix(road.c,vec3(.215,.169,.131)*(.64+grain.b*.6),fade*strength);
	road.n += local*stone*smoothstep(.22,.44,edge)*1.8*(1.-fade);
	road.r = mix(road.r,.68,stone);
}
void fragment() {
	vec2 u = map_uv(wp.xz); float dist = length(VERTEX); float e = mix(1.5, 3.0, smoothstep(250.0, 900.0, dist)), eu = e / (omg_map.y * omg_map.z);
	float hl = textureLod(omg_height, u - vec2(eu, 0.0), 0.0).r, hr = textureLod(omg_height, u + vec2(eu, 0.0), 0.0).r, hd = textureLod(omg_height, u - vec2(0.0, eu), 0.0).r, hu = textureLod(omg_height, u + vec2(0.0, eu), 0.0).r;
	vec3 N = normalize(vec3(hl - hr, 2.0 * e, hd - hu)); vec2 sp = spread(wp.xz);
	vec4 s = texture(omg_splat, u), cv = texture(omg_cover, u); vec4 nz = texture(omg_noise, wp.xz * 0.021), nf = texture(omg_noise, wp.xz * 0.13); float slope = 1.0 - N.y;
	// Wölbung über 14 m: Mulden und Wandfüße sammeln Schutt, Erde und Moos, Kanten liegen blank
	float ru = 7.0 / (omg_map.y * omg_map.z), damp = damp_at(wp.xz); vec4 ring = vec4(textureLod(omg_height, u + vec2(ru, ru), 0.0).r, textureLod(omg_height, u + vec2(-ru, ru), 0.0).r, textureLod(omg_height, u + vec2(ru, -ru), 0.0).r, textureLod(omg_height, u - vec2(ru, ru), 0.0).r);
	float bowl = dot(ring, vec4(0.25)) - height_at(wp.xz);
	float w_rock = smoothstep(0.17, 0.27, slope + (nz.g - 0.5) * 0.14 + (nf.r - 0.5) * 0.10 - clamp(bowl, -1.5, 1.5) * 0.035);
	float w_scree = clamp(smoothstep(0.35, 1.7, bowl + (nf.g - 0.5) * 1.6) * smoothstep(0.03, 0.12, slope) + smoothstep(0.10, 0.17, slope + (nf.b - 0.5) * 0.10) * smoothstep(0.34, 0.22, slope) * smoothstep(0.42, 0.62, nz.r) * 0.9, 0.0, 1.0) * smoothstep(0.42, 0.30, slope);
	float w_grav = smoothstep(0.52, 0.80, damp + (nf.r - 0.5) * 0.55 + (nz.b - 0.5) * 0.3) * smoothstep(0.30, 0.18, slope);
	float w_snow = smoothstep(omg_map.w - 10.0, omg_map.w + 8.0, wp.y + nz.r * 18.0) * smoothstep(0.42, 0.22, slope) * (1.0 - sp.y * 0.8); w_rock = max(w_rock, smoothstep(76.0, 100.0, wp.y + nz.g * 18.0) * 0.92);
	float w_sand = max(s.b, smoothstep(0.5, -0.6, wp.y)); float w_road = s.g * smoothstep(0.2, 0.55, s.g + nf.r * 0.5 - 0.1);
	// Auch eine einzige Zelle breite Trittspuren sollen sich vom Gras abheben.
	w_road = mix(w_road,max(w_road,smoothstep(.112,.397,s.g+(nf.r-.5)*.084)),(1.-smoothstep(.0,.11,cv.b))*(1.-smoothstep(.55,.88,s.g)));
	float w_for = s.r * smoothstep(0.1, 0.6, s.r + nf.g * 0.5 - 0.2);
	float w_ash = max(s.a, sp.y * 0.55 * smoothstep(0.35, 0.7, nz.b)) * smoothstep(0.15, 0.6, s.a + nf.g * 0.4 + sp.y * 0.3); w_road = max(w_road, cv.b * 0.9);
	w_ash *= 1.-smoothstep(.06,.68,w_road);
	float w_grass = 1.0 - w_for * 0.92; w_sand *= 1.0 - w_rock; w_grass *= 1.0 - clamp(w_sand * 1.2, 0.0, 1.0); w_for *= 1.0 - w_sand; w_grass *= 1.0 - w_road; w_for *= 1.0 - w_road; w_road *= 1.0 - w_sand * 0.6;
	float soft = (1.0 - w_rock) * (1.0 - w_ash); w_grass *= soft; w_for *= soft; w_road *= soft; float ns = 1.0 - w_snow; w_grass *= ns; w_for *= ns; w_road *= ns; w_rock *= mix(1.0, 0.30, w_snow); w_ash *= (1.0 - w_rock) * ns;
	w_scree *= ns * (1.0 - w_road) * (1.0 - w_sand * 0.7); w_rock *= 1.0 - w_scree * 0.85; w_grav = max(w_grav * ns, w_sand * smoothstep(0.55, 0.72, nz.b + nf.g * 0.2) * smoothstep(3.0, 1.0, wp.y) * 0.9) * (1.0 - w_road * 0.7);
	float bare = (1.0 - w_scree * 0.92) * (1.0 - w_grav); w_grass *= bare; w_for *= bare; w_sand *= 1.0 - w_grav; w_scree *= 1.0 - w_grav;
	float w_moss = (smoothstep(0.52, 0.75, nz.b) * w_for * 0.9 + smoothstep(0.50, 0.72, nz.b * 0.6 + nf.g * 0.4 + damp * 0.25) * (w_scree * 0.40 + w_rock * 0.6 * smoothstep(0.42, 0.24, slope)) * ns * step(wp.y, 80.0) + smoothstep(0.18, 0.42, damp) * smoothstep(0.75, 0.5, damp) * smoothstep(0.42, 0.62, nz.b) * 0.8) * (1.0 - sp.y);
	vec4 c = vec4(0.0001), n = vec4(0.0001); float r = 0.0; vec3 tint = meadow(wp.xz, cv, sp); mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	if (w_grass > 0.01) { Lay a = smp(wp.xz * 0.27, 0.0); Lay b = smp(rot * wp.xz * 0.071, 0.0); a.c = mix(a.c, b.c, 0.4); a.c = tint * (dot(a.c, vec3(0.5, 1.1, 0.3)) * 3.1 + 0.12); a.n = a.n * 0.7 + b.n * 0.4; add(c, n, r, a, w_grass); }
	if (w_for > 0.01) { Lay a = smp(wp.xz * 0.23, 1.0); a.c *= mix(vec3(0.72, 0.74, 0.6), vec3(1.15, 1.0, 0.8), cv.g); a.c = mix(a.c, tint * 1.5 * (a.h + 0.4), 0.30); a.c = mix(a.c, vec3(0.13, 0.075, 0.055) * (0.5 + a.h), sp.y * 0.8); add(c, n, r, a, w_for); }
	if (w_road > 0.01) { Lay a = smp(wp.xz * 0.31, 2.0); Lay b = smp(rot * wp.xz * 0.083 + 0.37, 2.0); float lu = dot(a.c, vec3(0.3, 0.55, 0.15)); a.c = mix(a.c, a.c * 0.52, smoothstep(0.24, 0.55, lu)); a.c = mix(a.c, b.c * 0.80, 0.42) * vec3(0.80, 0.735, 0.68) * (0.72 + 0.50 * nz.r); a.c = mix(a.c, a.c * vec3(0.62, 0.56, 0.52), cv.b); float cobble = smoothstep(.56,.99,s.g + (nz.g-.5)*.91 + (nf.r-.5)*.53) * (1.-cv.b);
		if (cobble>.01) paving(a,wp.xz,cobble,nf,dist);
		if (dist<48. && s.g>.07 && cv.b<.15) roadside(a,wp.xz,s.g,cobble,tint,nf,dist);
		if (cv.b>.08 && dist<79.) {
			float ridge = sin(wp.x*13.09+nf.g+nf.b*.61);
			float furrow = cv.b*(1.-smoothstep(27.,79.,dist));
			a.c *= 1.+ridge*furrow*.23;
			a.n.x -= cos(wp.x*13.09+nf.g+nf.b*.61)*furrow*.31;
		}
		a.c*=mix(vec3(1.),vec3(1.07,1.19,1.24),sp.y*(1.-cv.b));
		add(c, n, r, a, w_road * 1.2); }
	if (w_sand > 0.01) { Lay a = smp(wp.xz * 0.21, 3.0); float wt = smoothstep(0.8, 0.1, wp.y); a.c *= mix(1.0, 0.62, wt); a.r = mix(a.r, 0.35, wt); a.c = mix(a.c, a.c * vec3(0.42, 0.34, 0.34), sp.y); add(c, n, r, a, w_sand); }
	if (w_ash > 0.01) { Lay a = smp(wp.xz * 0.19, 4.0); Lay b = smp(rot * wp.xz * 0.06, 2.0); a.c = mix(vec3(0.050, 0.044, 0.044), vec3(0.13, 0.105, 0.095), a.h * nz.r) * (0.6 + b.h); add(c, n, r, a, w_ash * 1.1); }
	if (w_moss > 0.01) { Lay a = smp(wp.xz * 0.35, 7.0); a.c = mix(a.c, tint * 1.6 * (a.h + 0.5), 0.5); add(c, n, r, a, w_moss); }
	if (w_scree > 0.01) { Lay a = smp(wp.xz * 0.17, 8.0); Lay b = smp(rot * wp.xz * 0.053 + 0.21, 8.0); float fs = smoothstep(18.0, 120.0, dist); a.c = mix(a.c, b.c, fs * 0.7); a.n = mix(a.n, b.n, fs * 0.7); a.h = mix(a.h, b.h, fs * 0.7); a.c *= mix(vec3(0.80, 0.78, 0.78), vec3(1.10, 1.03, 0.92), nz.r); a.c = mix(a.c, tint * 1.4 * (a.h + 0.4), smoothstep(0.42, 0.18, a.h) * 0.45 * (1.0 - sp.y)); a.c = mix(a.c, a.c * vec3(0.36, 0.29, 0.29), max(s.a, sp.y * 0.75)); add(c, n, r, a, w_scree * 1.1); }
	if (w_grav > 0.01) { Lay a = smp(wp.xz * 0.24, 9.0); a.c *= 0.62 + 0.30 * nz.g; a.c = mix(a.c, a.c * vec3(0.42, 0.34, 0.34), sp.y); add(c, n, r, a, w_grav * 1.2); }
	if (w_snow > 0.01) { Lay a = smp(wp.xz * 0.12, 6.0); add(c, n, r, a, w_snow * 1.4); }
	vec3 nw = vec3(0.0); float rh = 0.5, run = 0.0;
	if (w_rock > 0.01) {
		vec2 flat_uv = N.y > 0.62 + (nf.r - 0.5) * 0.2 ? wp.xz : abs(N.x) > abs(N.z) ? wp.zy : wp.xy; vec3 b = pow(abs(N) * vec3(1.0, 1.28, 1.0), vec3(7.0)); b /= b.x + b.y + b.z; float fr = 0.80 * smoothstep(70.0, 320.0, dist); Lay a = Lay(vec3(0.0), 0.0, vec2(0.0), 0.0, 0.0);
		if (b.x > 0.03) { Lay q = face(wp.zy, 5.0, fr); lay_add(a, q, b.x); nw += vec3(0.0, q.n.y, q.n.x) * b.x; }
		if (b.z > 0.03) { Lay q = face(wp.xy, 5.0, fr); lay_add(a, q, b.z); nw += vec3(q.n.x, q.n.y, 0.0) * b.z; }
		if (b.y > 0.03) { Lay q = face(wp.xz, 4.0, fr); lay_add(a, q, b.y); a.n = q.n * b.y; }
		float sum = a.r > 0.0 ? 1.0 / max((b.x > 0.03 ? b.x : 0.0) + (b.y > 0.03 ? b.y : 0.0) + (b.z > 0.03 ? b.z : 0.0), 0.01) : 1.0; a.c *= sum; a.h *= sum; a.r *= sum; a.ao *= sum; nw *= w_rock;
		// Nahkorn: kleine Risse und Körnung, damit der Fels auch aus zwei Metern hält
		float close = smoothstep(34.0, 8.0, dist); if (close > 0.0) { Lay q = smp(flat_uv * 0.47, 4.0); a.c *= mix(vec3(1.0), q.c * 2.9, close * 0.6); a.n += q.n * close * 0.5; a.ao *= mix(1.0, q.ao, close * 0.7); }
		rh = a.h; a.c = mix(vec3(0.27, 0.25, 0.225), a.c, 0.90); a.c *= mix(vec3(0.86, 0.87, 0.90), vec3(1.16, 1.04, 0.90), nz.r) * (0.88 + 0.24 * texture(omg_noise, vec2(wp.x + wp.z, wp.y * 5.0) * 0.006).g); a.c = mix(a.c, a.c * vec3(0.36, 0.29, 0.29), max(s.a, sp.y * 0.75));
		// Moos in Fugen und auf Simsen, dunkle Wasserläufer an steilen Wänden
		float grow = smoothstep(0.55, 0.74, nz.b * 0.42 + nf.b * 0.20 + N.y * 0.22 + (1.0 - a.h) * 0.30 + damp * 0.30 + clamp(bowl, 0.0, 2.0) * 0.05) * (1.0 - sp.y) * smoothstep(105.0, 70.0, wp.y);
		if (grow > 0.01) { Lay q = smp(flat_uv * 0.33, 7.0); q.c = mix(q.c, tint * 1.5 * (q.h + 0.4), 0.30) * mix(0.45, 0.88, nf.r); a.c = mix(a.c, q.c, grow * 0.92); a.r = mix(a.r, 0.96, grow); a.ao *= mix(1.0, q.ao, grow); a.n += q.n * grow * 0.4; }
		run = smoothstep(0.52, 0.74, texture(omg_noise, vec2(wp.x + wp.z * 0.9, wp.y * 0.05) * 0.035).g * 0.75 + nf.b * 0.25 + damp * 0.45) * smoothstep(0.75, 0.55, N.y) * w_rock * (1.0 - w_snow);
		add(c, n, r, a, w_rock * 1.1);
	}
	c.rgb /= c.a; n.rgb /= n.a; r /= c.a; float fade = mix(1.0, 0.45, smoothstep(40.0, 260.0, dist));
	N = normalize(N + vec3(n.x, 0.0, n.y) * 0.75 * fade + nw * 0.8 * fade); float wet = max(max(smoothstep(1.1, -0.2, wp.y) * (1.0 - w_snow), smoothstep(0.35, 0.85, damp + (nf.g - 0.5) * 0.35) * 0.9), max(run * 0.85, omg_center.w * 0.75)) * (1.0 - w_snow * 0.5);
	if(omg_year.y>.001 && w_for>.016){
		vec2 patch=wp.xz*4.9+nf.rg*.3;
		vec2 tile=floor(patch);
		float leaf=fract(dot(tile,vec2(.76231,.43719)));
		vec2 d=fract(patch)-.5;
		d.x+=d.y*(leaf-.5)*1.6;
		float speck=(1.-smoothstep(.15,.23,abs(d.x)+abs(d.y)*.43))*smoothstep(.32,.43,leaf);
		float litter=omg_year.y*w_for*(1.-w_road)*smoothstep(.4,.72,nf.g);
		c.rgb=mix(c.rgb,mix(vec3(.21,.045,.009),vec3(.67,.295,.03),leaf),litter*(.21+.72*speck*(1.-smoothstep(25.,57.,dist))));
	}
	// Dieselben Farbinseln unter den Halmen und im Fernbild. Der Wind ist
	// breit genug, um auch vom Inselblick aus abzulesen, wohin er zieht.
	if(distant_grass && w_grass>.061 && dist>27. && omg_year.z<.82) {
		float blade=smoothstep(27.,73.,dist)*w_grass*(1.-smoothstep(.26,.64,w_road));
		vec3 tuft=texture(omg_noise,wp.xz*vec2(.079,.116)+nf.rg*.057).rgb;
		float crest=smoothstep(.407,.752,.39*nz.g+.33*cv.g+.35*nf.b-.41*damp-.27*bowl);
		float clover=smoothstep(.424,.734,.41*nz.b+.37*nf.r+.36*damp);
		vec3 meadow_c=mix(c.rgb,c.rgb*vec3(.64,.83,1.14),clover);
		meadow_c=mix(meadow_c,vec3(.47,.329,.096)*(.76+tuft.b*.43),crest*.58);
		float breeze=texture(omg_noise,wp.xz*vec2(.0028,.0068)-TIME*vec2(.006,.003)*omg_wind).r;
		meadow_c*=.61+.62*tuft.g+.19*nf.b+.26*(breeze-.5)*omg_wind;
		vec2 bed = wp.xz*.78+nf.rg*.91;
		vec2 seed = scatter(floor(bed));
		float speck = 1.-smoothstep(.021,.148,length(fract(bed)-.24-.51*seed));
		speck *= smoothstep(.485,.645,nf.b+.16*nz.g)*step(.39,seed.x);
		vec3 flowers=mix(vec3(.922,.679,.23),vec3(.97,.886,.812),step(.51,nz.r));
		c.rgb=mix(c.rgb,mix(meadow_c,flowers,speck*(.29+.48*omg_year.x)),blade);
	}
	if(omg_year.z+omg_year.w>.001){
		float settle=smoothstep(.48,.94,N.y+nf.b*.131)*smoothstep(.0,1.13,wp.y);
		float cover=settle*smoothstep(.29,.92,omg_year.z+.22*(nz.g-.5)+.22*(nf.g-.5));
		float powder=cover*(1.-.961*smoothstep(.03,.94,s.g))*(1.-w_ash*.68);
		powder=max(powder,omg_year.w*settle*(.31+.46*nf.g)*(1.-w_road));
		c.rgb=mix(c.rgb,vec3(.47,.586,.696)*(.64+.33*nz.r+.23*nf.b),powder*.936);
		wet*=1.-powder;
		r=mix(r,.82,powder);
	}
	ALBEDO = c.rgb * mix(0.80, 1.12, nz.g) * mix(1.0, 0.66, wet) * cloud_shade(wp.xz); ROUGHNESS = clamp(mix(r, 0.26, wet * 0.7), 0.2, 1.0); AO = n.z * (1.0 - 0.30 * smoothstep(0.3, 2.5, bowl)); AO_LIGHT_AFFECT = 0.35; SPECULAR = 0.35;
	if(renew.z>.01){
		float d=distance(wp.xz,renew.xy)/renew.z;
		float bloom=(1.-smoothstep(.73,1.,d))*smoothstep(.0,.11,renew.w-.107*d)*(1.-smoothstep(.61,1.,renew.w));
		ALBEDO=mix(ALBEDO,vec3(.088,.34,.047)*(.61+nf.g),w_grass*bloom*.86);
	}
	// Spiegelnde Mulden auf Felssimsen, trocken bleiben die erhabenen Adern.
	if(w_rock>.19 && slope<.24 && omg_year.z<.4){
		float water=smoothstep(.43,.58,.47*nf.r+.33*damp+.22*omg_center.w+.24*(1.-rh)+.42*bowl);
		water*=w_rock*(1.-smoothstep(.028,.163,slope));
		ALBEDO=mix(ALBEDO,ALBEDO*vec3(.39,.53,.64),water);
		ROUGHNESS=mix(ROUGHNESS,.072,water);
		N=normalize(mix(N,vec3(0.,1.,0.),water));
		SPECULAR+=.44*water;
	}
	// Flache Pfützen in den Fugen. Die Pflasterkronen bleiben rau.
	float water_left = max(omg_center.w,after_rain);
	if(water_left>.01 && w_road>.02){
		float basin = .31*nz.b+.69*nf.r+min(.13,bowl*.54);
		float puddle = smoothstep(.75-.134*water_left,.84-.134*water_left,basin)
				*smoothstep(.176,.478,s.g)*(1.-smoothstep(.02,.12,cv.b))*(1.-omg_year.z)*(1.-smoothstep(.086,.29,slope))*smoothstep(.0,.56,water_left);
		ALBEDO=mix(ALBEDO,vec3(.118,.181,.235)*(.66+.39*nz.r),puddle*.72);
		ALBEDO *= 1.-.47*puddle;
		ROUGHNESS = mix(ROUGHNESS,.086,puddle);
		SPECULAR += .41*puddle;
		N = normalize(mix(N,vec3(0.,1.,0.),puddle*.72));
	}
	// Glutrisse in Asche und Fels, sobald das Höllische überwiegt
	float cr = abs(texture(omg_noise, wp.xz * 0.034 + nf.rg * 0.03).r - 0.5) + abs(texture(omg_noise, wp.xz * 0.011).b - 0.5) * 0.35; float hot = (w_ash + w_rock * 0.35) * max(sp.y, s.a * 0.18); EMISSION = vec3(1.0, 0.20, 0.03) * smoothstep(0.050, 0.0, cr) * hot * (1.6 + sin(TIME * 0.8 + nz.r * 20.0)) * 1.3;
	if (wp.y < 0.0) { float q = pow(1.0 - abs(texture(waves, wp.xz * 0.11 + TIME * 0.03).b - texture(waves, wp.zx * 0.13 - TIME * 0.035).b), 12.0); ALBEDO *= 1.0 + q * 1.2 * smoothstep(-9.0, -0.4, wp.y) * (1.0 - omg_night); }
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
}
