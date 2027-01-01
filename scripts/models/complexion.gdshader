shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 dye : source_color;
uniform sampler2D pores : repeat_enable, filter_linear_mipmap;
uniform bool masked;
instance uniform vec3 aura = vec3(0.0);

void fragment() {
	// The authored face carries its flush, brow shadows and creases in vertex colour.
	float open = masked ? clamp(UV2.x,0.,1.) : 1.;
	float fine = texture(pores,UV*5.1).g-.5;
	float tone = texture(pores,UV*.86).r-.5;
	vec3 base = dye.rgb*COLOR.rgb;
	ALBEDO = base * vec3(1.04+.14*tone,.96+.09*tone,.92+.07*tone) * (.74+.09*fine);
	ROUGHNESS = clamp(.56+.14*fine-.12*tone,.42,.72);
	SPECULAR = .31;
	SSS_STRENGTH = .12;
	AO = mix(.41,1.,open);
	AO_LIGHT_AFFECT = .45;
	EMISSION = aura*(.25+.19*open);
}
