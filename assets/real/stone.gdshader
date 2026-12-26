shader_type spatial;
// Scanned stone. Water settles in the low places of floors, dirt in the joints and moss on ledges.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D low : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float gray = 0.5;
uniform float bump = 1.2;
uniform float wet = 0.0;
uniform float tile = 1.0;
uniform float damp = 0.4;
varying vec3 world_pos;
varying vec3 world_n;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 at = UV * tile;
	vec3 c = texture(picture, at).rgb;
	vec3 o = texture(orm, at).rgb;
	float h = texture(low, at).r;
	vec2 wide = world_pos.xz * 0.11 + world_pos.y * vec2(0.07, 0.13);
	float slow = texture(low, wide).r;
	float mid = texture(low, wide * 3.7 + 0.4).r;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), gray) * tint.rgb;
	c *= mix(0.65, 1.3, slow) * mix(0.85, 1.15, mid);
	// Damp climbs the walls from the floor and runs down from above.
	float drip = smoothstep(0.35, 0.8, texture(low, vec2((world_pos.x + world_pos.z) * 0.45, world_pos.y * 0.05)).r);
	float moist = damp * max(1.0 - smoothstep(0.0, 1.5 + slow, world_pos.y), drip * 0.8) * (1.0 - step(0.8, world_n.y));
	c *= 1.0 - 0.45 * moist;
	c = mix(c, c * vec3(0.72, 1.0, 0.66), smoothstep(0.4, 0.9, moist * (0.6 + mid)) * 0.6);
	float r = mix(o.g, 0.34, moist * 0.75);
	vec3 n = texture(bumps, at).rgb;
	float pool = wet * smoothstep(0.62, 0.40, h * 0.62 + slow * 0.50 - 0.02);
	float film = wet * 0.75;
	c *= 1.0 - 0.4 * max(film * 0.7, pool);
	r = mix(mix(r, 0.42, film), 0.05, pool);
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = 0.0;
	SPECULAR = mix(0.4, 0.5, pool);
	AO = o.r;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump * (1.0 - 0.95 * pool) * (1.0 - 0.25 * film);
}
