shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool breath;
uniform float offset;

void fragment() {
	vec2 p = vec2(UV.x - 0.5,1.0-UV.y);
	float t = TIME;
	float f;
	if (breath) {
		float h = p.y - 0.19;
		float age = mod(t + 0.0, 8.0) - h * 3.4;
		float life = smoothstep(0.0,0.9,age)*(1.0-smoothstep(2.0,4.8,age));
		vec2 q = vec2(p.x-0.36*h*h, h-0.28*t);
		float noise = texture(grain,q*1.8).r + 0.42*texture(grain,q*5.1).r;
		float radius = 0.014 + max(h,0.0)*0.21;
		float d = (q.x+0.1*h*(noise-0.7))/radius;
		f = exp(-d*d)*smoothstep(-0.06,0.05,h)*(1.0-smoothstep(0.12,0.8,h))*life*noise;
	} else {
		float cloud = texture(grain,vec2(p.x*1.2-t*0.024+offset,p.y*0.55)).r;
		f = 0.17*cloud*smoothstep(0.5,0.16,abs(p.x))*smoothstep(0.48,0.04,abs(p.y-0.36));
	}
	ALBEDO = vec3(1.12,1.09,1.05);
	ALPHA = clamp(f,0.0,0.93);
}
