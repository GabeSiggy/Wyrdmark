shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 w = pow(abs(normalize(n)),vec3(4.0));
	w /= max(dot(w,vec3(1.0)),0.001);
	vec2 coord = p.xy * vec2(0.096,0.041);
	vec3 cliff = texture(rock,coord).rgb*w.z + texture(rock,p.zy*0.074).rgb*w.x + texture(rock,p.xz*0.061).rgb*w.y;
	float mottling = texture(grain, p.xz*0.017).r;
	float turf = smoothstep(0.37,0.75,n.y + (mottling-0.5)*0.65) * smoothstep(4.0,25.0,p.y);
	vec3 heath = texture(grass,p.xz*0.067).rgb * vec3(0.72,1.05,0.43);
	float grooves = texture(grain,coord*vec2(1.1,0.12)).r;
	vec3 stone = cliff * vec3(0.54,0.6,0.66) * (0.13+1.25*grooves);
	float seam = 19.0 + 0.145*(p.x-46.0)+sin(p.x*0.1);
	stone *= 1.0 - 0.89*smoothstep(45.0,60.0,p.x)*(1.0-smoothstep(0.0,1.1,abs(p.y-seam)));
	ALBEDO = mix(stone,heath,turf)*(0.42+0.75*mottling);
	float flutes = 0.5+0.5*cos(2.55*(p.x-p.y*0.38+0.009*p.y*p.y));
	ALBEDO *= 1.0 - pow(flutes,2.0)*smoothstep(46.0,68.0,p.x)*(1.0-smoothstep(seam-3.0,seam,p.y))*0.68;
	// Pale runoff follows fixed grooves while streaks travel down them.
	float channels = abs(p.x + 0.24*sin(p.y*0.32) + 36.0);
	channels = min(channels,abs(p.x+11.4+0.19*sin(p.y*0.56)));
	channels = min(channels,abs(p.x-73.4+0.15*sin(p.y*0.35)));
	float run = texture(grain,vec2(p.x*0.55,p.y*0.028+TIME*0.19)).r;
	float trail = (1.0-smoothstep(0.07,0.58,channels))*(0.35+0.65*smoothstep(0.18,0.86,run));
	EMISSION = vec3(0.235,0.275,0.3)*trail*(1.0-smoothstep(18.0,25.0,p.y))*smoothstep(0.0,15.0,p.z)*(1.0-smoothstep(40.0,45.0,p.z));
	ALBEDO *= 0.75+0.5*texture(grain,p.xy*0.43).r;
	ROUGHNESS = mix(0.42,0.92,smoothstep(0.0,12.0,p.y));
}
