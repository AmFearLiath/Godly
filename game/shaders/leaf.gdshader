shader_type spatial;
// Laub. INSTANCE_CUSTOM: x Verkohlung, y Welke, z freier Zufall.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
#include "ground.gdshaderinc"
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool evergreen = false;
varying vec3 season_color;
varying vec2 variety;
uniform float sway = 1.0;
varying vec3 tint; varying float burn;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float hgt = max(w.y - o.y, 0.0); vec2 sp = spread(o.xz);
	float g = textureLod(omg_noise, o.xz * 0.004 - vec2(0.03, 0.018) * TIME * omg_wind, 0.0).r; float t = TIME * (1.0 + 0.4 * omg_wind);
	vec3 off = vec3(0.86, 0.0, 0.5) * (g - 0.3) * 0.035 * hgt * omg_wind + vec3(sin(t * 1.9 + w.x * 1.3 + w.z), sin(t * 2.6 + w.y * 1.7) * 0.6, cos(t * 2.1 + w.z * 1.1)) * 0.028 * sway * (0.5 + g) * omg_wind;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w + off * min(hgt, 1.0), 1.0)).xyz; float r = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 4375.5);
	tint = mix(vec3(0.74, 0.92, 0.84), vec3(1.20, 1.06, 0.78), r); tint = mix(tint, tint * vec3(1.0, 1.16, 0.86), sp.x); tint = mix(tint, mix(vec3(1.09,.61,.29), vec3(.53,.44,.55), r), sp.y * 0.9); tint = mix(tint, vec3(1.5, 0.95, 0.4), INSTANCE_CUSTOM.y); tint *= cloud_shade(w.xz); burn = INSTANCE_CUSTOM.x;
	season_color=vec3(.0);
	variety=vec2(0.);
	if(abs(omg_season-1.)>.075){
		// Ein früher und ein später Baum dürfen direkt nebeneinander stehen.
		float year = mod(omg_season+.24*(r-.5)+4.,4.);
		float spring = 1.-smoothstep(.17,.8,min(year,4.-year));
		float autumn = 1.-smoothstep(.14,.72,abs(year-2.));
		float frost = 1.-smoothstep(.23,.77,abs(year-3.));
		season_color = vec3(evergreen?0.:spring*step(.61,r),evergreen?0.:autumn,frost);
		if(!evergreen) {
			variety.x=fract(r*17.+.21);
			variety.y=autumn*step(.81,variety.x)*.85;
			float drop = fract(r*17.+float(VERTEX_ID/4)*.61803);
			// Ein Teil der Laubkarten bleibt als bereifte Silhouette sichtbar.
			season_color.z *= .55+.38*drop;
			tint*=mix(vec3(1.),vec3(.91,1.24,.79),spring);
		}
	}
	// Blüten liegen im zweiten Feld der unteren Atlaszeile.
	if (omg_year.z>.62 && UV.x>.25 && UV.x<.5 && UV.y>.5) VERTEX=vec3(0.);
	if (burn > 0.55 || sp.y * 0.8 > fract(r * 7.3 + float(VERTEX_ID / 4) * 0.137) + 0.35) VERTEX = vec3(0.0);
}
void fragment() {
	vec4 a = texture(leaves, UV); float edge = length(VERTEX); float near = smoothstep(0.6, 1.8, edge);
	// In der Nähe bricht eine zweite, kleinere Blattgruppe die großen
	// Flächen auf. Die entfernten Kronen behalten den einfachen Atlas.
	if(edge<44. && UV.x<.5 && (UV.x<.25 || UV.y<.5) && a.a>.17){
		vec2 sub=fract(UV*vec2(12.,6.)+vec2(.13,.21));
		vec4 cluster=textureLod(leaves,vec2(.258,.012)+sub*vec2(.232,.474),max(.0,log2(max(1.,edge*.37))));
		float detail=1.-smoothstep(23.,44.,edge);
		a.rgb=mix(a.rgb,cluster.rgb,.87*detail*cluster.a);
		a.a*=1.-.49*detail*(1.-cluster.a);
	}
	float shed = evergreen ? 0. : max(variety.y,smoothstep(.18,.79,season_color.z));
	ALPHA = max(.0,a.a-shed*.83) * step(fract(dot(FRAGCOORD.xy, vec2(0.7548, 0.5698))), near + 0.001); ALPHA_SCISSOR_THRESHOLD = mix(0.42, 0.28, smoothstep(60.0, 300.0, edge));
	vec3 c = a.rgb * COLOR.rgb * tint * 1.25;
	if(abs(omg_season-1.)>.075){
		float value=dot(c,vec3(.27,.61,.12));
		float warmth=clamp(COLOR.r*.26+COLOR.g*.12+variety.x*1.26-.26,0.,1.);
		c=mix(c,mix(vec3(.264,.021,.013),vec3(.64,.36,.033),warmth)*(.22+1.92*min(.31,value)),season_color.y*(.58+.4*smoothstep(.05,.44,variety.x)));
		c=mix(c,vec3(.99,.52,.56)*(.53+1.9*value),season_color.x*smoothstep(.094,.23,value)*.9);
		float dust = evergreen ? smoothstep(.019,.192,value)*.94 : 1.28;
		c=mix(c,vec3(.64,.74,.86)*(.63+1.8*value),min(1.,max(omg_year.z*.89,season_color.z*dust)));
	}
	c = mix(c, vec3(0.03), burn); ALBEDO = c; AO = COLOR.a; AO_LIGHT_AFFECT = 0.7; ROUGHNESS = mix(0.72, 0.4, omg_center.w); SPECULAR = 0.25; BACKLIGHT = c * vec3(1.0, 0.956, 0.424) * (1.016+.418*(1.-abs(dot(NORMAL,VIEW)))) * COLOR.a;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
