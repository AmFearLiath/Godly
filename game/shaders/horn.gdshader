shader_type spatial;
// Horn, Krallen, Nase, Zunge und Zähne. mode: 0 Horn, 1 Nase und Zunge, 2 Zahn.
global uniform float omg_divine;
global uniform float omg_infernal;
global uniform vec4 omg_glow : source_color;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D skin_n : filter_linear_mipmap, repeat_enable;
uniform int mode = 0;
instance uniform vec4 spell : instance_index(9) = vec4(0.);
instance uniform vec4 crown : instance_index(11) = vec4(0.);
instance uniform vec3 tongue_dir : instance_index(12) = vec3(0.);
varying vec3 rp;
void vertex() {
	rp = CUSTOM0.xyz;
	if(mode==0 && rp.y>2.42){
		// In der Achse des gedrehten Kopfes wachsen nur die Hornspitzen.
		VERTEX+=crown.xyz*(.34*omg_infernal+.115*omg_divine)*smoothstep(2.55,3.21,rp.y);
	}
	if(mode==1 && COLOR.g<.5) {
		float reach=smoothstep(1.84,2.25,-rp.z);
		VERTEX+=tongue_dir*reach;
		float length_out=length(tongue_dir);
		VERTEX.y+=length_out*(.085*sin(reach*3.14)-.51*smoothstep(.71,1.,reach)*smoothstep(.16,.33,length_out));
	}
	if(mode==2) VERTEX+=crown.xyz*omg_infernal*clamp((rp.y-2.0)*.62,-.053,.052);
}
void fragment() {
	float n = texture(noise_tex, rp.zy * 1.1 + rp.x).r, m = texture(noise_tex, vec2(rp.y * 6.0, rp.x + rp.z) * 0.9).g;
	if (mode == 0) { vec3 c = mix(vec3(0.17, 0.115, 0.075), vec3(0.42, 0.33, 0.235), n * 0.7 + m * 0.4); c = mix(c, vec3(0.045, 0.036, 0.034), COLOR.g * 0.85); c = mix(c, c * vec3(1.35, 1.2, 0.95), omg_divine * 0.6); c = mix(c, vec3(0.045, 0.030, 0.030), omg_infernal * 0.75);
	if(rp.y>2.41) c=mix(c,vec3(.92,.552,.143),omg_divine*COLOR.g);
	ALBEDO=c*mix(.32,.85,COLOR.r);
	ROUGHNESS = 0.36 + 0.2 * m; SPECULAR = 0.5; float crack = texture(noise_tex, vec2(rp.x * 1.7, (rp.y + rp.z) * 0.32)).b; EMISSION = pow(omg_glow.rgb, vec3(2.3)) * omg_infernal * step(rp.y, 1.0) * (0.12 + smoothstep(0.055, 0.0, abs(crack - 0.5)) * 2.2); }
	else if (mode == 1) { vec4 t = texture(skin_n, (rp.xy+rp.z*.43) * 5.3);
		vec3 nose = vec3(.032,.023,.024)*(.5+1.12*t.b);
		nose*=.63+.62*smoothstep(2.11,2.23,rp.y);
		nose*=.72+.28*smoothstep(.001,.012,abs(rp.x));
		vec3 tongue = mix(vec3(0.50, 0.135, 0.135), vec3(0.62, 0.22, 0.20), n); ALBEDO = mix(tongue, nose, COLOR.g); ROUGHNESS = mix(0.36, 0.17 + 0.28 * t.b, COLOR.g); SPECULAR = 0.55; NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(t.rg * 2.0 - 1.0, 0.0, 0.0)).xyz * mix(.18,.48,COLOR.g)); }
	else { ALBEDO = mix(vec3(0.74, 0.67, 0.52), vec3(0.86, 0.82, 0.72), n); ROUGHNESS = 0.22; SPECULAR = 0.6; }
	// Brumms Nasenspiegel. Das warme Streiflicht um die beiden Vertiefungen
	// behält auch unter der Mähne eine lesbare Silhouette.
	if(mode==1 && COLOR.g>.5 && rp.z < -2.175){
		vec2 uv=vec2(abs(rp.x)-.056,rp.y-2.216);
		float side=smoothstep(2.315,2.351,-rp.z);
		float hole=length(vec2(uv.x,uv.y-.25*uv.x)*vec2(34.,46.));
		float dark=(1.-smoothstep(.59,1.15,hole))*side;
		float rim=exp(-6.*abs(hole-1.11))*side;
		float brow=smoothstep(2.223,2.285,rp.y);
		float grain=texture(noise_tex,rp.xy*2.35+rp.z*.61).b;
		float sheen=(.26+.74*grain)*brow*(.56+.44*side);
		ALBEDO=ALBEDO*(1.-.94*dark)+vec3(.09,.065,.061)*rim;
		EMISSION+=vec3(.138,.143,.169)*(sheen+.27*rim)*(1.-dark);
		ROUGHNESS=mix(.33,.17,brow)+.36*dark;
	}
	if(mode==1) EMISSION+=spell.rgb*spell.w*mix(1.04,.04,COLOR.g);
}
