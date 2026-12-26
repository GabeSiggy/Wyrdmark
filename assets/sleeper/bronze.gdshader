shader_type spatial;
render_mode cull_disabled;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 q = vec2(UV.x*9.0,UV.y + COLOR.r*1.4);
	vec3 ore = texture(patina,q*0.56).rgb;
	float pits = texture(grain,q*2.8).r*0.55 + texture(grain,q*10.7).b*0.45;
	float wear = texture(grain,q*0.22).r*0.8 + pits*0.2;
	float h = UV.y;
	float rows = min(abs(h-0.69),abs(h-3.11));
	float wave = 0.105*sin(UV.x*6.283185*22.0);
	float braid = 1.0-smoothstep(0.014,0.027,abs(rows-abs(wave)));
	float rings = 1.0-smoothstep(0.025,0.055,abs(rows-0.205));
	float edge = max(max(rings,braid),1.0-smoothstep(0.04,0.11,abs(h-0.11)));
	float metal = smoothstep(0.51,0.73,wear+edge*0.28);
	ALBEDO = mix(vec3(0.028,0.177,0.152),vec3(0.31,0.182,0.065),metal)*(0.4+ore*1.7)*(0.68+pits);
	EMISSION = edge * vec3(0.071,0.043,0.017) * (0.38+pits);
	METALLIC = mix(0.23,0.82,metal);
	ROUGHNESS = mix(0.82,0.32,metal);
	ALBEDO *= FRONT_FACING ? 0.14 : 1.0;
	EMISSION += ALBEDO*0.32;
	NORMAL = normalize(NORMAL + (texture(grain,q*4.6).rgb-0.5)*0.21);
	ALBEDO *= smoothstep(0.02,0.48,COLOR.r)*0.8+0.2;
}
