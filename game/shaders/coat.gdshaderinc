// Gemeinsame Grundlage von Unterwolle (fur) und langen Strähnen (strand): Farbe, Nässe, Schmutz und Leuchtzeichnung aus der Ruhelage.
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform float omg_night;
global uniform vec4 omg_glow : source_color;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D mark_tex : filter_linear_mipmap, repeat_disable;                                    // art/zeichen.py: links Flanke, rechts Stirn
instance uniform vec4 coat : source_color, instance_index(0) = vec4(0.27, 0.225, 0.19, 1.0);        // Grundfarbe
instance uniform vec4 belly : source_color, instance_index(1) = vec4(0.72, 0.68, 0.61, 1.0);        // Bauch und Gesicht
instance uniform vec4 stripe : source_color, instance_index(2) = vec4(0.075, 0.058, 0.052, 1.0);    // Rückenstreif und Mähne
instance uniform vec4 gene : instance_index(3) = vec4(1.0, 1.0, 0.5, 0.0);                           // Felllänge, Dichte, Musterung, Glanz
instance uniform vec4 state : instance_index(4) = vec4(0.0, 0.0, 0.0, 0.0);                          // Leuchten, Nässe, Schmutz, Frieren
// z: Farbkanäle des Netzes (Verdeckung, Bauchton, Muster, Zeichenfläche), n: weiches Rauschen
vec3 coat_color(vec4 z, vec4 n) {
	float k = z.b * mix(0.35, 1.25, gene.z) * smoothstep(0.15, 0.75, n.r + z.b * 0.45);
	vec3 c = mix(coat.rgb, belly.rgb, clamp(z.g * 1.15 - 0.08 + (n.b - 0.5) * 0.22, 0.0, 1.0));
	return mix(c, stripe.rgb, clamp(k, 0.0, 1.0) * (1.0 - z.g * 0.6));
}
// Witterung und Gesinnung; tip: 0 Wurzel, 1 Spitze
vec3 coat_state(vec3 c, float tip, float y, vec4 n) {
	c = mix(c, c * 0.45, state.y); c = mix(c, vec3(0.15, 0.105, 0.065) * (0.6 + tip), state.z * smoothstep(0.35, 0.7, n.r + 0.5 - y * 0.35));
	c = mix(c, c * vec3(1.10, 1.07, 0.98) + 0.012, omg_divine); return mix(c, c * vec3(0.74, 0.55, 0.53), omg_infernal * 0.75);
}
// Leuchtzeichnung: x Kern, y Hof
vec2 coat_mark(vec3 p, float area) {
	if (area < 0.01) return vec2(0.0);
	vec2 u = p.y > 2.30 && abs(p.x) < 0.32 ? vec2(0.5 + (p.x + 0.4) / 0.8 * 0.5, -1.0 - p.z) : vec2((p.z + 1.5) / 3.0 * 0.5, (2.4 - p.y) / 2.2);
	return texture(mark_tex, u).rg * area;
}
vec3 coat_glow(vec2 m, float strand) {
	float beat = 0.86 + 0.14 * sin(TIME * 1.3); float power = (0.75 + state.x * 1.5) * mix(1.0, 1.5, max(omg_night, omg_infernal)) * beat; vec3 g = pow(omg_glow.rgb, vec3(2.3));
	return (g * m.y * 0.26 * strand + g * m.x * mix(0.5, 2.3, strand)) * power;
}
