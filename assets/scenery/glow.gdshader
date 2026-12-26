shader_type spatial;
// Runes, lanterns and flames. The mesh colour's alpha makes a point flicker (flames).
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://assets/scenery/common.gdshaderinc"

uniform float energy = 1.8;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = scenery_time * 7.0 + w.x * 3.0 + w.z * 5.0;
	VERTEX += vec3(sin(t), sin(t * 1.7) * 0.8, cos(t * 1.3)) * COLOR.a * 0.09;
}

void fragment() {
	ALBEDO = to_linear(COLOR.rgb) * energy;
}
