shader_type spatial;
// Living skin: painted pores and wrinkles (tools/blender/npc_skin.py) and light that travels a little way
// under the surface. The normal picture holds the roughness in its blue channel.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float bump = 1.0;
// The pictures are painted bright, real skin gives back about half of the light.
uniform float light = 0.62;

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	vec3 n = texture(bumps, UV).rgb;
	float open = UV2.x;
	// Hollows glow red instead of going grey.
	ALBEDO = c * light * mix(vec3(0.62, 0.40, 0.34), vec3(1.0), smoothstep(0.15, 0.8, open));
	ROUGHNESS = n.b;
	SPECULAR = 0.42;
	SSS_STRENGTH = 0.32;
	NORMAL_MAP = vec3(n.rg, 1.0);
	NORMAL_MAP_DEPTH = bump;
	AO = mix(0.35, 1.0, smoothstep(0.0, 0.9, open));
	AO_LIGHT_AFFECT = 0.35;
	RIM = 0.12;
	RIM_TINT = 0.5;
}
