shader_type sky;
// A still sky: gradient, sun glow, two cloud layers, stars. Nothing moves, so Godot only
// works out its light once.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.1, 0.14, 0.3);
uniform vec3 middle : source_color = vec3(0.4, 0.35, 0.45);
uniform vec3 horizon : source_color = vec3(0.9, 0.6, 0.45);
uniform vec3 below : source_color = vec3(0.1, 0.12, 0.15);
uniform vec3 cloud_light : source_color = vec3(0.95, 0.7, 0.6);
uniform vec3 cloud_dark : source_color = vec3(0.3, 0.28, 0.4);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.5;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform float sun_glow = 1.0;

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.22, h));
	c = mix(c, top, smoothstep(0.15, 0.75, h));
	if (h > 0.0) {
		vec2 st = EYEDIR.xz / (h + 0.35);
		float s = texture(grain, st * 2.3).b * texture(grain, st * 5.1 + 0.37).b;
		c += vec3(0.9, 0.95, 1.0) * smoothstep(0.62, 0.8, s) * stars * smoothstep(0.1, 0.5, h);
	}
	if (LIGHT0_ENABLED) {
		float d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * (pow(d, 6.0) * 0.18 + pow(d, 60.0) * 0.35 + smoothstep(0.9985, 0.9992, d) * 2.0) * sun_glow;
	}
	if (h > 0.01) {
		vec2 p = EYEDIR.xz / (h + 0.18);
		float n = texture(grain, p * 0.16).r * 0.65 + texture(grain, p * 0.43 + 0.2).r * 0.35;
		float lit = texture(grain, p * 0.16 + vec2(0.02, 0.03)).r * 0.65 + texture(grain, p * 0.43 + 0.23).r * 0.35;
		float cover = smoothstep(1.0 - cloud_cover, 1.16 - cloud_cover, n) * smoothstep(0.01, 0.14, h);
		vec3 cl = mix(cloud_light, cloud_dark, smoothstep(-0.06, 0.1, lit - (1.0 - cloud_cover) - 0.08));
		c = mix(c, cl, cover * 0.85);
	}
	c = mix(c, below, smoothstep(0.0, -0.12, h));
	COLOR = c;
}
