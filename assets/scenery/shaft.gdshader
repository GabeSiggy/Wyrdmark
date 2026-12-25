shader_type spatial;
// A beam of light falling through dusty air: an open cone, brightest in its middle.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.7, 0.8, 1.0);
uniform float strength = 0.2;
varying float down;
varying vec3 at;

void vertex() {
	down = UV.y;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float dust = texture(grain, vec2(at.x + at.z, at.y * 0.35 - TIME * 0.12) * 0.09 + TIME * 0.006).r;
	float away = -VERTEX.z;
	ALBEDO = color;
	ALPHA = pow(edge, 3.0) * smoothstep(0.93, 0.3, down) * smoothstep(0.0, 0.12, down) * mix(0.45, 1.2, dust) * strength * 0.8 * smoothstep(1.5, 7.0, away);
}
