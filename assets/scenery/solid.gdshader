shader_type spatial;
// Scenery stone, wood and earth: colour comes from the mesh, one noise lookup breaks it up.
render_mode cull_back, specular_schlick_ggx;
#include "res://assets/scenery/common.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// 0 = dry, 1 = rain-wet: flat tops turn darker and shiny.
uniform float wet : hint_range(0.0, 1.0) = 0.0;
varying vec3 world_pos;
varying float up;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

void fragment() {
	float n = texture(grain, world_pos.xz * 0.13 + world_pos.y * vec2(0.11, 0.17)).r;
	float flat_top = smoothstep(0.7, 1.0, up) * wet;
	ALBEDO = to_linear(COLOR.rgb) * mix(0.74, 1.26, n) * (1.0 - 0.3 * flat_top);
	ROUGHNESS = mix(0.92, mix(0.25, 0.7, n), flat_top);
	SPECULAR = mix(0.2, 0.5, flat_top);
}
