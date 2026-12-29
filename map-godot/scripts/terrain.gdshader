shader_type spatial;
render_mode cull_disabled;
varying vec3 location;
void vertex() { location = VERTEX; }
float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*0.1031);
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	float near_factor = 1.0 - smoothstep(25.0,160.0,length(VERTEX));
	float broad = grain(floor(location.xz*.65))-.5;
	float fine = grain(floor(location.xz*7.0))-.5;
	ALBEDO = COLOR.rgb*(1.0+near_factor*(broad*.19+fine*.29));
	ROUGHNESS = 1.0;
}
