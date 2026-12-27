shader_type spatial;
// A scanned prop: barrel, boulder, chest. `colour` dyes it, so grey sea-rock and brown bog-rock
// can share one scan.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://assets/scenery/scan.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 average = vec3(0.2);
uniform float gray = 0.0;
uniform float moss = 0.0;
uniform float damp = 0.0;
uniform float wet = 0.0;
// 1 for leaves: light shines through them.
uniform float leafy = 0.0;
// The dye; alpha is how strongly it takes.
instance uniform vec4 colour = vec4(1.0, 1.0, 1.0, 0.0);
varying vec3 world_pos;
varying float up;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec2 slow = slow_noise(grain, world_pos);
	c = dye(c, average, to_linear(colour.rgb), gray * step(0.001, colour.a), colour.a);
	c *= mix(0.82, 1.18, slow.x);
	float rough = o.g;
	float depth = 1.0;
	float floor_y = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
	weather(c, rough, depth, grain, world_pos, up, 0.9, slow, wet * 0.8, damp, moss, floor_y);
	float cloud = smoothstep(0.42, 0.62, texture(grain, drift(world_pos.xz, 2.2, scenery_time) * 0.007).g);
	c *= 1.0 - 0.42 * cloud * scenery_clouds;
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = o.b;
	SPECULAR = 0.45;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.3;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = depth;
	BACKLIGHT = c * 0.5 * leafy;
}
