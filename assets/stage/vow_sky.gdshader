shader_type sky;
// The night over the title and character screens: a huge moon, clouds it shines through, northern
// lights and stars. It moves with `scenery_time`, not TIME, so Godot works out its light only once.
global uniform float scenery_time;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.02, 0.035, 0.09);
uniform vec3 middle : source_color = vec3(0.05, 0.10, 0.19);
uniform vec3 horizon : source_color = vec3(0.16, 0.26, 0.34);
uniform vec3 moon_color : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 moon_way = vec3(0.1, 0.22, -0.97);
uniform float moon_size = 0.085;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.52;
uniform vec3 aurora_low : source_color = vec3(0.1, 0.9, 0.6);
uniform vec3 aurora_high : source_color = vec3(0.3, 0.25, 0.9);
uniform float aurora = 0.7;
// Lightning inside the clouds: where, and how bright right now.
uniform vec3 flash_way = vec3(0.0, 0.3, -1.0);
uniform float flash = 0.0;

float cloud(vec2 p, float t) {
	vec2 w = vec2(textureLod(grain, p * 0.045 + t * 0.0006, 0.0).g, textureLod(grain, p * 0.045 + 0.47 - t * 0.0005, 0.0).g) - 0.5;
	p += w * 1.15;
	float n = textureLod(grain, p * 0.071 + t * vec2(0.0011, 0.0004), 0.0).r * 0.52;
	n += textureLod(grain, p * 0.17 + t * vec2(0.0019, 0.0003) + 0.3, 0.0).r * 0.27;
	n += textureLod(grain, p * 0.41 + t * vec2(0.0031, -0.0006) + 0.6, 0.0).r * 0.14;
	n += textureLod(grain, p * 0.97 - t * vec2(0.0040, 0.0011), 0.0).r * 0.07;
	return n;
}

vec3 stars(vec3 way, float t) {
	// A grid of cells on a cube's faces; some cells hold a star.
	vec3 a = abs(way);
	vec2 uv = a.z > a.x && a.z > a.y ? way.xy / a.z : (a.x > a.y ? way.zy / a.x : way.xz / a.y);
	vec3 c = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 g = uv * (k == 0 ? 62.0 : 128.0);
		vec2 id = floor(g);
		vec3 h = fract(sin(vec3(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)), dot(id, vec2(419.2, 371.9))) + float(k) * 7.0) * 43758.5);
		float d = length(fract(g) - 0.25 - h.xy * 0.5);
		float lit = step(k == 0 ? 0.80 : 0.72, h.z) * smoothstep(k == 0 ? 0.11 : 0.15, 0.0, d);
		lit *= 0.55 + 0.45 * sin(t * (1.0 + h.x * 2.5) + h.y * 40.0);
		c += mix(vec3(0.7, 0.82, 1.0), vec3(1.0, 0.86, 0.7), h.x) * lit * (k == 0 ? 2.2 : 0.8);
	}
	return c;
}

