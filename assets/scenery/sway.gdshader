shader_type spatial;
// Grass, leaves, sails and banners. The mesh colour's alpha says how far each point moves.
render_mode cull_disabled, specular_disabled;
#include "res://assets/scenery/common.gdshaderinc"

uniform float wind = 1.0;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.22) * 0.6 + sin(TIME * 2.9 + w.x * 1.1 - w.z * 0.7) * 0.25;
	vec3 push = vec3(gust, -abs(gust) * 0.15, gust * 0.55) * COLOR.a * wind * 0.4;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	ALBEDO = to_linear(COLOR.rgb);
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = ALBEDO * 0.35;
}
