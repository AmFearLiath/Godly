shader_type sky;
render_mode use_quarter_res_pass;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun = vec3(0.4, 0.5, 0.3); uniform vec3 moon = vec3(-0.4, 0.5, -0.3); uniform float day = 1.0; uniform float dusk = 0.0;  uniform float clouds = 0.45; uniform float storm = 0.0;
global uniform float omg_divine; global uniform float omg_infernal;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float cl(vec2 u, float t) { float a = texture(omg_noise, u * 0.10 + t).r, b = texture(omg_noise, u * 0.33 - t * 1.6).g, c = texture(omg_noise, u * 0.9 + t * 2.0).r; return a * 0.62 + b * 0.27 + c * 0.13; }
void sky() {
	vec3 d = EYEDIR; float h = max(d.y, 0.0); float sd = max(dot(d, sun), 0.0);
	if (AT_QUARTER_RES_PASS) {
		vec4 o = vec4(0.0);
		if (d.y > 0.015) { vec2 u = d.xz / (d.y + 0.16) * 0.9; float t = TIME * 0.0016; float n = cl(u, t); float th = mix(0.70, 0.43, clouds); float c = smoothstep(th, th + 0.17, n); float n2 = cl(u + sun.xz * 0.10 / (abs(sun.y) + 0.25), t); float lit = clamp(0.66 + (n - n2) * 5.0 - smoothstep(th + 0.10, th + 0.34, n) * 0.38, 0.06, 1.30);
			vec3 lc = mix(vec3(0.10, 0.12, 0.22), mix(vec3(1.18, 1.15, 1.10), vec3(1.45, 0.72, 0.40), dusk), day); vec3 dc = mix(vec3(0.035, 0.045, 0.10), mix(vec3(0.36, 0.45, 0.62), vec3(0.36, 0.24, 0.42), dusk), day);
			vec3 cc = mix(dc, lc, lit) + lc * pow(sd, 10.0) * (1.0 - c * 0.7) * 0.9 * day; cc = mix(cc, cc * vec3(0.42, 0.45, 0.50), storm * 0.8); cc = mix(cc, mix(vec3(0.10, 0.035, 0.035), vec3(0.95, 0.30, 0.12), lit * lit) * mix(0.35, 1.0, day), omg_infernal * 0.78); cc = mix(cc, cc * vec3(1.10, 1.03, 0.92), omg_divine); o = vec4(cc, c * smoothstep(0.015, 0.17, d.y) * 0.94); }
		COLOR = o.rgb; ALPHA = o.a;
	} else {
		vec3 zen = mix(vec3(0.010, 0.018, 0.055), vec3(0.035, 0.180, 0.62), day), hor = mix(vec3(0.045, 0.075, 0.16), vec3(0.30, 0.60, 0.99), day); zen = mix(zen, vec3(0.12, 0.15, 0.38), dusk * 0.7); hor = mix(hor, vec3(1.0, 0.48, 0.24), dusk * (0.35 + 0.65 * pow(clamp(dot(normalize(d.xz + 0.0001), normalize(sun.xz + 0.0001)) * 0.5 + 0.5, 0.0, 1.0), 2.0)));
		vec3 c = mix(hor, zen, pow(h, 0.42)); c = mix(c, hor * 0.85, smoothstep(0.0, -0.25, d.y));
		c += (mix(vec3(1.0, 0.86, 0.62), vec3(1.0, 0.45, 0.18), dusk)) * (pow(sd, 6.0) * 0.16 + pow(sd, 90.0) * 0.5) * max(day, dusk); c += vec3(1.0, 0.9, 0.7) * smoothstep(0.99955, 0.99975, sd) * 14.0 * max(day, dusk * 0.6);
		float nt = 1.0 - day * 0.97;
		if (nt > 0.05 && d.y > -0.05) {
			vec3 q = d * 190.0; vec3 id = floor(q); float s = hash(id); float st = smoothstep(0.9965, 1.0, s) * smoothstep(0.48, 0.10, length(fract(q) - 0.5)); c += mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.65), hash(id + 3.0)) * st * 5.0 * nt * (0.7 + 0.3 * sin(TIME * 2.0 + s * 900.0)) * smoothstep(0.0, 0.2, d.y);
			vec3 ax = normalize(vec3(0.5, 0.45, -0.74)); float b = abs(dot(d, ax)); float mw = exp(-b * b * 14.0); vec2 mu = vec2(atan(d.x, d.z), d.y) * 0.7; float mn = texture(omg_noise, mu * 1.1).r * 0.7 + texture(omg_noise, mu * 3.0).g * 0.4; c += (vec3(0.16, 0.17, 0.34) * smoothstep(0.35, 0.9, mn) + vec3(0.22, 0.12, 0.22) * smoothstep(0.6, 1.0, mn)) * mw * nt;
			float md = max(dot(d, moon), 0.0); vec3 mx = normalize(cross(moon, vec3(0.0, 1.0, 0.0))), my = cross(mx, moon); vec2 mp = vec2(dot(d, mx), dot(d, my)) / 0.058; float mr = length(mp); if (mr < 1.0 && md > 0.5) { float cr = texture(omg_noise, mp * 0.17 + 0.4).r; float sh = sqrt(1.0 - mr * mr); c = mix(c, vec3(0.92, 0.95, 1.0) * (0.55 + 0.7 * cr) * (0.35 + 0.8 * sh) * 1.5, smoothstep(1.0, 0.96, mr) * nt); } c += vec3(0.30, 0.40, 0.70) * (pow(md, 60.0) * 0.35 + pow(md, 8.0) * 0.07) * nt;
			if (d.y > 0.05) { float a = 0.0; vec2 au = d.xz / (d.y + 0.35); for (int i = 0; i < 4; i++) { float fi = float(i); vec2 p = au * (1.0 + fi * 0.07); float w = texture(omg_noise, p * vec2(0.05, 0.16) + TIME * 0.0022).r; a += smoothstep(0.075, 0.0, abs(w - 0.5)) * (1.0 - fi * 0.22); } c += mix(vec3(0.05, 0.62, 0.42), vec3(0.42, 0.18, 0.72), smoothstep(0.1, 0.7, d.y)) * a * 0.17 * nt * smoothstep(0.05, 0.3, d.y) * (1.0 - omg_infernal * 0.8); }
		}
		c = mix(c, mix(vec3(0.52, 0.17, 0.09), vec3(0.11, 0.035, 0.045), pow(h, 0.45)) * mix(0.30, 1.0, day) + vec3(1.0, 0.35, 0.10) * pow(sd, 12.0) * 0.5 * day, omg_infernal * 0.75); c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.72, 0.78, 0.86), storm * 0.55);
		vec4 q = QUARTER_RES_COLOR; c = mix(c, q.rgb, q.a);
		// Zwei gestaffelte Bergketten am Horizont mit Schneekämmen und Dunst im Tal.
		if (d.y < .38 && d.y > -.14) {
			vec2 axis = normalize(d.xz);
			vec3 ridges = texture(omg_noise,axis*.12).rgb;
			vec3 rock = texture(omg_noise,axis*.74 + d.y*.24).rgb;
			float crag = (rock.r-.5)*.071 + (texture(omg_noise,axis*3.8).g-.5)*.021;
			float peak = .035+.28*ridges.r+.08*ridges.g+crag;
			float snow = smoothstep(.16,.29,d.y+.085*(rock.b-.5)) * (1.-omg_infernal);
			vec3 mountain = mix(vec3(.102,.216,.386),vec3(.94,.96,1.12),snow)*(.52+rock.g);
			float front = .04+.21*ridges.b+crag*.62;
			mountain = mix(mountain,vec3(.045,.15,.235)*(.76+rock.r*.6),1.-smoothstep(front,front+.002,d.y));
			mountain = mix(mountain,vec3(.25,.055,.04),omg_infernal*.82);
			mountain *= mix(vec3(.13,.16,.28),mix(vec3(1.),vec3(1.,.57,.45),dusk),day);
			c = mix(c,mountain,(1.-smoothstep(max(peak,front),max(peak,front)+.002,d.y))*smoothstep(-.14,.19,d.y)*(.74-.48*storm));
		}
		COLOR = c;
	}
}
