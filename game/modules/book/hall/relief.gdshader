shader_type spatial;
// Die Insel im Weltenbecken: echtes Gelände, stark verkleinert. Unbekanntes bleibt flach, bis es entdeckt ist.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
global uniform sampler2D omg_height : filter_linear, repeat_disable;
global uniform sampler2D omg_splat : filter_linear, repeat_disable;
global uniform sampler2D omg_damp : filter_linear, repeat_disable;
global uniform sampler2D omg_seen : filter_linear, repeat_disable;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
global uniform vec4 omg_map;
global uniform vec4 omg_year;
uniform float span = 5.;     // Kantenlänge der ganzen Karte im Becken
uniform float tall = .6;     // Höhe des höchsten Bergs
uniform float radius = 2.52;
uniform float clock;
varying vec2 uv;
varying vec2 local;
float land(vec2 p) { return max(texture(omg_height, p).r, 0.) / omg_map.w * tall * smoothstep(.1, .8, texture(omg_seen, p).r); }
void vertex() {
	local = VERTEX.xz; uv = VERTEX.xz / span + .5; VERTEX.y = land(uv);
	float e = .0035; NORMAL = normalize(vec3(land(uv - vec2(e, 0.)) - land(uv + vec2(e, 0.)), 2. * e * span, land(uv - vec2(0., e)) - land(uv + vec2(0., e))));
}
void fragment() {
	if (length(local) > radius) discard;
	float e = .0014, h = texture(omg_height, uv).r;
	vec3 n = normalize(vec3(land(uv - vec2(e, 0.)) - land(uv + vec2(e, 0.)), 2. * e * span, land(uv - vec2(0., e)) - land(uv + vec2(0., e))));
	vec4 splat = texture(omg_splat, uv); float grain = texture(omg_noise, uv * 9.).r;
	vec3 meadow = mix(vec3(.27, .45, .13), vec3(.045, .19, .085), smoothstep(.1, .7, splat.r));
	meadow *= .82 + .4 * grain;
	meadow = mix(meadow, vec3(.80, .62, .36), max(splat.g, splat.b));
	vec3 high = mix(vec3(.36, .29, .22), vec3(.92, .92, .95), smoothstep(.62, .9, h / omg_map.w + (grain - .5) * .15));
	vec3 c = mix(meadow, high, smoothstep(34., 84., h + (grain - .5) * 24.));
	c = mix(c, vec3(.86, .90, .95), omg_year.z * smoothstep(.55, .9, n.y) * .85);
	c = mix(vec3(.86, .74, .50), c, smoothstep(.8, 3.4, h));
	float wet = max(smoothstep(.86, 1., texture(omg_damp, uv).r), 1. - smoothstep(-.2, .5, h));
	vec2 r1 = texture(omg_noise, uv * 15. + clock * vec2(.010, .006)).rg - .5, r2 = texture(omg_noise, uv * 27. - clock * vec2(.008, .012)).rg - .5;
	vec3 sea = mix(vec3(.004, .055, .16), vec3(.05, .42, .50), smoothstep(-16., -.5, h));
	float foam = smoothstep(-1.6, -.1, h) * smoothstep(.5, .7, texture(omg_noise, uv * 20. + clock * .012).g + .12 * sin(h * 5. + clock * 1.6)) * step(h, .3);
	// Kolorierte Höhenzüge, eine feine Federlinie an der Küste und Nadelbäume.
	float height_band=abs(fract(h*.071+grain*.08)-.5);
	c*=1.-.19*(1.-smoothstep(.0,.08,height_band))*smoothstep(12.,35.,h);
	vec2 cell=uv*83.;
	cell.x+=.5*mod(floor(cell.y),2.);
	vec2 q=fract(cell)-.5;
	float forest=smoothstep(.22,.62,splat.r)*smoothstep(1.,9.,h);
	float pine=1.-smoothstep(.0,.068,max(abs(q.x)-.25*(q.y+.54)-.08,abs(q.y)-.36));
	c=mix(c,mix(vec3(.015,.068,.052),vec3(.09,.31,.16),step(q.x,0.)),forest*pine);
	sea=mix(sea,vec3(.61,.86,.81),.5*(1.-smoothstep(.06,.41,abs(h+2.6))));
	c=mix(c,sea+foam*.47,wet);
	c=mix(c,vec3(.14,.08,.04),.68*(1.-smoothstep(.14,.76,abs(h-.59))));
	n = normalize(mix(n, normalize(vec3((r1 + r2).x * .5, 1., (r1 + r2).y * .5)), wet));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	ALBEDO = c; ROUGHNESS = mix(.92, .12, wet); SPECULAR = mix(.25, .6, wet);
	float glint=pow(max(0.,dot(n,normalize(vec3(.13,1.,.12)))),144.)*wet;
	EMISSION = c * .10+vec3(.48,.73,.92)*glint*smoothstep(.43,.68,r1.y+r2.x);
}
