shader_type spatial;
render_mode cull_disabled;
uniform bool mineral = false;
void fragment() {
	vec2 p = floor(UV * 180.0) / 180.0;
	float t = floor(TIME * 8.0) / 8.0;
	float wave = sin(p.y*83.0 + 2.0*sin(p.x*17.0+t)+t*1.6);
	float depth = smoothstep(0.0,0.42,1.0-length(p)+0.04*wave);
	vec3 bank = mineral ? vec3(.42,.54,.32) : vec3(.13,.15,.035);
	vec3 deep = mineral ? vec3(.015,.31,.32) : vec3(.018,.064,.043);
	float glint = smoothstep(.91,1.0,wave)*smoothstep(.45,1.0,sin(p.x*39.0+p.y*7.0-t));
	ALBEDO = mix(bank,deep,depth)+glint*(mineral ? .24 : .068);
	ROUGHNESS = .32;
}