void sky() {
	float t = scenery_time;
	float h = EYEDIR.y;
	vec3 moon = normalize(moon_way);
	float near = max(dot(EYEDIR, moon), 0.0);
	vec3 c = mix(horizon, middle, smoothstep(-0.02, 0.24, h));
	c = mix(c, top, smoothstep(0.18, 0.8, h));
	c += moon_color * (pow(near, 9.0) * 0.07 + pow(near, 70.0) * 0.20);

	// Northern lights: thin curtains, added up along the way through them.
	if (aurora > 0.0 && h > 0.03) {
		vec3 glow = vec3(0.0);
		for (int i = 0; i < 18; i++) {
			float up = float(i) / 18.0;
			vec2 p = EYEDIR.xz / (h + 0.16) * (1.0 + up * 0.42);
			float bend = textureLod(grain, vec2(p.x * 0.045 + t * 0.0009, 0.21), 0.0).r * 1.7 + textureLod(grain, vec2(p.x * 0.16 - t * 0.0016, 0.63), 0.0).g * 0.34;
			float line = abs(fract(p.y * 0.30 + bend) - 0.5);
			float sheet = exp(-line * 26.0) * smoothstep(0.36, 0.62, textureLod(grain, p * 0.028 + 0.11 + t * 0.0006, 0.0).g);
			sheet *= 0.12 + 1.5 * smoothstep(0.32, 0.72, textureLod(grain, vec2(p.x * 1.15, t * 0.005), 0.0).r) * textureLod(grain, vec2(p.x * 0.31, 0.4 - t * 0.003), 0.0).g;
			glow += mix(aurora_low, aurora_high, smoothstep(0.1, 0.85, up)) * sheet * exp(-up * 2.1);
		}
		c += mix(vec3(dot(glow, vec3(0.3, 0.6, 0.1))), glow, 0.8) * 0.24 * aurora * smoothstep(0.03, 0.24, h) * smoothstep(1.0, 0.55, near * near * near);
	}

	vec3 far = stars(EYEDIR, t) * smoothstep(0.02, 0.25, h) * (1.0 - smoothstep(0.9, 0.99, near));

	// The moon, with its seas.
	float edge = length(EYEDIR - moon * dot(EYEDIR, moon));
	float disc = dot(EYEDIR, moon) > 0.0 ? smoothstep(moon_size, moon_size * 0.975, edge) : 0.0;
	vec3 side = normalize(cross(moon, vec3(0.0, 1.0, 0.0)));
	vec2 face = vec2(dot(EYEDIR, side), dot(EYEDIR, cross(side, moon))) / moon_size;
	float ball = sqrt(max(1.0 - dot(face, face), 0.0));
	vec2 m = face / (0.75 + 0.5 * ball);
	float seas = smoothstep(0.42, 0.62, textureLod(grain, m * 0.17 + 0.13, 0.0).r * 0.7 + textureLod(grain, m * 0.52 + 0.4, 0.0).g * 0.3);
	float pits = textureLod(grain, m * 1.6, 0.0).r * 0.6 + textureLod(grain, m * 3.9 + 0.2, 0.0).r * 0.4;
	vec3 stone = moon_color * mix(1.0, 0.56, seas) * (0.72 + 0.5 * pits) * (0.55 + 0.45 * ball);
	c = mix(c + far, stone * 2.3, disc);

	// Clouds. The side that faces the moon is bright, thin edges near it even more.
	if (h > -0.02) {
		vec2 p = EYEDIR.xz / (max(h, 0.0) + 0.13);
		vec2 to_moon = moon.xz / (moon.y + 0.13) - p;
		float n = cloud(p, t);
		float beyond = cloud(p + normalize(to_moon) * 0.34, t);
		// Few clouds right before the moon, so its face stays in sight.
		float low = 1.0 - cloud_cover * (1.0 - 0.34 * pow(near, 60.0));
		float thick = smoothstep(low, low + 0.20, n);
		float shade = smoothstep(-0.07, 0.10, n - beyond);
		vec3 dark = mix(vec3(0.018, 0.028, 0.055), horizon * 0.42, smoothstep(0.35, 0.0, h));
		vec3 lit = moon_color * (0.05 + 0.30 * pow(near, 6.0) + 0.55 * pow(near, 40.0));
		vec3 cl = dark + lit * (0.25 + 0.9 * shade);
		// Where cloud is thin in front of the moon, the light comes through.
		cl += moon_color * pow(near, 130.0) * 1.1 * (1.0 - thick);
		cl += mix(aurora_low, aurora_high, 0.3) * 0.030 * aurora * (1.0 - shade);
		float bolt = max(dot(EYEDIR, normalize(flash_way)), 0.0);
		cl += vec3(0.55, 0.68, 1.0) * flash * (pow(bolt, 14.0) * 1.6 + 0.10) * (0.4 + n);
		c = mix(c, cl, thick * 0.94 * smoothstep(-0.02, 0.10, h));
	}
	c = mix(c, horizon * 0.5, smoothstep(0.0, -0.1, h));
	COLOR = c;
}
