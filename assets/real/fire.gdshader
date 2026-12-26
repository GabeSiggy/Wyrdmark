shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise_a : repeat_enable, filter_linear_mipmap;
uniform float energy = 5.0;
uniform float offset = 0.0;
uniform vec4 hot : source_color = vec4(1.0, 0.78, 0.42, 1.0);
uniform vec4 cool : source_color = vec4(0.95, 0.22, 0.03, 1.0);
void vertex() {
	// Turns to the camera but stays upright.
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 to = normalize((CAMERA_POSITION_WORLD - p) * vec3(1.0, 0.0, 1.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	vec3 w = p + side * VERTEX.x + vec3(0.0, 1.0, 0.0) * VERTEX.y + to * VERTEX.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float t = TIME * 0.9 + offset;
	vec2 uv = vec2(UV.x - 0.5, 1.0 - UV.y);
	float n1 = texture(noise_a, vec2(uv.x * 0.55 + offset, uv.y * 0.32 - t * 0.55)).r - 0.5;
	float n2 = texture(noise_a, vec2(uv.x * 1.5 - offset, uv.y * 0.8 - t * 1.05)).r - 0.5;
	uv.x += (n1 * 0.42 + n2 * 0.16) * smoothstep(0.03, 0.75, uv.y);
	float wide = mix(0.30, 0.02, pow(clamp(uv.y, 0.0, 1.0), 0.85)) * smoothstep(-0.03, 0.1, uv.y);
	float body = 1.0 - smoothstep(wide * 0.2, wide + 0.05, abs(uv.x));
	float licks = smoothstep(0.02, 0.5, body - uv.y * 0.72 + (n2 + n1) * 1.05 + 0.18);
	float f = licks * body * smoothstep(1.0, 0.72, uv.y) * smoothstep(0.0, 0.05, uv.y);
	vec3 c = mix(cool.rgb, hot.rgb, smoothstep(0.35, 0.95, f - uv.y * 0.35));
	ALBEDO = c * f * energy * mix(1.0, 0.45, uv.y);
	ALPHA = clamp(f, 0.0, 1.0);
}
