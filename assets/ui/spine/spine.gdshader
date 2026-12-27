shader_type canvas_item;
// Mixes three pictures of one backbone (balance-knight spec BK5): bare in the middle, rotting towards
// Grave on the left, bloody towards Blood on the right. The pictures come from
// tools/blender/spine_meter.py, and `vertebra()` must match its `place()`.

uniform sampler2D blood_tex : filter_linear_mipmap;
uniform sampler2D grave_tex : filter_linear_mipmap;
uniform float grave = 0.0; // steps, 0 to 10
uniform float blood = 0.0;
uniform float writhe = 0.0; // 1 just after the scale moved, then back to 0
uniform float awake = 1.0; // 0 out of a fight

const float VIEW_WIDTH = 21.6;

// Which vertebra this spot is on, counted from the middle one.
float vertebra(float x) {
	return (1.1 - sqrt(max(1.21 - 0.054 * abs(x), 0.0))) / 0.027;
}

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec4 solid(vec4 c) {
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	float x = (UV.x - 0.5) * VIEW_WIDTH;
	float n = vertebra(x);
	// It breathes a little, and squirms when the scale moves.
	vec2 uv = UV;
	uv.y += sin(n * 0.8 - TIME * 1.1) * 0.005 * awake * smoothstep(0.0, 2.0, n);
	uv.y += sin(n * 1.7 - TIME * 13.0) * 0.022 * writhe * smoothstep(0.0, 3.0, n);
	// The middle one belongs to whichever side is ahead.
	bool left = n < 0.5 ? grave > blood : x < 0.0;
	float steps = left ? grave : blood;
	// The stain creeps ahead in tongues. The middle one is stained as soon as the scale leans.
	float ragged = (noise(vec2(UV.x * 90.0, UV.y * 22.0)) - 0.5) * 0.7;
	float stained = smoothstep(-0.12, 0.12, steps + 0.45 + 1.5 * smoothstep(9.3, 9.9, steps) - n + ragged) * smoothstep(0.0, 1.0, steps);
	vec4 bare = solid(texture(TEXTURE, uv));
	vec4 rot = solid(texture(grave_tex, uv));
	vec4 gore = solid(texture(blood_tex, uv));
	// Stronger colours for the rot, or it looks like dirty bone at this size.
	rot.rgb = max(mix(vec3(dot(rot.rgb, vec3(0.3, 0.6, 0.1))), rot.rgb, 1.5), 0.0) * vec3(0.95, 1.1, 0.9);
	// A slow heartbeat in the blood.
	float beat = pow(0.5 + 0.5 * sin(TIME * 4.2), 6.0) + 0.6 * pow(0.5 + 0.5 * sin(TIME * 4.2 - 1.1), 6.0);
	gore.rgb *= 1.0 + 0.22 * beat * awake * smoothstep(4.0, 10.0, blood);
	// Bare bone stays quiet, so the stained part is what you see.
	bare.rgb *= 0.92;
	vec4 c = mix(bare, left ? rot : gore * vec4(1.15, 1.15, 1.15, 1.0), stained);
	// A soft shadow behind it, so it reads on pale sand and bright grass.
	c.a += (1.0 - c.a) * 0.55 * textureLod(TEXTURE, uv - vec2(0.0, 0.03), 3.5).a;
	COLOR = vec4(c.rgb / max(c.a, 0.001), c.a * mix(0.55, 1.0, max(awake, stained)));
}
