shader_type spatial;
// The soft glow in the air around a lamp or fire: one see-through square that faces the camera.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.7, 0.4);
uniform float strength = 0.3;
uniform float size = 1.5;
varying float away;

void vertex() {
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec4 v = VIEW_MATRIX * vec4(centre, 1.0);
	away = -v.z;
	// Pulled toward the camera, so a wall behind the lamp doesn't slice the glow in half.
	v.xyz *= 1.0 - min(size * 0.5 / max(away, 0.1), 0.5);
	v.xy += VERTEX.xy * size * 2.0;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = (inverse(VIEW_MATRIX) * v).xyz;
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	float flicker = 0.92 + 0.08 * sin(TIME * 6.0 + away * 0.01) * sin(TIME * 9.7);
	ALBEDO = color;
	ALPHA = (d * d * 0.45 + pow(d, 6.0)) * strength * flicker * smoothstep(1.0, 4.0, away) * smoothstep(70.0, 45.0, away);
}
