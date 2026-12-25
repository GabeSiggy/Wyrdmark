shader_type spatial;
// Scenery stone, wood and earth. The colour comes from the mesh; three looks at one small noise
// picture add slow colour drifts, grain and relief, and worn edges on anything built of blocks.
render_mode cull_back, specular_schlick_ggx;
#include "res://assets/scenery/common.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// 0 = dry, 1 = rain-wet: flat tops turn darker and shiny.
uniform float wet : hint_range(0.0, 1.0) = 0.0;
varying vec3 world_pos;
varying float up;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	// Walls look at the noise from the side, floors from above.
	vec2 side_on = vec2(world_pos.x + world_pos.z, world_pos.y);
	vec2 at = mix(side_on, world_pos.xz, step(0.6, abs(up)));
	float n = texture(grain, at * 0.13).r;
	float fine = texture(grain, at * 0.61 + 0.3).g;
	vec2 slow = texture(grain, world_pos.xz * 0.011 + world_pos.y * 0.01).rg;

	vec3 c = to_linear(COLOR.rgb);
	float near = 1.0 - smoothstep(25.0, 90.0, -VERTEX.z);
	c *= mix(1.0, mix(0.8, 1.2, n) * mix(0.93, 1.07, fine), near);
	// A slow drift from warm to cool hides that the pattern repeats.
	c *= mix(vec3(1.12, 1.02, 0.88), vec3(0.92, 1.0, 1.1), smoothstep(0.3, 0.7, slow.x));

	// Worn, lighter edges, ragged where the noise is high.
	float worn = 0.0;
	if (UV2.x > 0.12 && UV2.y > 0.12) {
		vec2 d = min(UV, UV2 - UV);
		float wide = min(0.07, min(UV2.x, UV2.y) * 0.16) * mix(0.35, 1.7, fine);
		worn = 1.0 - smoothstep(wide * 0.35, wide, min(d.x, d.y));
		worn *= 1.0 - smoothstep(18.0, 40.0, -VERTEX.z);
	}
	c *= 1.0 + worn * 0.5;

	// Relief: the noise read as height, sloped with screen derivatives (no extra textures).
	float height = (n * 0.035 + fine * 0.008 - worn * 0.01) * (1.0 - smoothstep(8.0, 30.0, -VERTEX.z));
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 slope = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	NORMAL = normalize(abs(det) * NORMAL - slope);

	float cloud = smoothstep(0.42, 0.62, texture(grain, drift(world_pos.xz, 2.2, TIME) * 0.007).g);
	c *= 1.0 - 0.42 * cloud * scenery_clouds;

	float flat_top = smoothstep(0.7, 1.0, up) * wet;
	ALBEDO = c * (1.0 - 0.3 * flat_top);
	ROUGHNESS = mix(0.92 - worn * 0.2, mix(0.22, 0.7, n), flat_top);
	SPECULAR = mix(0.25, 0.5, flat_top);
}
