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

void fragment() {
	vec2 a = texture(grain, flat_pos * 0.035 + TIME * vec2(0.012, 0.008)).rg;
	vec2 b = texture(grain, flat_pos * 0.075 - TIME * vec2(0.009, 0.014)).gr;
	// Distance to a shoreline with round corners, pushed in and out by the noise.
	float corner = min(min(half_size.x, half_size.y) * 0.55, 3.0) * wander;
	vec2 q = abs(local) - half_size + corner;
	float shore = corner - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0);
	shore -= texture(grain, flat_pos * 0.045).g * 1.1 * wander;
	shore = mix(50.0, shore, shoreline);
	vec2 slope = (a + b - 1.0) * 0.9 * ripple;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(slope.x, 1.0, slope.y)), 0.0)).xyz);
	float n = a.x * b.x;
	float line = smoothstep(0.1, 0.0, abs(shore - 0.45 - 0.3 * sin(TIME * 0.7 + a.y * 6.0)) - 0.08 * b.y);
	float flecks = smoothstep(0.42, 0.60, n) * 0.22;
	float f = clamp((line * step(0.02, shore) + flecks) * foam_amount, 0.0, 1.0);
	// Shallow at the edge, deep in the middle; ripples only shade it a little.
	float depth = smoothstep(0.0, 4.5, shore + (a.x - 0.5) * 2.0);
	vec3 body = mix(shallow * 1.25, deep, depth) * mix(0.8, 1.35, smoothstep(0.1, 0.5, n));
	// Thin bright lines where light gathers, only in the shallows.
	float bright = smoothstep(0.06, 0.0, abs(a.x - b.y)) * (1.0 - depth) * 0.35;
	ALBEDO = mix(body + shallow * bright, foam, f);
	ROUGHNESS = mix(0.12, 0.8, f);
	SPECULAR = 0.6;
	ALPHA = mix(max_alpha * mix(0.7, 1.0, depth), 0.85, f * 0.6) * smoothstep(0.0, 0.3, shore);
}
