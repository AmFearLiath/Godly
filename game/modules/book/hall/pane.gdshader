shader_type spatial;
// Das Schicksalsfenster: in der Mitte der Blick auf den Ort der Aufgabe, rundum buntes Bleiglas.
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform float live = 0.;
uniform float clock;
uniform vec2 extent = vec2(3.3, 4.36);
varying vec2 at;
vec3 mood(vec3 good, vec3 mid, vec3 bad) { return mix(mix(mid, good, omg_divine), bad, omg_infernal); }
vec3 glass(float n) {
	vec3 a = mood(vec3(.10, .45, .95), vec3(.08, .30, .70), vec3(.55, .03, .03)), b = mood(vec3(1., .74, .25), vec3(1., .55, .14), vec3(1., .30, .02));
	vec3 c = mood(vec3(.95, .42, .55), vec3(.45, .16, .55), vec3(.24, .02, .30)), d = mood(vec3(.20, .78, .62), vec3(.10, .52, .46), vec3(.75, .10, .02));
	float k = fract(sin(n * 91.7) * 4375.5) * 4.; return k < 1. ? a : k < 2. ? b : k < 3. ? c : d;
}
void vertex() { at = VERTEX.xy; }
void fragment() {
	float r = extent.x * .5, spring = extent.y - r; vec2 c = vec2(at.x, at.y - spring);
	// Abstand zum Rand der Bogenform und Lauf entlang des Rands
	float in_ = at.y > spring ? r - length(c) : min(r - abs(at.x), at.y);
	float run = at.y > spring ? spring + (at.x < 0. ? atan(-c.y, -c.x) * -1. : 3.14159 - atan(c.y, c.x)) * r : (r - abs(at.x) < at.y ? (at.x < 0. ? at.y : spring * 2. + r * 3.14159 - at.y) : 20. + at.x);
	float grain = texture(omg_noise, at * .8).r;
	vec2 cell = vec2(floor(run / .43), step(.15, in_)); float lead = min(abs(fract(run / .43 + .5) - .5) * .43, min(abs(in_ - .15), abs(in_ - .33)));
	vec3 ring = glass(cell.x + cell.y * 17.) * (.55 + .75 * grain) * (1.05 + .12 * sin(clock * .7 + cell.x));
	// Ohne Ort: ein Stern aus Glas, dessen Strahlen langsam atmen
	vec2 m = at - vec2(0., extent.y * .5); float ang = atan(m.y, m.x) / 6.28318 * 16., dist = length(m);
	float ray = floor(ang + .5), beam = abs(fract(ang + .5) - .5) * dist * .39; float hoop = floor(dist / .55);
	vec3 star = glass(ray * 3. + hoop * 7.) * (.42 + .5 * grain + .45 * exp(-dist * .9)); float seam = min(beam, abs(fract(dist / .55 + .5) - .5) * .55);
	star *= mix(.03, 1., smoothstep(.012, .030, seam));
	vec2 u = vec2(at.x / extent.x + .5, 1. - at.y / extent.y);
	vec3 sight = texture(view, u + (grain - .5) * .0016).rgb; sight *= 1.04 + .10 * smoothstep(.9, .2, abs(at.x + at.y * .35 - 1.2));
	vec3 mid = mix(star, sight, live) ;
	vec3 col = in_ > .33 ? mid * (1. - .35 * smoothstep(.62, .33, in_)) : ring * mix(.03, 1., smoothstep(.012, .034, lead));
	ALBEDO = col;
}
