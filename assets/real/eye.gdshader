shader_type spatial;
// An eye: UV is the place on the front of the ball, -1 to 1. The iris lies under a clear, wet dome, and
// the upper lid throws a shadow over the ball.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 iris : source_color = vec4(0.2, 0.3, 0.2, 1.0);
uniform float iris_size = 0.53;
uniform float pupil = 0.40;
uniform float age = 0.5;

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float soft(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	vec2 p = UV;
	float r = length(p);
	vec2 q = p;
	float k = length(q) / iris_size;
	float a = atan(q.y, q.x);
	float rays = soft(a * 14.0 + 50.0) * 0.5 + soft(a * 37.0 + 90.0) * 0.5;
	vec3 col = iris.rgb * mix(0.55, 1.45, rays);
	col = mix(col, iris.rgb * vec3(1.7, 1.25, 0.6), (1.0 - smoothstep(pupil, pupil + 0.28, k + (rays - 0.5) * 0.12)) * 0.7);
	col *= mix(1.0, 0.18, smoothstep(0.72, 1.0, k));
	col *= smoothstep(pupil - 0.03, pupil + 0.06, k);
	vec3 white = mix(vec3(0.52, 0.47, 0.42), vec3(0.48, 0.40, 0.32), age);
	float veins = smoothstep(0.80, 1.0, 1.0 - abs(soft(a * 9.0 + soft(r * 22.0) * 2.0 + 20.0) - 0.5) * 2.0) * smoothstep(0.55, 0.95, r);
	white = mix(white, vec3(0.42, 0.13, 0.10), veins * 0.45 + smoothstep(0.60, 1.05, r) * 0.45);
	col = mix(col, white, smoothstep(0.93, 1.08, k));
	// Shadow of the lid and lashes.
	float shade = mix(0.26, 1.0, smoothstep(0.55, 0.0, p.y));
	shade *= mix(1.0, 0.38, smoothstep(0.45, 0.95, r));
	ALBEDO = col * shade;
	ROUGHNESS = 0.09;
	SPECULAR = 0.5 * mix(0.35, 1.0, shade);
	AO = shade;
	AO_LIGHT_AFFECT = 0.5;
}
