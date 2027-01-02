shader_type spatial;
// A giant far behind the hills: only its shape, a thin edge of moonlight, its eyes, and mist to the knees.
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 night : source_color = vec3(0.075, 0.135, 0.195);
uniform vec3 mist : source_color = vec3(0.17, 0.27, 0.36);
uniform vec3 edge : source_color = vec3(0.45, 0.62, 0.78);
uniform vec3 eye : source_color = vec3(0.0);
uniform float eye_energy = 7.0;
uniform float swell = 0.0;
uniform float tall = 120.0;
uniform float seen = 0.0;
varying float up;

void vertex() {
	VERTEX += NORMAL * swell;
	up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y / tall;
}

void fragment() {
	// The moon stands behind it, so the light only catches the rim, more on top than below.
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 4.0);
	float high = smoothstep(0.1, 0.95, up);
	vec3 c = mix(mist, night, 0.35 + 0.65 * high);
	c += edge * rim * high * 0.55;
	ALBEDO = c + eye * eye_energy;
	ALPHA = seen * smoothstep(0.0, 0.42, up);
}
