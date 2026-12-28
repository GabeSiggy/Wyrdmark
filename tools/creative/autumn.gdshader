shader_type spatial;
render_mode cull_disabled, unshaded;

// Local metres along the blade and across its fold. Filter fine veins at distance.
void fragment() {
	float span = abs(UV.y);
	float aa = max(fwidth(UV.y),0.0001);
	float spine = 1.0-smoothstep(.0006,.0013+aa,span);
	float branch = abs(mod(UV.x-span*.93+.011,.022)-.011);
	float veins = (1.0-smoothstep(.0001,.0008+aa,branch)) * (1.0-smoothstep(.001,.006,aa));
	float rim = smoothstep(.016,.057,span);
	float light = .52+.45*abs(dot(NORMAL,normalize(vec3(.45,.7,.52))));
	ALBEDO = COLOR.rgb * (light-.3*rim) + vec3(.21,.105,.013)*(spine+.45*veins);
}
