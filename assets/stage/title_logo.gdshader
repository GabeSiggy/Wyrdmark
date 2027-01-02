shader_type canvas_item;
// Lights the title. TEXTURE holds the surface's lean (red, green), height (blue) and metal (alpha);
// `parts` holds branch (red), the vow mark (green) and a soft glow (blue). See tools/make_title_logo.py.
render_mode blend_premul_alpha;
uniform sampler2D parts : filter_linear_mipmap;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 fire : source_color = vec4(1.0, 0.52, 0.18, 1.0);
// 0 = nothing, 1 = there. It is written from the middle out.
uniform float shown : hint_range(0.0, 1.0) = 1.0;
// A burst of light, when the flight begins.
uniform float flare = 0.0;

void fragment() {
	vec4 s = texture(TEXTURE, UV);
	vec3 p = texture(parts, UV).rgb;
	vec2 from_mark = (UV - vec2(0.5, 0.84)) * vec2(1.0, 0.42);
	float n = texture(grain, UV * vec2(1.4, 0.6)).r;
	float edge = shown * 0.85 - length(from_mark) - (n - 0.5) * 0.18;
	float here = smoothstep(0.0, 0.05, edge);
	float burning = smoothstep(0.0, 0.03, edge) * smoothstep(0.13, 0.03, edge) * step(shown, 0.999);
	vec3 lean = normalize(vec3(s.rg * 2.0 - 1.0, 0.35 + s.b));
	// Two lights: the moon, which slides slowly over the letters, and the mark below.
	float slide = sin(TIME * 0.23) * 0.55;
	vec3 moon = normalize(vec3(slide, 0.85, 0.55));
	vec3 below = normalize(vec3((0.5 - UV.x) * 2.4, -0.7, 0.55));
	float m = max(dot(lean, moon), 0.0);
	float mh = pow(max(dot(lean, normalize(moon + vec3(0.0, 0.0, 1.0))), 0.0), 34.0);
	float b = max(dot(lean, below), 0.0) * exp(-length(from_mark) * 4.5);
	float worn = 0.72 + 0.5 * texture(grain, UV * vec2(2.6, 1.05)).r;
	vec3 gold = vec3(0.60, 0.36, 0.115);
	vec3 wood = vec3(0.13, 0.085, 0.07);
	vec3 body = mix(gold, wood, p.r);
	vec3 shine = mix(vec3(1.0, 0.86, 0.58), vec3(0.45, 0.5, 0.62), p.r);
	float sweep = exp(-pow((fract(TIME * 0.085) * 2.6 - 0.8 - UV.x - UV.y * 0.25) / 0.05, 2.0));
	vec3 c = body * (0.13 + m * 0.95) * worn + shine * mh * (0.85 + sweep * 1.6) + body * sweep * 0.35 * m;
	float beat = 0.82 + 0.18 * sin(TIME * 1.3);
	c += fire.rgb * b * 1.1 * beat * (1.0 + flare * 2.0);
	c = mix(c, fire.rgb * 1.5 + vec3(0.25, 0.2, 0.1), p.g * beat);
	c += fire.rgb * burning * 1.6 + vec3(1.0, 0.8, 0.5) * flare * 0.5;
	float a = s.a * here;
	// A dark breath behind the letters keeps them readable over anything, a warm one sits round the mark.
	float shade = p.b * 0.55 * here * (1.0 - a);
	float warm = p.b * exp(-length(from_mark) * 9.0) * 0.5 * beat * here * (1.0 - a);
	COLOR = vec4(c * a + fire.rgb * (warm * (1.0 + flare * 3.0) + p.b * flare * 0.35), a + shade) * COLOR.a;
}
