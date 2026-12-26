shader_type spatial;
// The swirling light inside a portal arch.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.4, 0.8, 1.0);
uniform float strength = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float n = texture(grain, vec2(a * 2.0 + r * 0.9 - TIME * 0.05, r * 0.45 - TIME * 0.09)).r;
	float arms = smoothstep(0.42, 0.72, n);
	float rim = smoothstep(0.55, 1.0, r);
	ALBEDO = color * (0.35 + arms * 1.5 + rim * 1.2) * strength;
	ALPHA = (0.35 + 0.5 * arms + 0.4 * rim) * smoothstep(1.0, 0.94, r);
}
