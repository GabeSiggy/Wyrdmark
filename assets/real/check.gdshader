shader_type spatial;
// Checked wool: the pattern is woven here, so its lines stay sharp however coarse the cloth is. UV is in
// metres around the shoulders and down. The model's colour is white where clean and dark where dirty.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 average = vec3(0.19, 0.18, 0.16);
uniform vec4 ground : source_color = vec4(0.52, 0.47, 0.39, 1.0);
uniform vec4 band : source_color = vec4(0.22, 0.27, 0.19, 1.0);
uniform vec4 thread : source_color = vec4(0.50, 0.13, 0.12, 1.0);
uniform float every = 0.085;

// How much of a stripe covers this spot, softened by how far apart the pixels are.
float stripe(float x, float from, float to, float soft) {
	return smoothstep(from - soft, from + soft, x) * (1.0 - smoothstep(to - soft, to + soft, x));
}

void fragment() {
	vec3 scan = texture(picture, UV * 5.0).rgb / average;
	// Wool never lies quite straight.
	vec2 at = UV + 0.0016 * vec2(sin(UV.y * 61.0), sin(UV.x * 47.0));
	vec2 t = fract(at / every);
	vec2 soft = fwidth(at / every) * 0.7 + 0.012;
	vec2 b = vec2(stripe(t.x, 0.08, 0.40, soft.x), stripe(t.y, 0.08, 0.40, soft.y));
	vec2 r = vec2(stripe(t.x, 0.66, 0.74, soft.x), stripe(t.y, 0.66, 0.74, soft.y));
	// Threads that run down and threads that run across take turns on top, as in a real twill.
	vec3 c = mix(ground.rgb, band.rgb, (b.x + b.y) * 0.5);
	c = mix(c, thread.rgb, max(r.x, r.y) * 0.62);
	float open = clamp(UV2.x, 0.0, 1.0);
	ALBEDO = c * COLOR.rgb * mix(vec3(1.0), scan, 0.6) * mix(0.45, 1.0, open);
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
	AO = mix(0.25, 1.0, open);
	AO_LIGHT_AFFECT = 0.55;
	NORMAL_MAP = texture(bumps, UV * 5.0).rgb;
	NORMAL_MAP_DEPTH = 1.3;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
