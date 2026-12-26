// Shared by everything that wears a photo scan: stone, wood, land, walls and scanned props.
#include "res://assets/scenery/common.gdshaderinc"

float luma(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

// Dyes a scan. `average` is the scan's mean colour, `want` the colour asked for in code.
// `gray` takes the scan's own colour out first; `amount` 1 lands exactly on `want`.
vec3 dye(vec3 c, vec3 average, vec3 want, float gray, float amount) {
	c = mix(c, vec3(luma(c)), gray);
	average = mix(average, vec3(luma(average)), gray);
	return c / max(average, vec3(0.004)) * mix(average, want, amount);
}

// Slow changes over many metres, so a repeating picture never shows. x is broad, y is finer.
vec2 slow_noise(sampler2D grain, vec3 p) {
	vec2 at = p.xz + p.y * vec2(0.63, 0.41);
	return smoothstep(vec2(0.25), vec2(0.75), vec2(texture(grain, at * 0.017).r, texture(grain, at * 0.071 + 0.4).g));
}

// Rain, damp and moss. `low` is the scan's height here (0 = deep), `up` is 1 on floors, 0 on walls.
void weather(inout vec3 c, inout float rough, inout float bump, sampler2D grain, vec3 p, float up, float low, vec2 slow, float wet, float damp, float moss, float foot) {
	float wall = 1.0 - smoothstep(0.5, 0.85, up);
	// Damp climbs up from the floor and runs down in streaks.
	float drip = smoothstep(0.45, 0.72, texture(grain, vec2((p.x + p.z) * 0.21, p.y * 0.021)).r);
	float moist = damp * max(1.0 - smoothstep(0.0, 1.4 + slow.x, p.y - foot), drip * 0.7) * wall;
	c *= 1.0 - 0.42 * moist;
	rough = mix(rough, 0.36, moist * 0.7);
	// Moss likes ledges, joints and damp feet.
	float green = moss * smoothstep(0.35, 0.75, up * 0.42 + moist * 0.45 + (1.0 - low) * 0.32 + (slow.y - 0.5) * 0.7);
	c = mix(c, vec3(0.055, 0.075, 0.018) * (0.5 + 1.3 * low), green * 0.85);
	rough = mix(rough, 0.95, green);
	// Water settles in the low places of flat ground; the rest gets a wet film.
	float flat_top = smoothstep(0.75, 0.97, up);
	float pool = wet * flat_top * smoothstep(0.60, 0.40, low * 0.55 + slow.x * 0.5);
	float film = wet * mix(0.35, 0.8, flat_top) * (1.0 - green * 0.6);
	c *= 1.0 - 0.45 * max(film * 0.75, pool);
	rough = mix(mix(rough, rough * 0.5 + 0.1, film), 0.04, pool);
	bump *= (1.0 - 0.95 * pool) * (1.0 - 0.25 * film);
}
