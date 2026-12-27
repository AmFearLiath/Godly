shader_type spatial;
// Auge: UV ist die Blickrichtung in der Augenebene, CUSTOM0.z < 0 die Vorderseite.
render_mode specular_schlick_ggx;
global uniform float omg_infernal;
global uniform float omg_divine;
instance uniform vec4 iris : source_color, instance_index(5) = vec4(0.78, 0.42, 0.06, 1.0);
instance uniform float pupil : instance_index(6) = 0.38;
instance uniform float own : instance_index(7) = 0.0;      // 1: Augenfarbe folgt nicht der Gesinnung
instance uniform float disc : instance_index(8) = 0.78;     // Größe der Iris im Augapfel
varying float front;
void vertex() { front = CUSTOM0.z; }
void fragment() {
	float evil = omg_infernal * (1.0 - own);
	float r = length(UV) + step(0.0, front) * 2.0; float a = atan(UV.y, UV.x); float R = disc;
	float fib = 0.5 + 0.5 * sin(a * 37.0 + sin(a * 11.0) * 3.0) * sin(r * 26.0); vec3 ic = mix(iris.rgb, vec3(0.85, 0.05, 0.015), evil * 0.85); vec3 c = mix(ic * 0.55, ic * 1.5, smoothstep(R, R * 0.35, r)) * mix(0.72, 1.2, fib); c *= smoothstep(R, R * 0.84, r) * 0.9 + 0.1;
	vec3 white = mix(vec3(0.80, 0.77, 0.72), vec3(0.62, 0.40, 0.34), smoothstep(0.7, 1.0, r) * 0.6); float px = length(UV * vec2(mix(1.0, 1.9, evil), 1.0)); c = mix(c, vec3(0.004), smoothstep(pupil * R + 0.035, pupil * R - 0.02, px)); c = mix(c, white, smoothstep(R - 0.02, R + 0.05, r));
	c *= mix(vec3(0.80, 0.74, 0.68), vec3(1.0), smoothstep(R - 0.05, R - 0.12, r)); c *= mix(1.0, 0.45, smoothstep(0.05, 0.62, UV.y)); ALBEDO = c; ROUGHNESS = 0.04; SPECULAR = 0.75; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.02; EMISSION = ic * (0.05 + evil * 0.9 * smoothstep(R, pupil * R, r) * step(r, R)) * step(r, R + 0.02) + vec3(1.0) * smoothstep(0.13, 0.09, length(UV - vec2(0.24, 0.30))) * 0.55 * step(front, 0.0);
	AO = mix(0.55, 1.0, smoothstep(1.0, 0.45, r)); AO_LIGHT_AFFECT = 0.6;
}
