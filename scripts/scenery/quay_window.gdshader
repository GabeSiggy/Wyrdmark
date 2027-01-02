shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float watch;
uniform float hour;
void fragment(){
	vec2 p = UV-vec2(0.5);
	float drift = 0.36*sin(hour*0.55)*(1.0-watch);
	float grain = fract(sin(dot(floor(UV*170.),vec2(21.7,117.3)))*421.8);
	vec2 q = vec2(p.x-drift,p.y+0.025*sin(hour*1.5));
	float head = length((q+vec2(0.0,0.08))*vec2(1.28,1.0))-0.114;
	float torso = length((q-vec2(0.,0.38))*vec2(1.5,0.85))-0.32;
	float neck = length((q-vec2(0.,0.044))*vec2(1.4,0.7))-0.083;
	float shape = 1.-smoothstep(-0.015,0.033,min(neck,min(head,torso)));
	float cells = abs(fract(6.*p.x+5.*p.y)-0.5);
	cells = min(cells,abs(fract(6.*p.x-5.*p.y)-0.5));
	vec3 amber = mix(vec3(1.7,0.53,0.115),vec3(0.33,0.88,1.05),watch);
	ALBEDO = amber*(1.0-0.83*shape)*(0.82+0.17*grain)*(1.05-length(p))*(0.55+0.45*smoothstep(0.0,0.043,cells));
}
