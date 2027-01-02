shader_type spatial;
// Hair cards: flat ribbons with a painted picture of many fine hairs (tools/make_hair.py).
// Cards have their UV.x moved up by 16, so that the solid heart of a lock, which shares the material, can be
// told apart. UV.y runs from root to tip. UV2.x is how open a spot is.
render_mode cull_disabled, alpha_to_coverage;

uniform sampler2D hairs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float dye = 0.75; // how strong the colour is: plant dyes are never as loud as paint
uniform float silver = 0.;
uniform float shine = 0.5;
uniform float softness = 0.4; // how far light wraps round to the dark side

varying float slide;
varying vec3 along;
varying float gloss; // cards shine, the smooth cap under them must not: its shine would be one big pale patch

void vertex() {
	// The way the hairs run: up the picture.
	along = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
}

void fragment() {
	bool card = UV.x > 8.0;
	vec2 at = vec2(UV.x - 16.0, UV.y);
	if (!card) {
		at = vec2((0.1 + 0.8 * fract(UV.x * 24.0)) / 8.0, 0.2 + 0.3 * abs(fract(UV.y * 1.5) * 2.0 - 1.0));
	}
	vec4 h = texture(hairs, at);
	float open = clamp(UV2.x, 0.0, 1.0) * (card ? 1.0 : 0.5);
	vec3 base = COLOR.rgb * tint.rgb;
	base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, dye);
	// Hairs deep in a lock are darker and a little richer in colour than those on top.
	float deep = mix(0.35, 1.0, h.g) * mix(0.25, 1.0, open);
	vec3 c = base * mix(0.45, 1.42, h.r) * mix(vec3(0.42, 0.34, 0.30), vec3(1.0), deep);
	c *= card ? 1.0 : 0.55; // the cap is only seen between the hairs
	// Vary grey strands along each card, keeping the underlying hair dye.
	if (silver > 0. && card) {
		float strand = smoothstep(.52,.88,h.r+.19*sin(at.x*1170.));
		c = mix(c,vec3(.43,.41,.37)*deep,silver*strand);
	}
	ALBEDO = c;
	BACKLIGHT = c * 0.25 * open;
	ROUGHNESS = 0.62;
	SPECULAR = 0.15;
	AO = deep;
	AO_LIGHT_AFFECT = 0.35;
	gloss = card ? 1.0 : 0.08;
	slide = (h.b - 0.5) * 0.22;
	ALPHA = card ? h.a : 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.32;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = at * vec2(2048.0, 2048.0);
	if (!FRONT_FACING && !card) {
		NORMAL = -NORMAL;
	}
	// Every little bundle leans its own way, so light picks out some and misses others.
	NORMAL = normalize(NORMAL + cross(normalize(along), NORMAL) * (h.b - 0.5) * 1.3);
}

void light() {
	float wrap = clamp((dot(NORMAL, LIGHT) + softness) / (1.0 + softness), 0.0, 1.0);
	wrap *= wrap;
	DIFFUSE_LIGHT += wrap * ATTENUATION * LIGHT_COLOR / PI;
	// Two bands of shine that run across the hairs: a pale sharp one, and a wide one in the hair's own colour.
	vec3 t = normalize(along);
	vec3 half_way = normalize(LIGHT + VIEW);
	float a = dot(normalize(t + NORMAL * (0.10 + slide)), half_way);
	float b = dot(normalize(t + NORMAL * (-0.12 + slide)), half_way);
	float pale = pow(max(0.0, 1.0 - a * a), 60.0) * 0.10;
	float own = pow(max(0.0, 1.0 - b * b), 12.0);
	SPECULAR_LIGHT += (pale * mix(ALBEDO * 2.0, vec3(1.0), 0.06) + ALBEDO * own * 0.55) * shine * gloss * wrap * ATTENUATION * LIGHT_COLOR;
}
