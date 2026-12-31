shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(1.0 - max(0.0, dot(n, VIEW)), 2.4);
	float line = n.y + 0.35 * sin(n.x * 7.0 + TIME * 4.0) + 0.10 * sin(n.z * 18.0 - TIME * 9.0);
	float second = n.x + 0.31 * sin(n.z * 9.0 - TIME * 3.0) + 0.08 * sin(n.y * 22.0 + TIME * 7.0);
	float bolt = 1.0 - smoothstep(0.01, 0.065, min(abs(line), abs(second)));
	ALBEDO = vec3(0.22, 0.56, 1.0) * (0.16 + 2.2 * rim) + vec3(0.8, 1.2, 1.6) * bolt;
	ALPHA = 0.78;
}
