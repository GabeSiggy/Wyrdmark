shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float phase;
uniform float reach;
uniform float drop;
uniform float pressure;
uniform bool pool = false;
varying float travel;
varying vec2 coords;

void vertex() {
	coords = UV;
	if (!pool) {
		// Uniform flight time along the grid gives a parabolic fall under gravity.
		float t = UV.y;
		float x = UV.x * 2.0 - 1.0;
		travel = t * sqrt(2.0 * drop / 9.81);
		float a = TIME - travel + phase;
		float curl = sin(a * 6.0 + x * 9.0) * 0.045 + sin(a * 13.0 - x * 18.0) * 0.025;
		float span = mix(0.38, 1.48, pressure);
		VERTEX.x = x * span * (1.0 - 0.25 * t + 0.28 * t * t) + curl * t;
		VERTEX.y = -drop * t * t + (1.0 - t) * (x * x * span * 0.23 + curl);
		VERTEX.z = reach * t + curl * (0.3 + t) - x * x * 0.13;
	} else {
		travel = 0.0;
	}
}

void fragment() {
	vec2 p = coords * 2.0 - 1.0;
	float clock = TIME + phase;
	if (pool) {
		float r = length(p);
		float graininess = texture(grain, p * 0.62 + clock * 0.13).r;
		float wave = sin(28.0 * r - 8.0 * clock + 4.0 * graininess);
		float froth = 1.0 - smoothstep(0.13, 0.59, r + 0.28 * (graininess - 0.5));
		ALBEDO = mix(vec3(0.11,0.31,0.38), vec3(0.78,0.94,0.95), graininess);
		ALPHA = (0.68 * froth + 0.31 * smoothstep(0.58, 1.0, wave)) * (1.0 - smoothstep(0.55, 1.0, r));
	} else {
		float age = travel - clock;
		float a = texture(grain, vec2(p.x * 0.68, age * 0.56)).r;
		float b = texture(grain, vec2(p.x * 1.57 + 0.18, age * 1.06)).g;
		float foam = smoothstep(0.38, 0.84, a * 0.57 + b * 0.43 + coords.y * 0.19);
		float edge = 1.0 - smoothstep(0.66, 1.0, abs(p.x) + (b - 0.45) * 0.32);
		ALBEDO = mix(vec3(0.035,0.145,0.19), vec3(0.70,0.91,0.98), foam);
		ALPHA = edge * (0.37 + 0.54 * foam) * mix(0.56, 1.0, pressure);
	}
}
