shader_type canvas_item;
global uniform sampler2D omg_height : filter_linear, repeat_disable;
global uniform sampler2D omg_splat : filter_linear, repeat_disable;
global uniform sampler2D omg_damp : filter_linear, repeat_disable;
global uniform vec4 omg_map;
global uniform sampler2D omg_seen : filter_linear, repeat_disable;
global uniform sampler2D omg_noise : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 step_uv = vec2(.003,0.);
	float h = texture(omg_height,UV).r;
	float sun = texture(omg_height,UV+step_uv+step_uv.yx).r - texture(omg_height,UV-step_uv-step_uv.yx).r;
	vec4 splat = texture(omg_splat,UV);
	vec3 meadow = mix(vec3(.48,.63,.36),vec3(.11,.34,.23),splat.r);
	meadow = mix(meadow,vec3(.91,.73,.45),max(splat.g,splat.b));
	vec3 high = mix(vec3(.54,.44,.33),vec3(.97,.92,.78),smoothstep(.68,1.,h/omg_map.w));
	vec3 land = mix(meadow,high,smoothstep(29.,90.,h)) * clamp(.92+sun*.034,.45,1.42);
	vec3 water = mix(vec3(.045,.15,.27),vec3(.25,.68,.77),smoothstep(-22.,.0,h));
	float wet = max(smoothstep(.86,1.,texture(omg_damp,UV).r),1.-smoothstep(-.4,.4,h));
	float puff = texture(omg_noise,UV*3.+TIME*.006).r;
	float veil = smoothstep(.25,.75,1.-texture(omg_seen,UV).r+(puff-.5)*.35);
	COLOR = vec4(mix(mix(land,water,wet),mix(vec3(.50,.58,.70),vec3(.86,.90,.95),puff),veil*.94),1.);
}
