shader_type spatial;
// The door of light in the roots: bright and slow like the inside of a fire, soft at its edge.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.58, 0.22);
uniform float energy = 3.0;
uniform float soft = 0.25;

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	// A pointed arch.
	float wide = sqrt(max(1.0 - p.y * p.y, 0.0)) * 0.95;
	float inside = smoothstep(0.0, soft, wide - abs(p.x)) * smoothstep(0.0, 0.05, p.y);
	float mist = texture(grain, vec2(p.x * 0.3, p.y * 0.35 - TIME * 0.02)).r * 0.6 + texture(grain, vec2(p.x * 0.8 + 0.3, p.y * 0.7 - TIME * 0.05)).g * 0.4;
	ALBEDO = mix(color, vec3(1.0, 0.9, 0.72), inside * (1.0 - p.y * 0.6)) * energy * (0.55 + 0.9 * mist);
	ALPHA = inside;
}
