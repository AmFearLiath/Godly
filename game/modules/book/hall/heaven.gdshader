shader_type spatial;
// Der Himmel um den Göttersaal: Sonnenaufgang, Haufenwolken in vier Tiefen, darunter das Wolkenmeer.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform float omg_divine;
global uniform float omg_infernal;
uniform float clock;
uniform vec2 island;
uniform vec3 sun = vec3(-.40, .235, -.88);
varying vec3 dir;
void vertex() { dir = VERTEX; }
vec3 mood(vec3 good, vec3 mid, vec3 bad) { return pow(mix(mix(mid, good, omg_divine), bad, omg_infernal), vec3(2.2)); }
float arc(float x) { float f = 2. * fract(x) - 1.; return sqrt(max(0., 1. - f * f)); }
// Kugelige Ballen: heller Rücken zur Sonne, dunkle Fugen
vec2 puffs(vec2 p) {
	vec2 g = floor(p), f = p - g; float best = 9., lit = 0., all = .0001;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = vec2(float(x), float(y)); vec2 h = fract(sin(vec2(dot(g + c, vec2(127.1, 311.7)), dot(g + c, vec2(269.5, 183.3)))) * 43758.5453);
		vec2 r = c + .15 + .7 * h - f; float d = dot(r, r), w = exp(-d * 9.);
		best = min(best, d); lit += w * dot(-r, normalize(vec2(-.55, .83))); all += w;
	}
	return vec2(sqrt(best), lit / all);
}
void fragment() {
	vec3 d = normalize(dir); vec3 s = normalize(sun);
	vec3 zen = mood(vec3(.05, .26, .74), vec3(.07, .11, .36), vec3(.055, .010, .11));
	vec3 rim = mood(vec3(1., .80, .56), vec3(1., .58, .36), vec3(.80, .20, .12));
	vec3 puff = mood(vec3(1., .92, .84), vec3(1., .76, .62), vec3(.74, .27, .24));
	vec3 deep = mood(vec3(.36, .54, .90), vec3(.24, .27, .56), vec3(.10, .035, .15));
	vec3 fire = mood(vec3(1., .86, .55), vec3(1., .74, .42), vec3(1., .42, .12));
	float a = atan(d.x, -d.z), y = d.y, toward = max(dot(d, s), 0.);
	vec3 c = mix(rim, zen, pow(clamp(y * 2.3 + .02, 0., 1.), .50));
	// Sterne; mit wachsender Güte überstrahlt sie der Morgen
	vec2 sp = vec2(a * 34., y * 42.); vec2 cell = floor(sp); vec2 rnd = fract(sin(vec2(dot(cell, vec2(12.7, 311.7)), dot(cell, vec2(269.5, 83.3)))) * 4358.5);
	float dot_ = smoothstep(.10, .0, length(sp - cell - .2 - .6 * rnd)) * step(.72, rnd.x);
	c += vec3(.95, .95, 1.) * dot_ * smoothstep(.10, .34, y) * (.55 + .45 * sin(clock * (1. + 2. * rnd.y) + rnd.x * 60.)) * (1.2 - .75 * omg_divine);
	c += fire * (pow(toward, 6.) * .28 + pow(toward, 60.) * .55 + smoothstep(.9988, .9993, toward) * 2.2);
	vec2 q = d.xz / (max(y, 0.) + .22);
	float veil = texture(omg_noise, q * vec2(.045, .16) + clock * .0004).r * .6 + texture(omg_noise, q * vec2(.13, .41) - clock * .0006).g * .4;
	c = mix(c, puff, smoothstep(.52, .86, veil) * .30 * smoothstep(.05, .4, y));
	for (int k = 0; k < 4; k++) {
		float n = float(k); float drift = clock * (.0004 + .0005 * n); float w = a * (1.9 - .28 * n) + n * 3.7 + drift;
		vec4 big = texture(omg_noise, vec2(w * .11, .13 + n * .21));
		float h = .050 - .055 * n + (big.r - .45) * (.34 - .05 * n);
		h += (.060 * arc(w * 1.3 + big.g * 2.) + .030 * arc(w * 3.1 + big.b * 3.) + .013 * arc(w * 7.7 + big.g * 5.)) * (1. - .1 * n);
		float in_ = smoothstep(h + .0035, h - .0035, y);
		if (in_ > 0.) {
			float below = clamp((h - y) / (.17 + .04 * n), 0., 1.);
			vec2 p1 = puffs(vec2(w * 3.4, y * 4.6 + n)), p2 = puffs(vec2(w * 8.3 + 4., y * 10.5 + n * 2.));
			float lit = clamp(.74 - below * .72 + p1.y * .46 * (1. - below * .5) + p2.y * .24 - smoothstep(.45, .95, p1.x) * .20, 0., 1.);
			vec3 cloud = mix(deep, puff, lit) + fire * smoothstep(.035, 0., h - y) * (.10 + .75 * pow(toward, 5.));
			cloud = mix(cloud, rim * .92 + fire * .10, (1. - n / 4.) * mix(.40, .20, max(omg_divine, omg_infernal)));
			c = mix(c, cloud, in_);
		}
	}
	// Wolkenmeer unter der Terrasse
	if (y < .02) {
		vec2 p = d.xz / max(-y + .02, .03) * 2.1 + vec2(clock * .006, 0.);
		float n1 = texture(omg_noise, p * .05).r; vec2 p1 = puffs(p * .9 + n1 * 2.), p2 = puffs(p * 2.3 + n1 * 3.);
		float lit = clamp(.42 + (n1 - .5) * .9 + p1.y * .55 + p2.y * .22 - smoothstep(.4, .95, p1.x) * .28, 0., 1.);
		vec3 sea = mix(deep, puff, lit); float far = smoothstep(-.42, -.02, y);
		float crack = omg_infernal * smoothstep(.62, .95, p1.x) * (1. - far); sea += vec3(1.4, .22, .02) * crack;
		sea = mix(sea, mix(rim, puff, .35), far * .8);
		c = mix(c, sea, smoothstep(.02, -.05, y));
	}
	vec3 dusk=mix(c,vec3(.09,.12,.32)+.33*c,.30);
	c=mix(dusk,c,max(omg_divine,omg_infernal));
	c=mix(c,c*vec3(.24,.35,.64),.7*island.x);
	ALBEDO=mix(c,vec3(.09,.12,.18)+vec3(dot(c,vec3(.13,.21,.08))),.53*island.y);
}
