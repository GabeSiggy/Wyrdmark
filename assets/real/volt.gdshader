shader_type spatial;
// Lightning under the skin: thin, crawling veins and a bright rim, laid over the glowing limb.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.0015;
}
void fragment() {
	float jump = floor(TIME * 14.0) * 0.37;
	vec2 uv = vec2(at.x + at.z * 0.7, at.y) * 2.2;
	float a = texture(grain, uv + vec2(jump, -TIME * 0.35)).r;
	float b = texture(grain, uv * 1.9 + vec2(-TIME * 0.2, jump)).g;
	float vein = pow(1.0 - abs(a + b - 1.0) * 1.6, 14.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = vec3(0.25, 0.6, 1.0) * rim * 1.1 + vec3(0.65, 0.88, 1.0) * clamp(vein, 0.0, 1.0) * 3.5;
}
