shader_type spatial;
// Fire: upright cards that turn to the camera, with noise rising through them. Many flames share
// one MultiMesh; INSTANCE_CUSTOM.x starts each at its own moment. COLOR is the flame's colour.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://assets/scenery/common.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float energy = 2.6;
varying flat float offset;
varying flat vec3 tone;
varying flat float slim;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 to = normalize((CAMERA_POSITION_WORLD - p) * vec3(1.0, 0.0, 1.0) + vec3(1e-5));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 w = p + (side * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y + to * 0.12) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	offset = INSTANCE_CUSTOM.x * 17.0;
	slim = INSTANCE_CUSTOM.y;
	tone = to_linear(COLOR.rgb);
}

void fragment() {
	float t = TIME * mix(0.9, 0.35, slim) + offset;
	vec2 uv = vec2(UV.x - 0.5, 1.0 - UV.y);
	float n1 = texture(grain, vec2(uv.x * 0.55 + offset, uv.y * 0.32 - t * 0.55)).r - 0.5;
	float n2 = texture(grain, vec2(uv.x * 1.5 - offset, uv.y * 0.8 - t * 1.05)).r - 0.5;
	float wild = 1.0 - slim * 0.85;
	uv.x += (n1 * 0.42 + n2 * 0.16) * smoothstep(0.03, 0.75, uv.y) * wild;
	float wide = mix(0.30, 0.02, pow(clamp(uv.y, 0.0, 1.0), 0.85)) * smoothstep(-0.03, 0.1, uv.y);
	float body = 1.0 - smoothstep(wide * 0.2, wide + 0.05, abs(uv.x));
	float licks = smoothstep(0.02, 0.5, body - uv.y * 0.72 + (n2 + n1) * 1.05 * wild + 0.18);
	float f = licks * body * smoothstep(1.0, 0.72, uv.y) * smoothstep(0.0, 0.05, uv.y);
	vec3 deep = tone * vec3(1.0, 0.55, 0.45);
	vec3 hot = mix(tone, vec3(1.0, 0.8, 0.5), 0.3);
	vec3 c = mix(deep, hot, smoothstep(0.35, 0.95, f - uv.y * 0.35));
	ALBEDO = c * f * energy * mix(1.0, 0.45, uv.y);
	ALPHA = clamp(f, 0.0, 1.0);
}
