shader_type spatial;
// Wolken über unbekanntem Land. Ein Bild vor der Kamera, das den Sehstrahl durch eine
// Wolkenschicht verfolgt; was unter ihr liegt, bleibt verborgen, Gipfel ragen heraus.
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
global uniform sampler2D omg_seen : filter_linear, repeat_disable;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform vec4 omg_map;
global uniform float omg_night;
global uniform float omg_infernal;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_dir = vec3(0.6, 0.6, 0.5); uniform vec3 sun_tint : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 haze : source_color = vec3(0.43, 0.67, 0.93);
const float TOP = 39.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float hidden(vec2 p) {
	vec2 u = p / (omg_map.x * 2.0) + 0.5;
	vec2 far = max(abs(u - 0.5) - 0.5, 0.0);
	return far.x + far.y > 0.0 ? 0.0 : 1.0 - textureLod(omg_seen, u, 0.0).r;
}
// Drei gegeneinander versetzte Schnitte. Mit der Höhe wechseln sowohl Achse
// als auch Frequenz. Die Partien am Horizont bleiben frei von Bildrauschen.
float puff(vec3 p) {
	vec2 wind=vec2(.38,.21)*TIME;
	vec2 w = (p.xz+wind)*.00158;
	vec4 band = textureLod(omg_noise,w + p.y*vec2(.00133,-.00117),1.);
	vec2 fine = (w+band.rg*.017)*2.71 + p.y*vec2(-.00161,.00137);
	vec4 loft = textureLod(omg_noise,fine,1.);
	float curl=1.-abs(loft.g*2.-1.);
	return clamp(.52*band.b+.27*loft.r+.21*curl,.0,1.);
}
void fragment() {
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(d, 1e-7), 1.0); v.xyz /= v.w;
	vec3 end = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz, eye = CAMERA_POSITION_WORLD, ray = end - eye; float len = length(ray); vec3 dir = ray / len;
	// Abschnitt des Strahls in der Schicht zwischen Boden und Wolkendecke
	float a = 0.0, b = min(len, 2600.0);
	if (abs(dir.y) > 1e-4) { float t0 = (TOP - eye.y) / dir.y, t1 = (-2.0 - eye.y) / dir.y; a = max(a, min(t0, t1)); b = min(b, max(t0, t1)); }
	else if (eye.y > TOP) b = 0.0;
	if (b <= a) discard;
	float jitter = .47;
	// Erst grob suchen, wo die Wolken beginnen, dann dort in kurzen Schritten hinein. So entstehen am Horizont keine Streifen.
	float near = a, wide = 0.0, was = a; bool found = false;
	// Kurze Sichtstrahlen über dem Dorf durchqueren oft nur eine Zelle.
	// Am Horizont bleiben alle 18 versetzten Proben erhalten.
	float scans=clamp(ceil((b-a)*.084),3.,18.);
	for (int i = 0; i < int(scans); i++) {
		float q = (float(i) + .93) / scans, t = a + (b - a) * mix(q, q * q, 0.8);
		if (hidden(eye.xz + dir.xz * t) > 0.05) { near = was; wide = t - was; found = true; break; }
		was = t;
	}
	if(found){
		float hi=near+wide;
		for(int j=0;j<3;j++){
			float mid=(near+hi)*.5;
			if(hidden(eye.xz+dir.xz*mid)>.05) hi=mid; else near=mid;
		}
	}
	float cone=1.-smoothstep(.056,.41,abs(dir.y));
	float opening=.0,glow=.0;
	float span=min(mix(5.3,14.,cone),(b-near)*.16+1.);
	float trans=1.;
	for(int i=0;i<11 && found;i++){
		float t=near+(float(i)+jitter)*span;
		if(t>b) break;
		vec3 p=eye+dir*t;
		float h=hidden(p.xz);
		if(h<.018) continue;
		float n=puff(p);
		float cap=smoothstep(.294,.746,n);
		float roof=7.+cap*29.;
		float tuft=1.-smoothstep(roof-14.,roof+1.,p.y);
		float upper=smoothstep(3.,21.,p.y);
		float m=smoothstep(.09,.74,h+.51*(n-.52))*tuft*min(span,12.)*mix(.148,.053,upper);
		if(m<.002) continue;
		float self_shadow=puff(p+sun_dir*11.);
		float top=smoothstep(.27,1.,p.y/roof);
		float lit=clamp(.16+.51*top+(n-self_shadow)*1.93+.49*(n-.47),.0,1.);
		float alpha=1.-exp(-m);
		float weight=trans*alpha;
		glow+=weight*lit;
		opening+=weight*(.4+top)*smoothstep(.43,.93,lit)*(1.-smoothstep(.21,.72,h-.25));
		trans*=1.-alpha;
		if(trans<.011) break;
	}
	// Der getroffene Boden selbst bleibt immer bedeckt
	float g = d > 0.0 ? smoothstep(0.35, 0.8, hidden(end.xz)) * (1.-smoothstep(TOP-6.,TOP+26.,end.y)) : 0.0;
	float cover=1.-trans;
	float lit=(glow+.032)/(cover+.064);
	// Hoch gelegene Bergkämme schimmern durch, der unbekannte Boden bleibt verdeckt.
	float ridge=smoothstep(29.,67.,end.y)*cone;
	if(cover>.04 && found){
		vec3 front = eye + dir*(near+span*2.);
		float pearl=puff(front);
		lit+=.269*(pearl-.5)+.195*(pearl-puff(front+sun_dir*17.));
	}
	cover=max(g,cover*(1.-.49*ridge)*(1.-smoothstep(.084,.32,dir.y)));
	float dusk=1.-smoothstep(.02,.53,abs(sun_dir.y));
	vec3 shade=mix(vec3(.178,.255,.445),haze,.37);
	vec3 bright=mix(vec3(.96,.969,1.),sun_tint,.36);
	bright=mix(bright,vec3(1.,.621,.393),dusk*.59);
	shade=mix(shade,vec3(.042,.063,.151),omg_night);
	bright=mix(bright,vec3(.215,.328,.553),omg_night);
	vec3 silver=mix(vec3(.93,.88,.79),vec3(1.,.43,.15),dusk);
	shade=mix(shade,vec3(.082,.043,.115),omg_infernal*.82);
	bright=mix(bright,vec3(.65,.244,.154),omg_infernal*.84);
	ALBEDO=mix(shade,bright,smoothstep(.11,.87,lit))+silver*opening*(.33-.27*omg_night);
	ALPHA = cover;
}
