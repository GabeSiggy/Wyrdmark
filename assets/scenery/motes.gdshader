shader_type spatial;
// Smoke, embers, mist, fireflies and drips: soft dots that drift and fade, all moved by the
// graphics card. One node is one draw call, however many dots it has.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 start_color : source_color = vec4(1.0);
uniform vec4 end_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float brightness = 1.0;
uniform vec3 travel = vec3(0.0, 2.0, 0.0);
uniform float wander = 0.3;
uniform float life = 4.0;
uniform float grow = 1.0;
uniform float hardness = 0.0;
// Big puffs of mist thin out near the ground and near the camera, so their flat edge never shows.
uniform float ground_fade = 0.0;
varying float age;
varying float above;
varying float away;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	age = fract(TIME / (life * (0.7 + 0.6 * INSTANCE_CUSTOM.y)) + seed);
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + travel * age;
	float t = TIME * 0.7 + seed * 40.0;
	centre += vec3(sin(t), sin(t * 1.3 + 2.0) * 0.5, cos(t * 0.8)) * wander;
	float size = INSTANCE_CUSTOM.z * mix(1.0, grow, age);
	vec4 v = VIEW_MATRIX * vec4(centre, 1.0);
	v.xy += VERTEX.xy * size;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	away = -v.z;
	VERTEX = (inverse(VIEW_MATRIX) * v).xyz;
	above = VERTEX.y;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float soft = smoothstep(1.0, hardness, d);
	vec4 c = mix(start_color, end_color, age);
	ALBEDO = c.rgb * brightness;
	ALPHA = c.a * soft * smoothstep(0.0, 0.15, age) * smoothstep(1.0, 0.7, age);
	// Nothing drifting right in front of the camera may block the view.
	ALPHA *= smoothstep(0.8, 2.5, away);
	if (ground_fade > 0.0) {
		ALPHA *= smoothstep(0.0, ground_fade, above) * smoothstep(1.0, 6.0, away);
	}
}
