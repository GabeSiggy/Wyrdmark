shader_type spatial;
// Northern lights: a tall curtain with moving streaks.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 low : source_color = vec3(0.2, 0.95, 0.6);
uniform vec3 high : source_color = vec3(0.35, 0.3, 0.9);
uniform float strength = 0.5;

void fragment() {
	float streak = texture(grain, vec2(UV.x * 2.0 + TIME * 0.004, TIME * 0.006)).r;
	float fine = texture(grain, vec2(UV.x * 9.0 - TIME * 0.007, 0.3)).r;
	// Edge samples can interpolate just outside the ribbon. Keep pow's base nonnegative.
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float body = smoothstep(0.0, 0.12, h) * pow(1.0 - h, 1.6);
	float ends = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = mix(low, high, h) * body * ends * smoothstep(0.35, 0.75, streak) * (0.5 + fine) * strength;
}
