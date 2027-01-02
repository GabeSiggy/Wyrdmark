shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform vec3 cloth : source_color;
uniform float lightness;
uniform float offset;
uniform float glint;
varying vec3 world;
void vertex(){
	VERTEX += NORMAL * (0.006*glint);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
	float edge = pow(1.0-abs(dot(normalize(NORMAL),VIEW)), 2.6);
	float wash = 0.5 + 0.5*sin(19.0*world.y + 4.0*sin(world.x*2.0+TIME) + offset + TIME*2.0);
	vec3 glow = vec3(0.15,0.82,0.85);
	ALBEDO = cloth;
	EMISSION = vec3(0.85,1.0,0.96)*glint*5.0 + cloth*(0.35+lightness) + glow*(0.32*edge+wash*wash*0.045);
	ROUGHNESS = 0.72;
	ALPHA = clamp(0.84 + edge*0.15 + wash*0.05 + 0.055*sin(TIME*1.8+offset),0.0,1.0);
}
