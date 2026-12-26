shader_type spatial;
// Fur, hair and leaves: the same as worn.gdshader, but thin pieces are lit from both sides alike.
// Real materials for characters and weapons: a scanned surface, coloured by the model, with dirt in the
// creases and bright bare metal on the edges. The model's second UVs hold how open and how worn a spot is.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
// The scan's own average, so that it varies the colour instead of darkening it.
uniform vec3 average = vec3(0.5);
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dented = 0.0;
uniform float keep_scan = 0.7;
uniform float tile = 2.0;
uniform float bump = 1.0;
uniform float metal = 1.0;
uniform vec2 rough = vec2(0.25, 0.7);
uniform vec4 worn_color : source_color = vec4(0.75, 0.76, 0.78, 1.0);
uniform float worn_amount = 1.0;
uniform vec4 dirt_color : source_color = vec4(0.09, 0.065, 0.045, 1.0);
uniform float dirt_amount = 0.8;
uniform float fuzz = 0.0;
uniform bool masked = true;

void fragment() {
	vec2 at = UV * tile;
	vec3 scan = texture(picture, at).rgb;
	vec3 o = texture(orm, at).rgb;
	vec3 g = texture(grime, UV * 1.3 + 0.17).rgb;
	float spots = g.g;
	float open = masked ? clamp(UV2.x, 0.0, 1.0) : 1.0; // at the rim of a triangle it can fall below 0, and pow() would then break the picture
	float edge = masked ? clamp(UV2.y, 0.0, 1.0) : 0.0;
	vec3 base = COLOR.rgb * tint.rgb;
	// Dyes from plants and earth are never as loud as paint.
	base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, 0.55);
	vec3 c = base * mix(vec3(1.0), scan / average, keep_scan);
	float blotch = texture(grime, UV * 0.55 + 0.4).g;
	float r = mix(rough.x, rough.y, clamp((o.g - 0.25) * 1.2 + (blotch - 0.55) * 0.9 + 0.35, 0.0, 1.0));
	c *= mix(1.15, 0.72, smoothstep(0.45, 0.9, blotch));
	float m = metal * mix(0.75, 1.0, o.b);
	// Edges rubbed bright, broken up by the grime picture.
	float scuff = smoothstep(0.62, 0.86, texture(grime, UV * vec2(3.7, 1.9) + 0.6).g) * 0.26 * open;
	float worn = smoothstep(mix(0.3, 0.12, metal), mix(0.9, 0.5, metal), edge * (0.35 + spots * 1.05)) * worn_amount;
	worn = max(worn, scuff * worn_amount * metal);
	c = mix(c, worn_color.rgb * mix(0.75, 1.1, o.g), worn);
	r = mix(r, rough.x * 0.9 + 0.08, worn);
	// Dirt and rust settle where little light gets in.
	float dirt = smoothstep(0.35, 1.0, (1.0 - open) * 1.15 + (spots - 0.5) * 0.7) * dirt_amount * (1.0 - worn);
	c = mix(c, dirt_color.rgb * mix(0.6, 1.5, g.r), dirt);
	r = mix(r, 0.92, dirt);
	m *= 1.0 - 0.85 * dirt;
	c *= mix(0.45, 1.12, smoothstep(0.45, 1.0, open));
	ALBEDO = c;
	BACKLIGHT = c * 0.35;
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = 0.5;
	AO = mix(0.25, 1.0, pow(open, 1.2)) * mix(0.6, 1.0, o.r);
	AO_LIGHT_AFFECT = 0.55;
	vec3 n = texture(bumps, at).rgb;
	n.xy += (texture(dents, UV * 1.15 + 0.3).xy - 0.5) * dented;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump * (1.0 - 0.4 * worn);
	if (fuzz > 0.0) {
		RIM = fuzz;
		RIM_TINT = 0.6;
	}
}
