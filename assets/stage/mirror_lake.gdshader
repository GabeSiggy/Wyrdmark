shader_type spatial;
// A still black lake. `mirror` is the same world seen by a camera under the surface (VowLake), so
// the tree, the lights and the heroes really stand in the water. Without it the sky's colour does.
render_mode cull_back, specular_schlick_ggx, shadows_disabled;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform bool has_mirror = false;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.008, 0.016, 0.028);
uniform vec3 plain_sky : source_color = vec3(0.10, 0.17, 0.24);
// A ring that runs out over the water when a hero steps forward: where, and how far it has come.
uniform vec2 ring_at = vec2(0.0);
uniform float ring_far = 0.0;
uniform float ring_strength = 0.0;
uniform vec3 ring_color : source_color = vec3(1.0, 0.8, 0.5);
varying vec2 at;

float waves(vec2 p, float lod) {
	return textureLod(grain, p * 0.021 + TIME * vec2(0.0043, 0.0021), lod).r * 0.6
		+ textureLod(grain, p * vec2(0.075, 0.05) - TIME * vec2(0.0061, 0.0094), lod).g * 0.28
		+ textureLod(grain, p.yx * 0.19 + TIME * vec2(0.012, -0.009), lod).r * 0.12;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float away = -VERTEX.z;
	float e = 0.10 + away * 0.010;
	float lod = clamp(log2(away * 0.05), 0.0, 4.0);
	float h = waves(at, lod);
	vec2 slope = vec2(h - waves(at + vec2(e, 0.0), lod), h - waves(at + vec2(0.0, e), lod)) / e;
	float from = length(at - ring_at);
	float crest = exp(-pow((from - ring_far) / (0.5 + ring_far * 0.05), 2.0)) * ring_strength;
	slope += normalize(at - ring_at + 1e-4) * crest * 0.35 * sin((from - ring_far) * 5.0);
	float calm = mix(0.62, 0.22, smoothstep(10.0, 120.0, away));
	vec3 n = normalize(vec3(slope.x * 0.7 * calm, 1.0, slope.y * 0.7 * calm));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 seen = plain_sky;
	if (has_mirror) {
		// Ripples smear a mirror image up and down much more than sideways.
		vec2 push = vec2(n.x * 0.09, n.z * 0.26) * (0.5 + 2.0 / (1.0 + away * 0.05));
		vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
		float smear = 0.0035 + 0.010 * smoothstep(0.0, 60.0, away) * (0.4 + h);
		seen = vec3(0.0);
		for (int i = -2; i <= 2; i++) {
			vec2 q = uv + push + vec2(0.0, float(i) * smear);
			seen += texture(mirror, clamp(q, vec2(0.001), vec2(0.999))).rgb;
		}
		seen /= 5.0;
	}
	ALBEDO = deep;
	ROUGHNESS = 0.16;
	SPECULAR = 0.35;
	EMISSION = seen * mix(0.30, 0.86, glance) + ring_color * crest * 0.5;
}
