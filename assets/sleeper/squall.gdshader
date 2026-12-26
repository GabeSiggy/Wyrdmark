shader_type sky;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

float wind(vec2 p) {
	float result = 0.0;
	float amp = 0.53;
	for (int i=0;i<7;i++) {
		result += textureLod(grain,p,0.0).r * amp;
		amp *= 0.54;
		p = mat2(vec2(1.64,1.29),vec2(-1.29,1.64))*p+0.37;
	}
	return result;
}
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y,0.0);
	vec2 uv = d.xz/(h+0.1);
	vec2 q = uv*0.097+vec2(0.45,TIME*0.0016);
	float clouds = wind(q);
	float cover = smoothstep(0.285,0.545,clouds);
	vec3 sun = normalize(vec3(-1,0.26,0.49));
	float k = max(dot(d,sun),0.0);
	vec3 amber = vec3(1.0,0.28,0.08);
	vec3 base = mix(vec3(1.42,0.73,0.42),vec3(0.09,0.16,0.29),smoothstep(0.0,0.49,h));
	vec3 light = amber*(2.8*pow(k,22.0)+7.0*pow(k,320.0)+28.0*smoothstep(0.99987,0.99993,k));
	float lit = clamp((wind(q+vec2(0.025,-0.012))-clouds)*3.2+0.32,0.0,1.0);
	vec3 cloud = mix(vec3(0.044,0.052,0.084),vec3(0.18,0.132,0.132),lit);
	cloud += amber*pow(k,11.0)*(lit+0.06)*1.05;
	COLOR = mix(base+light,cloud,cover*smoothstep(0.012,0.11,h));
	COLOR = mix(vec3(0.36,0.31,0.31),COLOR,smoothstep(-0.08,0.06,d.y));
}
