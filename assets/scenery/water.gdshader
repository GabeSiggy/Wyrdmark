shader_type spatial;
// Shallow water: two sliding noise lookups for ripples, foam along the rim. No screen reads.
// Kept see-through (max_alpha) so the floor and any ground warning still show.
render_mode cull_back, depth_draw_never, specular_schlick_ggx, shadows_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.05, 0.16, 0.22);
uniform vec3 shallow : source_color = vec3(0.16, 0.42, 0.46);
uniform vec3 foam : source_color = vec3(0.8, 0.9, 0.9);
uniform float max_alpha = 0.62;
uniform float foam_amount = 1.0;
uniform float ripple = 1.0;
// Still pools can mute reflections independently from open sea.
uniform float sky_reflection : hint_range(0.0, 1.0) = 1.0;
// Half the size of the sheet, so the shader knows how far a point is from the rim.
uniform vec2 half_size = vec2(5.0);
// How far the rim dips, so water laps onto the ground instead of ending in a glass wall.
uniform float rim_drop = 0.0;
// Rounds the corners and makes the shoreline wander, so a pool is never a clean rectangle.
uniform float wander = 1.0;
// 0 where two sheets of sea meet: no foam and no fading at the rim.
uniform float shoreline = 1.0;
varying vec2 flat_pos;
varying vec2 local;
varying float rim;

void vertex() {
	vec2 d = half_size - abs(VERTEX.xz);
	rim = min(d.x, d.y);
	local = VERTEX.xz;
	flat_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += sin(TIME * 0.9 + flat_pos.x * 0.5 + flat_pos.y * 0.3) * 0.025 * ripple * smoothstep(0.0, 2.0, rim);
	VERTEX.y -= rim_drop * (1.0 - smoothstep(0.0, 1.3, rim));
}

// A small moving wave field: three layers of noise sliding over each other.
float waves(vec2 p) {
	float t = TIME;
	return textureLod(grain, p * 0.055 + t * vec2(0.013, 0.009), 1.0).r * 0.55
		+ textureLod(grain, p * vec2(0.13, 0.11) - t * vec2(0.011, 0.018), 0.5).g * 0.3
		+ textureLod(grain, p.yx * 0.31 + t * vec2(0.021, -0.016), 0.0).r * 0.15;
}

void fragment() {
	// Distance to a shoreline with round corners, pushed in and out by the noise.
	float corner = min(min(half_size.x, half_size.y) * 0.55, 3.0) * wander;
	vec2 q = abs(local) - half_size + corner;
	float shore = corner - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0);
	shore -= texture(grain, flat_pos * 0.045).g * 1.1 * wander + texture(grain, flat_pos * 0.31).r * 0.3 * wander;
	shore = mix(50.0, shore, shoreline);
	float away = -VERTEX.z;
	float e = 0.06 + away * 0.012;
	float h = waves(flat_pos);
	vec2 slope = vec2(h - waves(flat_pos + vec2(e, 0.0)), h - waves(flat_pos + vec2(0.0, e))) / e;
	slope *= 0.55 * ripple * mix(1.0, 0.18, smoothstep(6.0, 70.0, away));
	// A wave can't mirror what is under the water: turn mirror rays that point down back up to the
	// sky. Without this every wave got a bright outline where the mirrored horizon crossed it.
	vec3 to_point = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	vec3 ray = reflect(to_point, normalize(vec3(slope.x, 1.0, slope.y)));
	ray.y = sqrt(ray.y * ray.y + 0.012);
	vec3 n = normalize((VIEW_MATRIX * vec4(normalize(ray) - to_point, 0.0)).xyz);
	NORMAL = n;
	float depth = smoothstep(0.0, 4.5, shore);
	// Two thin sheets of foam wash in and out; bubbles eat holes in them.
	float breath = sin(TIME * 0.55 + flat_pos.x * 0.21 + flat_pos.y * 0.17) * 0.3;
	float bubbles = texture(grain, flat_pos * 0.9 + slope * 0.1).r * 0.6 + texture(grain, flat_pos * 2.3).g * 0.4;
	float wash = smoothstep(0.55, 0.0, abs(shore - 0.35 - breath)) * 0.8 + smoothstep(0.25, 0.0, abs(shore - 1.3 - breath * 1.6)) * 0.45;
	float caps = smoothstep(0.60, 0.72, h) * ripple * 0.35;
	float f = clamp(smoothstep(0.35, 0.75, wash * 0.75 + bubbles * 0.62 - 0.12) * step(0.0, shore) * min(wash * 2.0, 1.0) + caps * bubbles, 0.0, 1.0) * min(foam_amount, 1.0) * 0.75;
	// Looking down you see the bottom; looking across, the sky.
	float glance = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 4.0);
	vec3 body = mix(shallow * 0.55, deep, depth);
	ALBEDO = mix(body, foam * 0.75, f);
	ROUGHNESS = mix(mix(0.07, 0.3, smoothstep(5.0, 60.0, away)), 0.8, f);
	SPECULAR = 0.5 * sky_reflection;
	ALPHA = clamp(mix(max_alpha * mix(0.35, 1.0, depth), 0.9, max(f, glance * 0.6)), 0.0, 1.0) * smoothstep(0.0, 0.25, shore);
}
