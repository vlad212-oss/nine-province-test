shader_type spatial;
render_mode cull_disabled;
varying vec3 world_pos;
void vertex() { world_pos=VERTEX; }
float grain(vec2 p) {
	vec3 v=fract(vec3(p.xyx)*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise2(vec2 p) {
	vec2 a=floor(p), b=fract(p);
	b=b*b*(3.0-2.0*b);
	return mix(mix(grain(a),grain(a+vec2(1,0)),b.x),
		mix(grain(a+vec2(0,1)),grain(a+vec2(1)),b.x),b.y);
}
void fragment() {
	vec2 p=floor(world_pos.xz*9.0)/9.0;
	float bank=abs(UV.y)-UV2.x;
	float rough=(noise2(p*.56)-.5)*.8+(noise2(p*2.7)-.5)*.31;
	float d=bank+rough;
	if(d>1.18+rough*.5) discard;
	float distance_fade=1.0-smoothstep(12.0,95.0,length(VERTEX));
	float flow=UV.x-TIME*.86;
	float riffle=noise2(vec2(flow*.68,UV.y*5.2+noise2(p*.65)*2.1));
	float pools=noise2(p*.083);
	float shoal=smoothstep(-6.0,-.2,d+1.6*(pools-.5));
	vec3 water=mix(vec3(.037,.129,.162),vec3(.09,.265,.255),shoal);
	water+=vec3(.045,.065,.075)*(pools-.45);
	water+=vec3(.085,.15,.16)*smoothstep(.68,.92,riffle)*distance_fade;
	water+=vec3(.07,.08,.105)*pow(1.0-clamp(VIEW.z,0.0,1.0),2.0);
	float foam=(1.0-smoothstep(.04,.28,abs(d+.17)))*smoothstep(.43,.69,riffle);
	water+=vec3(.27,.31,.26)*foam*distance_fade;
	vec3 silt=mix(vec3(.088,.084,.061),vec3(.23,.185,.115),noise2(p*1.6));
	silt*=.72+.45*grain(p);
	ALBEDO=mix(water,silt,smoothstep(-.05,.08,d));
	EMISSION=water*.27*(1.0-smoothstep(-.1,.08,d));
	ROUGHNESS=mix(.55,1.0,step(0.0,d));
}
