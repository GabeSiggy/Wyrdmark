shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D pose : filter_linear_mipmap;
uniform float dissolve = 0.;
uniform float lit = 1.;
uniform float fracture = 0.;
uniform float phase = 0.0;
uniform vec2 wick;
uniform bool echo = false;

void vertex(){
	// Pivot at the submerged feet so the silhouettes sway independently.
	VERTEX.x += fracture*sin(UV.y*43.)*6.;
	VERTEX.x += (1.0-UV.y)*sin(TIME*.49+phase)*1.15;
}
void fragment(){
	float t = mod(TIME + phase + 15., 20.);
	float snuff = echo ? smoothstep(7.,9.,t) - smoothstep(12.,14.5,t) : 0.;
	snuff = max(snuff,dissolve);
	vec4 mask = texture(pose,UV);
	float haze = 1.-smoothstep(.35,.82,UV.y);
	float veil = smoothstep(0.,.22,1.-snuff*1.24-UV.y*.76 + .035*sin(UV.x*19.+TIME));
	float d = length((UV-wick)*vec2(.5,1.));
	float flame = max(1.-smoothstep(.012,.024,d),smoothstep(.25,.75,mask.r))*(.91+.09*sin(4.*TIME+phase));
	ALBEDO = vec3(.019,.036,.037);
	ALBEDO += lit*vec3(15.,6.4,1.15)*(flame+.19*exp(-d*40.));
	ALPHA = max(mask.a, .7*exp(-d*25.))*haze*veil*(echo ? .79 : .97);
}
