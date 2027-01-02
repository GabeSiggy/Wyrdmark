shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D picture : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color;
uniform vec4 braid : source_color;
uniform float wind;
instance uniform vec3 aura = vec3(0.0);
instance uniform vec3 hem_motion = vec3(0.0);
void vertex(){
	float sway = wind * COLOR.a * UV.y * UV.y;
	VERTEX += (hem_motion+vec3(0.,.21*length(hem_motion.xz),0.))*COLOR.a*UV.y*UV.y;
	VERTEX.x += sway * sin(2.5*TIME+VERTEX.z*9.0+VERTEX.y*5.0);
	VERTEX.z += sway * .54 * sin(3.2*TIME+VERTEX.x*11.0);
}
void fragment(){
	vec2 uv = UV*vec2(6.,2.4);
	vec3 threads = texture(picture,uv).rgb;
	float grain = clamp(.66 + .74*threads.g,.56,1.35);
	float d = min(min(UV.x,1.-UV.x)*2.15,1.-UV.y);
	float stitch = abs(d-.037-.009*sin(UV.x*249.+UV.y*104.));
	float trim = 1.-smoothstep(.002,.005,min(abs(d-.016),stitch));
	float ridge = 1.-smoothstep(.003,.008,abs(d-.056));
	vec3 dyed = tint.rgb * COLOR.rgb * grain * (1.-.19*UV.y);
	float gold = COLOR.a * (.68*trim+.24*ridge);
	ALBEDO = mix(dyed,braid.rgb*grain,gold);
	METALLIC = gold*.58;
	ROUGHNESS = clamp(.93-.21*threads.g-gold*.38,.31,.94);
	NORMAL_MAP = texture(bumps,uv).xyz;
	NORMAL_MAP_DEPTH = .8;
	RIM = .16;
	RIM_TINT = .7;
	EMISSION = aura*.42;
}
