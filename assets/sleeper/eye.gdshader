shader_type spatial;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
}

void fragment() {
	// A passing slit of reflected sky every eighteen seconds.
	float phase = mod(TIME,18.0);
	float lift = smoothstep(4.0,7.5,phase)*(1.0-smoothstep(8.0,11.0,phase));
	float lid = p.y+0.12-0.22*p.x*p.x;
	float opening = (0.06+0.49*lift)*max(0.0,1.0-p.x*p.x*1.35);
	float wet = smoothstep(-0.035,0.0,lid)*(1.0-smoothstep(opening,opening+0.025,lid));
	float gleam = exp(-400.0*lid*lid-6.0*p.x*p.x);
	vec3 basalt = texture(rock,p.xy*0.37).rgb*vec3(0.24,0.26,0.28);
	ALBEDO = mix(basalt,vec3(0.004,0.008,0.01),wet);
	EMISSION = vec3(0.27,0.26,0.24)*gleam;
	ROUGHNESS = mix(0.93,0.13,wet);
	SPECULAR = 0.15;
}
