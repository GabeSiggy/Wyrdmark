shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform int court;
uniform float charge = 0.0;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	// Only the small lights outside the crown carry this flag.
	if (COLOR.a > 0.5) {
		vec2 offset = VERTEX.xy - vec2(0.0,0.72);
		float radius = length(offset);
		if (court == 0) {
			float t = TIME * (radius > 0.174 ? 0.64 : -0.84);
			VERTEX.xy = mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t))) * offset + vec2(0.0,0.72);
		} else {
			float t = TIME*1.45 + 23.0*VERTEX.x;
			VERTEX.xy += vec2(0.011*sin(t),0.019*cos(t));
		}
	}
}

void fragment() {
	float wave = sin(local_pos.y * 16.0 - TIME * 3.7 + local_pos.x * 9.0);
	float gleam = pow(0.5 + 0.5*wave, 4.0);
	ALBEDO = pow(COLOR.rgb,vec3(2.2)) * (1.0 + 1.6*gleam + 2.6*charge);
}
