shader_type spatial;
// Grass, leaves, sails and banners. The mesh colour's alpha says how far each point moves.
// Gusts are a noise picture carried along by the wind, so you can watch one cross a field.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://assets/scenery/common.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// Woven linen, read by the mesh's own metres (UV).
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 average = vec3(0.4);
uniform float metres = 0.3;
uniform float wind = 1.0;
varying vec3 spot;
varying float gust;
varying float cloud;

void vertex() {
	spot = VERTEX;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gust = smoothstep(0.35, 0.75, textureLod(grain, drift(w.xz, 5.0, TIME) * 0.016, 0.0).r);
	cloud = smoothstep(0.42, 0.62, textureLod(grain, drift(w.xz, 2.2, scenery_time) * 0.007, 1.0).g);
	float shake = sin(TIME * 2.4 + w.x * 0.9 + w.z * 0.7) * 0.35 + sin(TIME * 4.1 + w.x * 2.1 - w.z * 1.3) * 0.15;
	float lean = gust * 1.15 + shake * (0.35 + gust);
	vec3 push = vec3(lean * 0.83, -abs(lean) * 0.18, lean * 0.55) * COLOR.a * wind * 0.4;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	if (UV2.x != 0.0) {
		vec2 at = (spot.xy + spot.zz * vec2(0.7, 0.0)) / metres;
		float weave = dot(texture(picture, at).rgb, vec3(0.33)) / dot(average, vec3(0.33));
		// Old cloth: faded in patches, dirty toward the hem.
		float old = texture(grain, spot.xy * 0.23 + spot.z * 0.1).g;
		c *= mix(0.55, 1.15, weave * 0.6 + old * 0.4) * mix(0.8, 1.1, old);
		// Folds hang down the cloth.
		float fold = sin(spot.x * 9.0 + spot.z * 9.0 + sin(spot.y * 1.3) * 1.5) * 0.35;
		vec2 n = texture(bumps, at).rg * 2.0 - 1.0;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(n.x + fold * 0.8, n.y, fold * 0.3, 0.0)).xyz * 0.5);
	}
	ALBEDO = c * (1.0 - 0.42 * cloud * scenery_clouds);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.45;
}
