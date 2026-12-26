shader_type spatial;
// Falling water for the rough layouts: noise streaks sliding down a sheet.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(6.0, 18.0);
void vertex() {
	float down = 1.0 - (VERTEX.y / size.y + 0.5);
	VERTEX.z += 0.5 + sqrt(down) * 1.4;
}
void fragment() {
	vec2 p = UV * size;
	float down = UV.y;
	float a = texture(grain, vec2(p.x * 0.16, p.y * 0.018 - TIME * 0.33)).r;
	float b = texture(grain, vec2(p.x * 0.41 + 0.3, p.y * 0.035 - TIME * 0.52)).g;
	float streak = a * 0.6 + b * 0.4;
	float edge = smoothstep(0.0, 0.16, UV.x + (a - 0.5) * 0.2) * smoothstep(0.0, 0.16, 1.0 - UV.x + (b - 0.5) * 0.2);
	ALBEDO = mix(vec3(0.16, 0.3, 0.36), vec3(0.78, 0.88, 0.9), smoothstep(0.42, 0.72, streak + down * 0.12));
	ROUGHNESS = 0.4;
	ALPHA = edge * mix(0.45, 0.9, smoothstep(0.35, 0.65, streak));
}
