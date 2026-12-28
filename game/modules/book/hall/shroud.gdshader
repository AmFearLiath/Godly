shader_type spatial;
// Wolken über allem, was noch niemand gesehen hat. Schalen übereinander ergeben echte Tiefe; UV2.x ist die Schale.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
global uniform sampler2D omg_seen : filter_linear, repeat_disable;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform float omg_divine;
global uniform float omg_infernal;
uniform float span = 5.;
uniform float radius = 2.52;
uniform float clock;
varying vec2 local;
varying float level;
vec3 mood(vec3 good, vec3 mid, vec3 bad) { return pow(mix(mix(mid, good, omg_divine), bad, omg_infernal), vec3(2.2)); }
float thick(vec2 p) {
	vec2 q = p * .30; float t = clock * .0022;
	float a = texture(omg_noise, q * .7 + t).r, b = texture(omg_noise, q * 2.1 - t * 1.4).g, c = texture(omg_noise, q * 5.6 + t * 2.).b;
	// Unscharf und verzupft abtasten, sonst zeigen sich die Felder der Entdeckungskarte als Treppen
	vec2 u = p / span + .5 + (vec2(b, c) - .5) * .030; float w = .012;
	float seen = (texture(omg_seen, u).r * 2. + texture(omg_seen, u + vec2(w, 0.)).r + texture(omg_seen, u - vec2(w, 0.)).r + texture(omg_seen, u + vec2(0., w)).r + texture(omg_seen, u - vec2(0., w)).r) / 6.;
	float puffy = clamp(.10 + 1.15 * smoothstep(.22, .78, a) * .55 + .27 * smoothstep(.25, .75, b) + .08 * c, 0., 1.);
	return smoothstep(.15, .85, 1. - seen + (b - .5) * .3) * puffy * (1.-smoothstep(radius - .12,radius,length(p)));
}
void vertex() { local = VERTEX.xz; level = UV2.x; }
void fragment() {
	float d = thick(local); float there = smoothstep(level * .92, level * .92 + .16, d);
	// Steigung zur Sonne aus dem Pixelquad, ohne acht weitere Texturzugriffe.
	vec2 slope = vec2(dFdx(d),dFdy(d))/max(fwidth(local),vec2(.0001));
	float sun = clamp(.5 + .13 * dot(slope,vec2(1.,.7)),0.,1.);
	if (there < .01) discard;
	vec3 deep = mood(vec3(.60, .70, .93), vec3(.55, .54, .80), vec3(.26, .11, .24)), puff = mood(vec3(1., .985, .96), vec3(1., .93, .86), vec3(.80, .36, .30));
	ALBEDO = mix(deep, puff, clamp(level * .55 + sun * .80 - .18, 0., 1.)) + vec3(.9, .16, .02) * omg_infernal * (1. - level) * (1.-smoothstep(.2,.6,d)) * .6;
	ALPHA = there * mix(.98, .72, level);
}
