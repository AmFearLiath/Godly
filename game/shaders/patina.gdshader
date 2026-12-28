shader_type canvas_item;
// Oberfläche der Bänder: Nachtnebel in der Tiefe, ein wanderndes Glimmen auf den goldenen Fäden, Antwort auf Taten.
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
uniform sampler2D mineral : repeat_enable, filter_linear_mipmap;
uniform vec2 extent = vec2(300., 100.);
uniform float deed = 0.;
uniform bool calm;
varying vec2 tile;
void vertex() { tile = VERTEX; }
void fragment() {
	float t = calm ? 0. : TIME;
	float d = min(tile.y, extent.y - tile.y);
	float thread = step(d, 1.6);
	vec3 mist = texture(mineral, tile * .0021 + t * .0016).rgb;
	vec3 fine = texture(mineral, tile * .0063 - t * .0011).rgb;
	vec3 aura = mix(mix(vec3(.30, .42, .95), vec3(.45, .70, 1.), omg_divine), vec3(1., .22, .05), omg_infernal);
	vec3 c = COLOR.rgb + aura * (smoothstep(.45, .85, mist.r * .65 + fine.g * .35) * .085 + .035 * exp(-d * .07)) * (1. - thread);
	float run = pow(max(0., cos(tile.x * .0065 - t * .45 + step(extent.y * .5, tile.y) * 2.4)), 60.);
	c += thread * run * vec3(1., .92, .7) * .8;
	c += abs(deed) * exp(-d * .12) * mix(vec3(1., .86, .5), vec3(1., .28, .06), step(deed, -.01)) * .55;
	COLOR.rgb = c;
}
