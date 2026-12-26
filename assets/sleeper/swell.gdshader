shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 place;
varying float crest;

float height_at(vec2 p) {
	float t = TIME;
	float chop = textureLod(grain,p*0.031+vec2(-0.042,0.011)*t,0.0).r;
	return 0.26*sin(p.x*0.85+p.y*0.26-1.68*t+chop*3.1) +
		0.145*sin(p.x*1.6-p.y*0.62-2.1*t+chop*4.0) +
		0.07*sin(p.y*2.7+t+chop*5.0);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	crest = height_at(place.xz);
	VERTEX.y += crest;
	place.y += crest;
}

void fragment() {
	vec2 p = place.xz;
	vec2 wind = vec2(0.33,-0.17)*TIME;
	vec2 ripple = texture(grain,(p-wind)*0.37).rg+texture(grain,(p+wind)*0.18).rg-1.0;
	ripple += (texture(grain,p*1.65-0.4*wind).gb-0.5)*0.67;
	float h = height_at(p);
	vec2 slope = (h-vec2(height_at(p+vec2(0.09,0)),height_at(p+vec2(0,0.09))))/0.09;
	vec3 n = normalize(vec3(slope.x+0.52*ripple.x,1.0,slope.y+0.52*ripple.y));
	NORMAL = normalize(mat3(VIEW_MATRIX)*n);
	float froth = texture(grain,(p-0.3*wind)*0.42).r;
	float foam = smoothstep(0.54,0.735,crest+froth*0.28);
	float lace = texture(grain,p*0.79+0.33*wind).r;
	foam = max(foam,smoothstep(0.26,0.6,h)*smoothstep(0.53,0.79,lace+0.08*froth));
	float fresnel = pow(1.0-max(dot(NORMAL,VIEW),0.0),3.0);
	vec3 deep = mix(vec3(0.007,0.013,0.026),vec3(0.027,0.042,0.065),smoothstep(-0.15,0.46,h));
	ALBEDO = mix(deep, vec3(0.53,0.59,0.66),foam);
	EMISSION = vec3(0.043,0.058,0.084)*fresnel + deep*0.3;
	ROUGHNESS = 0.26+0.48*foam;
	SPECULAR = 0.38;
}
