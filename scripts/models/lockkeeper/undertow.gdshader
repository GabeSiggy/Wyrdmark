shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float strength = 0.0;
uniform float travel = 0.0;
varying vec2 local_pos;
varying vec2 water_pos;

void vertex() {
	// -Z points into the current. The front half metre curls outwards.
	local_pos = VERTEX.xz + vec2(0., 2.35);
	water_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	float lag = local_pos.y;
	float rib = abs(local_pos.x) - (0.26 + max(0.,lag)*0.23);
	float height = exp(-rib*rib*14.) * (1.-smoothstep(0.,4.7,lag));
	float chop = textureLod(grain,water_pos*.65,0.).g;
	VERTEX.y += strength * height * (0.09 + 0.24*chop) * smoothstep(-0.55,0.,lag);
}
void fragment() {
	float lag = local_pos.y;
	vec2 p = water_pos * vec2(.53,.76);
	float a = texture(grain, p + vec2(.0, travel*.06)).r;
	float b = texture(grain, p*3.1 - travel*.08).g;
	float c = texture(grain, p*8.3).r;
	float chop = a*.43 + b*.37 + c*.2;
	float rib = abs(local_pos.x + (a-.5)*.36) - (.26 + max(0.,lag)*.23);
	float fold = exp(-rib*rib*10.);
	float trail = 1.-smoothstep(-.24,.22,rib);
	float cover = mix(.23*trail, 1., fold);
	float fade = smoothstep(-.6,.04,lag) * (1.-smoothstep(1.,5.1,lag));
	fade *= 1.-smoothstep(travel,travel+.5,lag);
	float froth = smoothstep(.32,.72,chop+fold*.12);
	ALBEDO = mix(vec3(.023,.104,.124),vec3(.62,.80,.79),froth);
	ROUGHNESS = mix(.13,.52,froth);
	EMISSION = vec3(.21,.31,.33) * froth;
	ALPHA = strength * cover * fade * smoothstep(.17,.51,chop);
}
