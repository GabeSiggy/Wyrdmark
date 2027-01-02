shader_type spatial;
// A small light far away: a dot that faces you, never thinner than a pixel or two, and breathes.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.66, 0.28);
uniform float size = 0.55;
uniform float energy = 2.2;
varying float pulse;

void vertex() {
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = INSTANCE_CUSTOM.x;
	centre += vec3(sin(TIME * 0.6 + s * 50.0), 0.0, cos(TIME * 0.5 + s * 30.0)) * 0.25;
	vec4 v = VIEW_MATRIX * vec4(centre, 1.0);
	float away = -v.z;
	v.xy += VERTEX.xy * 2.0 * max(size * (0.6 + 0.9 * INSTANCE_CUSTOM.y), away * 0.0042);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = (inverse(VIEW_MATRIX) * v).xyz;
	pulse = 0.72 + 0.28 * sin(TIME * (0.7 + s) + s * 90.0);
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.85), pow(d, 5.0)) * energy;
	ALPHA = (pow(d, 2.5) * 0.35 + pow(d, 9.0)) * pulse;
}
