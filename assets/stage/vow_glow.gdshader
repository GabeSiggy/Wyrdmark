shader_type spatial;
// Marks cut in stone that can be dark, lit, or flare up. `lit` is set by code.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.7, 0.35);
uniform float lit = 0.0;

void fragment() {
	float breath = 0.9 + 0.1 * sin(TIME * 1.7 + NODE_POSITION_WORLD.z);
	ALBEDO = mix(color, vec3(1.0), clamp(lit - 1.0, 0.0, 0.6)) * (0.06 + lit * 2.4) * breath;
}
