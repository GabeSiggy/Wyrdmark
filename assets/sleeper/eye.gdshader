shader_type spatial;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	vec2 uv = (p.xy-vec2(0.06,0.03))*vec2(1.56,1.0);
	float r = length(uv);
	float iris = smoothstep(0.235,0.36,r)*(1.0-smoothstep(0.39,0.54,r));
	float glint = 1.0-smoothstep(0.01,0.095,length(uv-vec2(-0.19,0.23)));
	ALBEDO = vec3(0.004,0.008,0.01);
	EMISSION = vec3(0.039,0.024,0.009)*iris + vec3(0.81,0.62,0.55)*glint;
	ROUGHNESS = 0.19;
	SPECULAR = 0.16;
}
