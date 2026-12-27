shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// One drawing for every zone on the ground (combat look spec CL1, CL3, CL13).
// The mesh is a flat square; everything here is measured in metres from its middle, -Z ahead.

uniform int shape = 0; // AbilityZone.Shape: circle, cone, line, wall
uniform int mode = 0; // 0 live, 1 aiming, 2 cracked ground
uniform float reach = 5.0;
uniform float half_angle = 0.8; // radians
uniform float half_width = 1.0;
uniform float edge_width = 0.07;
uniform float sign_size = 0.6;
uniform float sign_spacing = 3.2;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform sampler2D sign_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D art_tex : filter_linear_mipmap, repeat_disable;
uniform bool has_art = false;

varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 v) {
	return vec2(hash(v), hash(v + 19.7));
}

// Distance to the nearest crack: the border between two uneven cells.
float cracks(vec2 q) {
	vec2 cell = floor(q);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = distance(q, c + 0.15 + 0.7 * hash2(c + seed));
			if (d < a) {
				b = a;
				a = d;
			} else if (d < b) {
				b = d;
			}
		}
	}
	return b - a;
}

float segment(vec2 q, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return distance(q, a + ab * clamp(dot(q - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0));
}

float box(vec2 q, vec2 half_size) {
	vec2 d = abs(q) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Below zero inside the zone, zero exactly on its edge.
float zone(vec2 q) {
	if (shape == 1) {
		float ang = abs(atan(q.x, -q.y));
		vec2 corner = vec2(sin(half_angle), -cos(half_angle)) * reach;
		float side = segment(vec2(abs(q.x), q.y), vec2(0.0), corner);
		float rim = length(q) - reach;
		if (ang <= half_angle) {
			return rim > 0.0 ? rim : max(rim, -side);
		}
		return side;
	}
	if (shape == 2) {
		return box(q + vec2(0.0, reach * 0.5), vec2(half_width, reach * 0.5));
	}
	if (shape == 3) {
		return box(q, vec2(reach, half_width));
	}
	return length(q) - reach;
}

float sign_at(vec2 uv) {
	vec2 inside = step(abs(uv - 0.5), vec2(0.5));
	return texture(sign_tex, uv).a * inside.x * inside.y;
}

// Signs stand along the edge with their points toward the middle.
float signs(vec2 q) {
	float size = min(sign_size, reach * 0.3);
	if (shape <= 1) {
		float ring = reach - size * 0.95;
		float span = shape == 0 ? TAU : half_angle * 2.0;
		float n = max(shape == 0 ? 6.0 : 2.0, floor(span * ring / sign_spacing));
		float slice = span / n;
		float ang = atan(q.x, -q.y) + (shape == 0 ? 0.0 : half_angle);
		if (shape == 1 && (ang < 0.0 || ang > span)) {
			return 0.0;
		}
		float off = mod(ang, slice) - slice * 0.5;
		float len = length(q);
		vec2 local = vec2(sin(off) * len, cos(off) * len - ring);
		return sign_at(vec2(local.x, local.y) / size + 0.5);
	}
	if (shape == 2) {
		// Along a shot they point the way it flies.
		float s = min(size, half_width * 1.5);
		float along = -q.y;
		float n = max(1.0, floor(reach / (sign_spacing * 1.4)));
		float slot = reach / n;
		float off = mod(along, slot) - slot * 0.5;
		if (along < 0.0 || along > reach) {
			return 0.0;
		}
		return sign_at(vec2(q.x, -off) / s + 0.5);
	}
	float n = max(2.0, floor(reach * 2.0 / sign_spacing));
	float slot = reach * 2.0 / n;
	float off = mod(q.x + reach, slot) - slot * 0.5;
	float s = min(size, 0.9);
	return sign_at(vec2(off, q.y) / s + 0.5);
}

void fragment() {
	float d = zone(p);
	float soft = max(fwidth(d), 0.004);
	float inside = 1.0 - smoothstep(-soft, soft, d);
	vec3 color = tint;
	float a = 0.0;
	if (mode == 2) {
		// Dark cracks with a pale lip, thickest near the rim so the size is easy to read.
		// Bent out of straight lines, and closed up here and there, so it reads as broken earth and not as tiles.
		vec2 bent = p + 0.22 * vec2(sin(p.y * 2.3 + sin(p.x * 3.1)), sin(p.x * 2.7 + sin(p.y * 2.9)));
		float open_big = 0.35 + 0.65 * smoothstep(-0.5, 0.6, sin(p.x * 0.9 + seed) + sin(p.y * 1.1 + p.x * 0.4));
		float open_small = smoothstep(0.1, 0.9, sin(p.x * 1.7 + 2.0) * sin(p.y * 1.5 + seed) + 0.35);
		float big = cracks(bent * 0.62) / open_big;
		float small = cracks(bent * 1.9 + 7.0) * 1.5 / max(open_small, 0.01);
		float c = min(big, small);
		float line = 1.0 - smoothstep(0.015, 0.07, c);
		float lip = (1.0 - smoothstep(0.05, 0.14, c)) - line;
		float rim = smoothstep(-1.3, -0.05, d);
		float dust = 0.16 + 0.42 * rim;
		a = max(line * 0.95, max(lip * 0.45, dust)) * inside;
		color = mix(tint, vec3(0.03, 0.025, 0.02), line);
		color = mix(color, tint * 1.5, clamp(lip, 0.0, 1.0));
	} else if (has_art) {
		vec4 art = texture(art_tex, p / (reach * 2.0) + 0.5);
		a = art.a;
		color = tint * art.rgb;
	} else {
		float w = mode == 1 ? edge_width * 1.4 : edge_width;
		float line = (1.0 - smoothstep(w, w + soft * 1.5, abs(d + w))) * inside;
		// A second hair line inside: with the signs it says "yours", never "danger".
		float hair = (1.0 - smoothstep(0.018, 0.018 + soft * 1.5, abs(d + w * 2.0 + 0.1))) * inside;
		float wash = smoothstep(-min(1.5, reach * 0.35), 0.0, d) * inside;
		float s = signs(p) * inside;
		float breath = 0.85 + 0.15 * sin(TIME * 2.4);
		a = max(line, hair * 0.5);
		a = max(a, s * (mode == 1 ? 0.95 : 0.8 * breath));
		a = max(a, wash * wash * (mode == 1 ? 0.34 : 0.26));
		if (mode == 1) {
			// While you aim, a soft pulse runs from the middle to the edge.
			float t = fract(TIME * 0.9);
			float from = length(p) / max(reach, 0.1);
			a = max(a, inside * 0.2 * smoothstep(0.16, 0.0, abs(from - t)) * (1.0 - t));
			a = max(a, inside * 0.07);
		}
		color = mix(tint, vec3(1.0), 0.25 * max(line, s));
	}
	ALBEDO = color;
	ALPHA = a * strength;
}
