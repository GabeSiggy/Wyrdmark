// One major fault per wall, in metres. The fold gives angular breaks at three scales.
float fold_rock(float t) {
	return abs(fract(t) - 0.5) - 0.25;
}

float fault_offset(float t) {
	return 3.4 * fold_rock(t * 0.24) + 1.2 * fold_rock(t * 0.61 + 0.2)
		+ 0.45 * fold_rock(t * 1.57) + 0.18 * fold_rock(t * 3.7);
}

void sluice_surface(vec3 p, vec4 fault, vec2 slow, float relief_height, sampler2D grain_map,
		inout vec3 c, inout float roughness, out vec3 glow) {
	float u = abs(p.z) > 17.4 ? p.x : p.z;
	float t = fault.y - p.y;
	float x = u - fault.x - fault.z * t + 0.14 * (relief_height - 0.5);
	float seam = x - fault_offset(t);
	float width = clamp(1.0 - t / fault.w, 0.0, 1.0);
	float d = abs(seam) / max(width, 0.001);
	// Branches share their first point with the trunk and taper to nothing.
	for (int i = 0; i < 4; ++i) {
		float start = 1.1 + float(i) * 2.35;
		float span = (t - start) * (i == 1 ? -1.0 : 1.0);
		float branch = x - fault_offset(start) - span * (i % 2 == 0 ? 1.12 : -0.84)
			- 0.52 * (fault_offset(span * 1.5) - fault_offset(0.0));
		if (span > 0.0 && span < 3.8) {
			d = min(d, abs(branch) / (0.48 - 0.125 * span));
		}
	}
	d *= 0.64;
	float live = smoothstep(0.0, 0.6, t) * smoothstep(0.0, 0.1, width);
	float wet_edge = p.y - 1.55 + 0.45 * slow.y + 0.19 * relief_height;
	float streak = texture(grain_map, vec2(u * 0.12, p.y * 0.008)).r;
	float drain = (1.0 - smoothstep(1.8, 3.3, abs(abs(p.x) - 12.0)))
		* (1.0 - smoothstep(6.8, 9.0, p.y)) * step(p.z, -17.4);
	float soak = max(1.0 - smoothstep(-0.2, 0.15, wet_edge),
		smoothstep(0.32, 0.72, streak) * max(drain, 0.75 * slow.x));
	c *= mix(vec3(1.0), vec3(0.23, 0.48, 0.39), soak);
	c += vec3(0.09, 0.10, 0.073) * (1.0 - smoothstep(0.02, 0.14, abs(wet_edge))) * streak;
	roughness = mix(roughness, 0.21, soak);
	c *= 1.0 + live * (0.55 * (1.0 - smoothstep(0.20, 0.36, d))
		- 1.53 * (1.0 - smoothstep(0.12, 0.21, d)));
	glow = vec3(0.014, 0.29, 0.21) * live * (0.36 + 0.64 * slow.y)
		* ((1.0 - smoothstep(0.02, 0.068, d)) + 0.14 * (1.0 - smoothstep(0.01, 0.48, d)));
}
