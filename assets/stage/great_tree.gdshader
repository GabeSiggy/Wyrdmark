shader_type spatial;
// The Great Hawthorn. Mostly a black shape against the moon: moonlight slips round its edges, the
// door of light warms its roots, and `wake` sends light climbing through the bark.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 moonlight : source_color = vec3(0.75, 0.82, 1.0);
uniform vec3 door : source_color = vec3(1.0, 0.62, 0.25);
uniform vec3 accent : source_color = vec3(1.0, 0.7, 0.3);
uniform float wake = 0.0;
varying vec3 spot;
varying vec3 way;

void vertex() {
	spot = VERTEX;
	way = NORMAL;
	// The thin ends of the crown move with the wind, the trunk never does.
	VERTEX.xz += vec2(sin(TIME * 0.5 + VERTEX.y * 0.07), cos(TIME * 0.37 + VERTEX.x * 0.06)) * COLOR.r * COLOR.g * 0.55;
}

void fragment() {
	vec3 w = pow(abs(normalize(way)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = spot / 7.0;
	vec3 bark = texture(picture, p.zy * vec2(1.0, 0.45)).rgb * w.x + texture(picture, p.xz).rgb * w.y + texture(picture, p.xy * vec2(1.0, 0.45)).rgb * w.z;
	ALBEDO = bark * 0.42 * mix(0.55, 1.2, COLOR.b);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 glow = moonlight * rim * 0.055 * (0.4 + bark.r * 4.0);
	// Light from the door lies on everything near it that faces outward.
	float near = length(spot - vec3(0.0, 5.0, 12.0));
	glow += door * bark * 7.0 * exp(-near * 0.13) * (0.35 + 0.65 * clamp(way.z * 0.7 + 0.3, 0.0, 1.0));
	if (wake > 0.0) {
		float vein = texture(grain, vec2(atan(spot.x, spot.z) * 0.9, spot.y * 0.02 - TIME * 0.03)).r;
		float climb = smoothstep(0.0, 14.0, wake * 120.0 - spot.y);
		float front = exp(-pow((wake * 120.0 - spot.y) / 9.0, 2.0));
		glow += accent * (smoothstep(0.52, 0.62, vein) * climb * 0.9 + front * 0.6) * min(wake * 4.0, 1.0);
	}
	EMISSION = glow;
}
