shader_type spatial;
// Eine schwebende Insel: oben das Relief der echten Kapitelwelt, unten herausgerissener Fels.
// `state`: 0 verschlossen, 1 offen. `mood`: -1 schrecklich vollendet, 1 gütig vollendet.
render_mode cull_disabled, diffuse_burley;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D form : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform float span = 4.2;
uniform float under = 0.;
uniform float state = 1.;
uniform float mood = 0.;
uniform float done = 0.;
uniform float clock;
varying vec3 spot;
float top(vec2 u) { return max(texture(form, u).r, 0.) * 1.75; }
float deep(vec2 u) { return texture(form, u).g; }
void vertex() {
	float e = 1. / 176.; vec2 u = UV;
	if (under < .5) {
		VERTEX.y = top(u) * span;
		NORMAL = normalize(vec3(top(u - vec2(e, 0.)) - top(u + vec2(e, 0.)), 2. * e, top(u - vec2(0., e)) - top(u + vec2(0., e))));
	} else {
		VERTEX.y = -deep(u) * span;
		NORMAL = normalize(vec3(deep(u - vec2(e, 0.)) - deep(u + vec2(e, 0.)), -2. * e, deep(u - vec2(0., e)) - deep(u + vec2(0., e))));
	}
	spot = VERTEX;
}
void fragment() {
	vec2 u = UV; float land = texture(form, u).g;
	if (land < .006) discard;
	float n = texture(omg_noise, spot.xz * .55 + spot.y * .21).r; vec3 c;
	if (under < .5) {
		c = texture(picture, u).rgb; c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, 1.25) * 1.18;
		c = mix(c, c * vec3(1.14, 1.10, .80) + vec3(.03, .02, 0.), done * max(mood, 0.));
		c = mix(c, vec3(dot(c, vec3(.4))) * vec3(.62, .40, .38), done * max(-mood, 0.) * .85);
		ROUGHNESS = .88;
	} else {
		float band = texture(omg_noise, vec2(spot.y * 1.7, spot.x * .12 + spot.z * .1)).r;
		c = mix(vec3(.21, .15, .16), vec3(.50, .38, .33), smoothstep(.25, .75, band * .7 + n * .3));
		c = mix(vec3(.24, .30, .13), c, smoothstep(.0, .16, -spot.y / span * 2.2 + n * .06));
		ROUGHNESS = .95;
	}
	float vein = smoothstep(.022, .0, abs(texture(omg_noise, spot.xz * .33 + spot.yx * .17).g - .5));
	vec3 glow = vec3(1., .24, .05) * vein * done * max(-mood, 0.) * (under > .5 ? 3.2 : 1.6) * (.75 + .25 * sin(clock * 1.7 + spot.x * 3.));
	glow += vec3(1., .82, .42) * smoothstep(.72, .95, texture(omg_noise, u * 9. + clock * .004).r) * done * max(mood, 0.) * (1. - under) * .7;
	// Verschlossen: ein dunkler Umriss, über den Nebel zieht.
	float fog = smoothstep(.35, .75, texture(omg_noise, spot.xz * .21 + vec2(clock * .012, spot.y * .3)).r);
	c = mix(mix(vec3(.03, .035, .10), vec3(.15, .16, .32), fog * .6), c, state);
	if (under > .5) c *= .62;
	ALBEDO = c; SPECULAR = .15; EMISSION = glow * state + vec3(.05, .07, .19) * (1. - state) * fog;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
