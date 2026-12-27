// Gemeinsame Grundlage aller Landschaftsshader: Karten der Insel, Wiesenfarbe,
// Wolkenschatten und die örtliche Verwandlung durch die Gesinnung.
global uniform sampler2D omg_height : filter_linear, repeat_disable;
global uniform sampler2D omg_splat : filter_linear, repeat_disable;      // Wald, Weg, Sand, Asche
global uniform sampler2D omg_cover : filter_linear, repeat_disable;      // Grasdichte, Trockenheit, Acker, Brand
global uniform sampler2D omg_damp : filter_linear, repeat_disable;       // Nähe zu Bach und See
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform vec4 omg_map;          // halbe Kantenlänge, Zellgröße, Punkte je Kante, Schneegrenze
global uniform vec4 omg_center;       // Ursprung der Verwandlung (xz), Reichweite der Anhöhe, Regen
global uniform float omg_season;
global uniform vec4 omg_year; // Blüte, Laubfall, Schnee, Morgenreif
global uniform float omg_wind;
global uniform float omg_night;
global uniform float omg_cloud;
global uniform float omg_divine;
global uniform float omg_infernal;
vec2 map_uv(vec2 xz) { return ((xz + omg_map.x) / omg_map.y + 0.5) / omg_map.z; }
float damp_at(vec2 xz) { return textureLod(omg_damp, xz / (omg_map.x * 2.0) + 0.5, 0.0).r; }
float height_at(vec2 xz) { return textureLod(omg_height, map_uv(xz), 0.0).r; }
float cloud_shade(vec2 xz) { float n = textureLod(omg_noise, xz * 0.00095 + TIME * vec2(0.0021, 0.0012), 1.0).r * 0.72 + textureLod(omg_noise, xz * 0.0036 + TIME * vec2(0.0034, 0.0019), 1.0).g * 0.28; return 1.0 - 0.54 * smoothstep(0.73 - omg_cloud * 0.55, 0.92 - omg_cloud * 0.55, n) * (1.0 - omg_night); }
// Verwandlung kriecht vom Tempel aus über das Land: x = göttlich, y = höllisch
vec2 spread(vec2 xz) { if(max(omg_divine,omg_infernal)<=.02) return vec2(0.); float d = distance(xz, omg_center.xy) / 820.0; float n = textureLod(omg_noise, xz * 0.0045, 0.0).r * 0.7 + textureLod(omg_noise, xz * 0.021, 0.0).g * 0.3; float edge = d * 0.55 + (n - 0.5) * 0.55; return clamp((vec2(omg_divine, omg_infernal) * 1.75 - 0.30 - edge) * 3.0, 0.0, 1.0) * smoothstep(0.02, 0.12, vec2(omg_divine, omg_infernal)); }
vec3 meadow(vec2 xz, vec4 cover, vec2 sp) {
	vec4 n = texture(omg_noise, xz * 0.0031); vec4 m = texture(omg_noise, xz * 0.017 + 0.3);
	vec3 c = mix(vec3(0.020, 0.108, 0.044), vec3(0.123, 0.264, 0.038), smoothstep(0.30, 0.70, n.r)); c = mix(c, vec3(0.034, 0.128, 0.056), smoothstep(0.55, 0.80, n.b) * 0.55);
	c = mix(c, vec3(0.215, 0.240, 0.050), smoothstep(0.60, 0.90, n.g) * 0.50); c *= 0.36 + 1.14 * m.r; c = mix(c, c * vec3(1.25, 1.02, 0.80), smoothstep(0.35, 0.75, m.b) * 0.6);
	c = mix(c, vec3(0.38, 0.28, 0.075) * (0.7 + 0.6 * m.g), cover.g * 0.70); c = mix(c, vec3(0.50, 0.36, 0.09) * (0.75 + 0.5 * m.g), cover.b * 0.85);
	c = mix(c, c * vec3(0.82, 1.22, 0.80) + vec3(0.012, 0.030, 0.004), sp.x); c = mix(c, mix(vec3(.107,.102,.049), vec3(.034,.031,.048), m.g) * (0.6 + n.r), sp.y * 0.78);
	c *= 1. + vec3(-.14,.11,.08)*omg_year.x;
	c = mix(c,c*vec3(2.42,1.02,.58)+vec3(.049,.009,.0),omg_year.y*(.56+.42*n.g));
	return mix(c, vec3(0.022, 0.019, 0.018), cover.a * 0.9);
}
