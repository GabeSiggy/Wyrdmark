shader_type spatial;
// Short hair without hair cards. Strands are noise drawn out along the way the hair lies (the
// tangent), they tilt the light, and their tips glow when the sun is behind the animal.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float fine = 15.0;
varying vec3 spot;
varying vec3 way;
varying vec3 lie;

void vertex() {
	spot = VERTEX;
	way = NORMAL;
	lie = TANGENT;
}

float strands(vec3 p, vec3 along, vec3 across) {
	vec2 at = vec2(dot(p, along) * fine * 0.16, dot(p, across) * fine);
	vec2 wide = vec2(dot(p, along) * fine * 0.05, dot(p, across) * fine * 0.27);
	return texture(grain, at).r * 0.6 + texture(grain, wide + 0.37).g * 0.4;
}

void fragment() {
	vec3 along = normalize(lie);
	vec3 across = normalize(cross(normalize(way), along));
	float s = strands(spot, along, across);
	float e = 0.0022;
	float side = strands(spot + across * e, along, across) - s;
	float near = smoothstep(14.0, 3.0, -VERTEX.z);
	vec3 bend = normalize(TANGENT);
	vec3 over = normalize(cross(normalize(NORMAL), bend));
	NORMAL = normalize(NORMAL - over * side * 3.4 * near + bend * (s - 0.5) * 0.35);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	c *= mix(1.0, 0.5 + s, 0.35 + 0.65 * near);
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * (1.0 + edge * 0.9);
	ROUGHNESS = 0.82 - 0.2 * s;
	SPECULAR = 0.25;
	BACKLIGHT = c * edge * 0.9;
}
