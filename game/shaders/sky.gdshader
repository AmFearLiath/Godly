shader_type sky;
render_mode use_quarter_res_pass;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
uniform bool calm = false;
uniform float gust=0.;
uniform float winter_light = 0.;
uniform vec3 sun = vec3(0.4, 0.5, 0.3); uniform vec3 moon = vec3(-0.4, 0.5, -0.3); uniform float day = 1.0; uniform float dusk = 0.0;  uniform float clouds = 0.45; uniform float storm = 0.0;
global uniform float omg_divine; global uniform float omg_infernal;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float cl(vec2 u, float t) { float a = texture(omg_noise, u * 0.10 + t).r, b = texture(omg_noise, u * 0.33 - t * 1.6).g, c = texture(omg_noise, u * 0.9 + t * 2.0).r; return a * 0.62 + b * 0.27 + c * 0.13; }
void sky() {
	vec3 d = EYEDIR; float h = max(d.y, 0.0); float sd = max(dot(d, sun), 0.0);
	if (AT_QUARTER_RES_PASS) {
		vec4 o = vec4(0.0);
		if (d.y > 0.015) { vec2 u = d.xz / (d.y + 0.16) * 0.9; float t = TIME * 0.0016; u += vec2(.09,.044)*gust; float n = cl(u, t); float th = mix(0.70, 0.43, clouds); float c = smoothstep(th, th + 0.17, n); float n2 = cl(u + sun.xz * 0.10 / (abs(sun.y) + 0.25), t); float lit = clamp(0.66 + (n - n2) * 5.0 - smoothstep(th + 0.10, th + 0.34, n) * 0.38, 0.06, 1.30);
			vec3 lc = mix(vec3(0.10, 0.12, 0.22), mix(vec3(1.18, 1.15, 1.10), vec3(1.45, 0.72, 0.40), dusk), day); vec3 dc = mix(vec3(0.035, 0.045, 0.10), mix(vec3(0.36, 0.45, 0.62), vec3(0.36, 0.24, 0.42), dusk), day);
			vec3 cc = mix(dc, lc, lit) + lc * pow(sd, 10.0) * (1.0 - c * 0.7) * 0.9 * day; cc = mix(cc, cc * vec3(0.42, 0.45, 0.50), storm * 0.8); cc = mix(cc, mix(vec3(.079,.065,.09), vec3(.87,.41,.235), lit * lit * lit) * mix(0.35, 1.0, day), omg_infernal * 0.78); cc = mix(cc, cc * vec3(1.10, 1.03, 0.92), omg_divine); o = vec4(cc, c * smoothstep(0.015, 0.17, d.y) * 0.94); }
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
		c = mix(c, mix(vec3(.43,.227,.162), vec3(.069,.048,.095), pow(h, 0.45)) * mix(0.30, 1.0, day) + vec3(1.0, 0.35, 0.10) * pow(sd, 12.0) * 0.5 * day, omg_infernal * 0.75); c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.72, 0.78, 0.86), storm * 0.55);
		vec4 q = QUARTER_RES_COLOR; c = mix(c, q.rgb, q.a);
		// Zwei gestaffelte Bergketten am Horizont mit Schneekämmen und Dunst im Tal.
		if (d.y < .38 && d.y > -.14) {
			vec2 axis = normalize(d.xz);
			// Winkelperiodische Silhouetten. Die Rücken liegen hinter der echten Insel.
			float a = atan(axis.y,axis.x);
			vec3 rock = texture(omg_noise,axis*1.22 + d.y*.46).rgb;
			vec3 grain = texture(omg_noise,axis*5.1 + d.y*1.87).rgb;
			float fold = .067*abs(sin(a*8.+.5*sin(a*13.)))+.029*abs(sin(a*22.+1.2));
			float crag = (rock.r-.5)*.088+(grain.g-.5)*.027;
			float peak = .202+.052*sin(a*6.+1.8)+.026*cos(a*15.)-fold+crag;
			float front = .096+.036*cos(a*5.)+.014*sin(a*19.)-.019*abs(cos(a*35.))+crag*.38;
			float ledge = .51+.24*sin(a*34.+d.y*12.)+(.55-rock.r)*1.1+.23*cos(a*87.-d.y*17.);
			float sunlit = smoothstep(.36,.82,ledge);
			float snow = smoothstep(.182,.216,d.y+(.52-rock.g)*.125+sunlit*.021) * (1.-omg_infernal);
			vec3 mountain = mix(vec3(.122,.239,.407),vec3(.33,.442,.592),sunlit);
			mountain = mix(mountain,vec3(.79,.852,.96)*(.7+.43*sunlit),snow)*(.81+.38*grain.g);
			vec3 foothill = mix(vec3(.044,.109,.188),vec3(.115,.21,.23),rock.g);
			mountain = mix(mountain,foothill,1.-smoothstep(front,front+.001,d.y));
			mountain = mix(mountain,vec3(.13,.079,.114),omg_infernal*.65);
			mountain *= mix(vec3(.13,.16,.28),mix(vec3(1.),vec3(1.,.57,.45),dusk),day);
			c = mix(c,mountain,(1.-smoothstep(max(peak,front),max(peak,front)+.002,d.y))*smoothstep(-.14,.12,d.y)*(.82-.54*storm));
		}
		if(day<.37 && d.y>.105){
			float clear=(1.-smoothstep(.05,.37,day))*(1.-storm)*smoothstep(.105,.32,d.y);
			float t=calm?0.:TIME;
			if(winter_light>.18){
				float a=atan(d.x,d.z);
				float curtain=.40+.069*sin(a*4.+t*.141)+.057*sin(a*9.-t*.083);
				float y=d.y-curtain;
				float glow=smoothstep(-.013,.051,y)*(1.-smoothstep(.048,.36,y));
				float beams=texture(omg_noise,vec2(a*1.81+t*.031,y*.46)).r;
				vec3 tint=mix(vec3(.041,.651,.447),vec3(.191,.153,.456),smoothstep(.018,.156,y));
				tint=mix(tint,vec3(.753,.094,.191),omg_infernal*.74);
				c+=tint*glow*beams*clear*winter_light*.72;
			}
			float elapsed=mod(t,19.);
			if(elapsed<1.38 && !calm){
				float a=atan(d.x,d.z);
				float u=a+.71+sin(floor(t/19.)*19.)*1.45;
				float h0=d.y-.68+.36*u;
				float delta=elapsed*.69-u;
				float tail=smoothstep(-.016,.005,delta)*(1.-smoothstep(.0,.356,delta));
				c+=vec3(.81,.903,1.)*clear*exp(-abs(h0)*594.)*tail*2.7*smoothstep(.0,.39,elapsed)*(1.-smoothstep(.77,1.34,elapsed));
			}
		}
		COLOR = c;
	}
}
