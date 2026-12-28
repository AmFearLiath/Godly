shader_type spatial;
// Pergament des großen Buchs. Unbeleuchtet, damit die Schrift bei jeder Gesinnung gleich gut lesbar bleibt;
// Falz, Ränder und Fasern sind gemalt. Schrecklich: angesengte Ränder, die noch glimmen.
render_mode unshaded, cull_disabled;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform float omg_divine;
global uniform float omg_infernal;
uniform float clock;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	// Seitenmaß wie in art/saal.py: x aus der Mitte, v entlang der geneigten Seite.
	float x = abs(at.x), v = (at.y - 2.35) * .788 - at.z * .616;
	vec4 big = texture(omg_noise, vec2(at.x * .16 + 3., v * .16)), fine = texture(omg_noise, vec2(at.x, v * 1.3) * 1.7);
	vec3 c = mix(vec3(.90, .79, .585), vec3(.93, .855, .70), omg_divine);
	c = mix(c, vec3(.80, .655, .475), omg_infernal);
	c *= .94 + .09 * big.r + .06 * (fine.g - .5);
	c = mix(c, c * vec3(.80, .66, .46), smoothstep(.60, .78, big.b) * .35);
	float fold = smoothstep(.0, .62, x), edge = min(2.62 - x, 1.72 - abs(v)) + (big.g - .5) * .30;
	c *= mix(.46, 1., pow(fold, .6)) * (1. + .05 * smoothstep(.5, 1.1, x) * smoothstep(2.2, 1.3, x));
	c = mix(c * mix(vec3(.72, .56, .38), vec3(.20, .12, .09), omg_infernal), c, smoothstep(.0, mix(.30, .24, omg_infernal), edge));
	float glow = smoothstep(.05, .0, abs(edge - .03)) * omg_infernal * (.6 + .4 * sin(clock * 1.7 + at.x * 5. + v * 7.));
	// Goldene Randleisten wie in alten Handschriften.
	float frame = min(min(abs(x - .20), abs(x - 2.50)), abs(abs(v) - 1.60));
	float inside = step(.19, x) * step(x, 2.51) * step(abs(v), 1.61);
	c = mix(c, vec3(.72, .49, .15), smoothstep(.011, .004, frame) * inside * .75);
	ALBEDO = c * mix(vec3(1.), COLOR.rgb, .55) * step(-9., x) + vec3(1.5, .32, .05) * glow;
}
