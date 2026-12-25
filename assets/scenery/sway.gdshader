shader_type spatial;
// Grass, leaves, sails and banners. The mesh colour's alpha says how far each point moves.
// Gusts are a noise picture carried along by the wind, so you can watch one cross a field.
render_mode cull_disabled, specular_disabled;
#include "res://assets/scenery/common.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float wind = 1.0;
// 1 for grass: dark roots, bright tips, and tips that catch the light as a gust passes.
uniform float grass = 0.0;
varying float gust;
varying float cloud;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gust = smoothstep(0.35, 0.75, textureLod(grain, drift(w.xz, 5.0, TIME) * 0.016, 0.0).r);
	cloud = smoothstep(0.42, 0.62, textureLod(grain, drift(w.xz, 2.2, TIME) * 0.007, 1.0).g);
	float shake = sin(TIME * 2.4 + w.x * 0.9 + w.z * 0.7) * 0.35 + sin(TIME * 4.1 + w.x * 2.1 - w.z * 1.3) * 0.15;
	float lean = gust * 1.15 + shake * (0.35 + gust);
	vec3 push = vec3(lean * 0.83, -abs(lean) * 0.18, lean * 0.55) * COLOR.a * wind * 0.4;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);
	float tip = clamp(COLOR.a * 1.4, 0.0, 1.0);
	c *= mix(1.0, mix(0.5, 1.3, tip) * (1.0 + gust * tip * 0.35), grass);
	ALBEDO = c * (1.0 - 0.42 * cloud * scenery_clouds);
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = ALBEDO * 0.4;
}
