shader_type canvas_item;
// Stolen seconds (specs/glassmere/orchardist.md LO8): the colour goes out of the world, edges first.
uniform sampler2D screen : hint_screen_texture, filter_linear;

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float gray = dot(c, vec3(0.3, 0.59, 0.11));
	float edge = smoothstep(0.1, 0.75, distance(SCREEN_UV, vec2(0.5)));
	vec3 cold = gray * vec3(0.86, 0.97, 1.06);
	COLOR = vec4(mix(c, cold, 0.72 + 0.28 * edge) * (1.0 - 0.35 * edge), 1.0);
}
