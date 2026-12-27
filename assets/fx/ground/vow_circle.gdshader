shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// The ring of vow marks around the trial Knight's feet (balance-knight spec BK12).
// COLOR.r is where a line sits on its half, 0 to 1. COLOR.g is 0 for Grave and 1 for Blood.
// UV.x runs across a line from -1 to 1, so its edges stay soft.

uniform vec2 steps = vec2(0.0); // Grave and Blood, 0 to 1
uniform float strength = 1.0;
uniform vec3 grave_color : source_color = vec3(0.35, 0.8, 0.5);
uniform vec3 blood_color : source_color = vec3(0.8, 0.1, 0.12);

void fragment() {
	float have = COLOR.g < 0.5 ? steps.x : steps.y;
	float lit = smoothstep(-0.03, 0.03, have - COLOR.r) * step(0.02, have);
	float soft = 1.0 - smoothstep(0.35, 1.0, abs(UV.x));
	vec3 tint = COLOR.g < 0.5 ? grave_color : blood_color;
	// A glint runs along the lit marks.
	float glint = pow(0.5 + 0.5 * sin(COLOR.r * 7.0 - TIME * 2.2), 8.0);
	ALBEDO = mix(vec3(0.02, 0.018, 0.016), tint * (1.0 + 0.7 * glint), lit);
	ALPHA = soft * mix(0.42, 0.95, lit) * strength;
}
