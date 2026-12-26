shader_type spatial;
// Grave light that drifts off a blade like cold smoke.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.12, 0.85, 0.62, 1.0);
uniform float energy = 0.5;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float a = texture(grain, vec2(at.z * 1.4 + at.x, at.y * 0.8 - TIME * 0.12)).r;
	float b = texture(grain, vec2(at.z * 3.1 - TIME * 0.06, at.y * 1.9 - TIME * 0.21)).g;
	float smoke = smoothstep(0.42, 0.85, a * 0.6 + b * 0.55);
	ALBEDO = tint.rgb * energy;
	ALPHA = smoke * 0.2;
}
