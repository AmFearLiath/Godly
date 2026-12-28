shader_type canvas_item;
// Abendschatten hinter der Schrift. Kein Kasten: er kommt vom Rand und verliert sich.
uniform vec4 sides = vec4(0.);     // links, rechts, oben, unten: Tiefe als Anteil des Bildes
uniform vec3 night : source_color = vec3(.030, .028, .095);
uniform float veil = 0.;           // Wolkenweiß beim Auf- und Zugehen
uniform float solid = .42;         // so weit bleibt der Schatten an den Seiten voll
uniform float clock;
uniform float round_ = 0.;         // 1: weiche Ecken und ausfransender Rand, für den Blick in den Himmel
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 u = UV; float d = 0.; vec4 s = max(sides, vec4(.0001));
	float stair = step(.38, sides.x) * (1.-step(.01,sides.y)) * step(.30, sides.w);
	d = max(d, (1. - smoothstep(solid, 1., u.x / s.x)) * step(.001, sides.x) * (1.-stair*smoothstep(.26,.55,u.y)));
	d = max(d, (1. - smoothstep(solid, 1., (1. - u.x) / s.y)) * step(.001, sides.y));
	d = max(d, (1. - smoothstep(.0, 1., u.y / s.z)) * step(.001, sides.z));
	d = max(d, (1. - smoothstep(.0, 1., (1. - u.y) / s.w)) * step(.001, sides.w));
	if (round_ > .001) {
		vec4 k = vec4(1. - smoothstep(.0, 1., u.x / s.x), 0., 1. - smoothstep(.0, 1., u.y / s.z), 1. - smoothstep(.0, 1., (1. - u.y) / s.w));
		float wisp = (texture(noise, u * vec2(.7, .4) + clock * .006).r - .5) * .5;
		float soft = 1. - (1. - k.x) * (1. - k.z * .8) * (1. - k.w);
		d = mix(d, clamp(soft * .82 + wisp * soft * (1. - soft) * 2., 0., 1.), round_);
	}
	float n = texture(noise, u * vec2(1.1, .62) + clock * .01).r * .6 + texture(noise, u * vec2(2.7, 1.5) - clock * .02).g * .4;
	float fog = smoothstep(1. - veil * 1.6, 1.35 - veil * 1.6, n + abs(u.y - .5) * .25);
	COLOR = mix(vec4(night, smoothstep(.0,.68,d) * .88), vec4(mix(vec3(.80, .86, 1.), vec3(1.), n), 1.), clamp(fog, 0., 1.));
}
