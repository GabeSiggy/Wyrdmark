shader_type spatial;
// Leaves, needles and grass on flat cards, cut out of assets/scans/leaves/color.png.
// The mesh colour dyes them and its alpha says how far each point moves in the wind.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, alpha_to_coverage;
#include "res://assets/scenery/scan.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// Mean colour of each row of the picture (linear), so dyeing lands on the asked colour.
const vec3 AVERAGE[4] = vec3[4](vec3(0.074, 0.091, 0.033), vec3(0.096, 0.102, 0.028), vec3(0.24, 0.217, 0.106), vec3(0.116, 0.113, 0.042));
uniform float dyed = 0.6;
uniform float wind = 1.0;
varying float gust;
varying float cloud;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gust = smoothstep(0.35, 0.75, textureLod(grain, drift(w.xz, 5.0, TIME) * 0.016, 0.0).r);
	cloud = smoothstep(0.42, 0.62, textureLod(grain, drift(w.xz, 2.2, scenery_time) * 0.007, 1.0).g);
	float shake = sin(TIME * 2.4 + w.x * 0.9 + w.z * 0.7) * 0.35 + sin(TIME * 4.1 + w.x * 2.1 - w.z * 1.3) * 0.15;
	float lean = gust * 1.0 + shake * (0.35 + gust);
	vec3 push = vec3(lean * 0.83, -abs(lean) * 0.18, lean * 0.55) * COLOR.a * wind * 0.4;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	bool blade = UV2.x > 0.5;
	// A blade of grass is real shape, not a cut-out: only its colour is worked out here.
	vec4 t = blade ? vec4(1.0) : texture(picture, UV);
	// Far away the cut-outs would thin out to nothing; let them grow a little instead.
	float edge = mix(0.45, 0.16, smoothstep(6.0, 45.0, -VERTEX.z));
	if (t.a < edge) {
		discard;
	}
	vec3 want = to_linear(COLOR.rgb);
	vec3 c = blade ? mix(want, want * vec3(1.45, 1.2, 0.7), UV2.y * UV2.y * 0.6) * mix(0.8, 1.12, abs(UV.x)) : dye(t.rgb, AVERAGE[clamp(int(UV.y * 4.0), 0, 3)], want, 0.15, dyed);
	// UV2.y is 0 at the root and 1 at the tip.
	c *= mix(0.45, 1.15, UV2.y);
	ALBEDO = c * (1.0 - 0.42 * cloud * scenery_clouds);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.55;
	if (!FRONT_FACING) {
		// Godot turns the back of a card round; leaves should be lit by `way` from both sides.
		NORMAL = -NORMAL;
	}
}
