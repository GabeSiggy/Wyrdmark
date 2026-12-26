shader_type spatial;
// Open land. The mesh colour says what grows there: green is grass, brown is earth, blue-grey is
// rock and near-white is snow. Steep places are always rock. Pebbles and tufts poke through first,
// because the scans' own heights decide who wins where two kinds meet.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/scenery/scan.gdshaderinc"

uniform sampler2D grass_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_h : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_h : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 grass_average = vec3(0.3);
uniform vec3 earth_average = vec3(0.2);
uniform vec3 rock_average = vec3(0.2);
uniform vec3 sizes = vec3(2.0, 1.6, 4.0);
uniform float wet : hint_range(0.0, 1.0) = 0.0;
varying vec3 world_pos;
varying vec3 way;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 tint = to_linear(COLOR.rgb);
	vec3 up_way = normalize(way);
	float far = smoothstep(30.0, 140.0, -VERTEX.z);
	vec2 slow = slow_noise(grain, world_pos);
	// What the colour asks for.
	float green = smoothstep(-0.02, 0.05, COLOR.g - COLOR.r);
	float blue = smoothstep(-0.03, 0.03, COLOR.b - COLOR.r);
	float bright = smoothstep(0.42, 0.52, COLOR.b) * blue;
	float steep = smoothstep(0.80, 0.62, up_way.y);
	vec2 at = world_pos.xz;
	vec2 turned = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at;

	// Two sizes of each picture, turned against each other, hide the repeat.
	vec3 gc = mix(texture(grass_c, at / sizes.x).rgb, texture(grass_c, turned / (sizes.x * 3.7)).rgb, 0.35 + 0.4 * far);
	vec3 ec = mix(texture(earth_c, turned / sizes.y).rgb, texture(earth_c, at / (sizes.y * 4.3)).rgb, 0.3 + 0.4 * far);
	float eh = texture(earth_h, turned / sizes.y).r;
	vec2 gn = texture(grass_n, at / sizes.x).rg * 2.0 - 1.0;
	vec2 en = texture(earth_n, turned / sizes.y).rg * 2.0 - 1.0;
	en = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * vec2(en.x, -en.y);
	en.y = -en.y;

	// Rock is laid on from three sides; far away it is read ten times larger, so mountains keep detail.
	vec3 w = pow(abs(up_way), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = world_pos / sizes.z;
	vec3 q = world_pos / (sizes.z * 11.0);
	vec3 rc = texture(rock_c, vec2(p.z, -p.y)).rgb * w.x + texture(rock_c, p.xz).rgb * w.y + texture(rock_c, vec2(p.x, -p.y)).rgb * w.z;
	vec3 rf = texture(rock_c, vec2(q.z, -q.y)).rgb * w.x + texture(rock_c, q.xz).rgb * w.y + texture(rock_c, vec2(q.x, -q.y)).rgb * w.z;
	float rh = texture(rock_h, vec2(p.z, -p.y)).r * w.x + texture(rock_h, p.xz).r * w.y + texture(rock_h, vec2(p.x, -p.y)).r * w.z;
	vec2 nx = mix(texture(rock_n, vec2(p.z, -p.y)).rg, texture(rock_n, vec2(q.z, -q.y)).rg, 0.35 + far * 0.6) * 2.0 - 1.0;
	vec2 ny = mix(texture(rock_n, p.xz).rg, texture(rock_n, q.xz).rg, 0.35 + far * 0.6) * 2.0 - 1.0;
	vec2 nz = mix(texture(rock_n, vec2(p.x, -p.y)).rg, texture(rock_n, vec2(q.x, -q.y)).rg, 0.35 + far * 0.6) * 2.0 - 1.0;
	vec3 rock_lean = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
	rc = mix(rc, rf, 0.3 + 0.5 * far);

	float k_grass = green * (1.0 - blue) * (1.0 - steep);
	float k_rock = max(blue, steep);
	float k_earth = max(1.0 - k_grass - k_rock, 0.0);
	vec3 tall = vec3(k_grass + 0.45 * luma(gc), k_earth + 0.4 * eh, k_rock + 0.45 * rh) * step(vec3(0.02), vec3(k_grass, k_earth, k_rock));
	float top = max(max(tall.x, tall.y), tall.z) - 0.22;
	vec3 b = max(tall - top, vec3(0.0));
	b /= b.x + b.y + b.z;

	vec3 bare = mix(tint, vec3(luma(tint)) * vec3(0.96, 1.0, 1.06), smoothstep(0.0, 0.5, steep) * (1.0 - blue) * 0.7);
	vec3 c = dye(gc, grass_average, tint, 0.15, 0.85) * mix(vec3(1.0), vec3(0.6, 0.68, 0.62), smoothstep(0.45, 0.65, texture(grain, world_pos.xz * 0.0061).g)) * b.x + dye(ec, earth_average, tint, 0.2, 0.6) * b.y + dye(rc, rock_average, bare, 0.75, 0.85) * b.z;
	float rough = 0.95 * b.x + 0.88 * b.y + 0.82 * b.z;
	float bump = 1.0;
	float low = 0.5 * b.x + eh * b.y + rh * b.z;
	// Snow fills the hollows and leaves sharp rock standing out.
	float snow = bright * smoothstep(0.35, 0.6, up_way.y * 0.55 + (1.0 - rh) * 0.35 + (slow.y - 0.5) * 0.3);
	c = mix(c, tint * mix(0.9, 1.08, slow.y), snow);
	rough = mix(rough, 0.6, snow);
	c *= mix(0.75, 1.22, slow.x) * mix(0.88, 1.12, slow.y);
	weather(c, rough, bump, grain, world_pos, up_way.y, low, slow, wet * (1.0 - far), 0.0, 0.25 * b.z * (1.0 - bright), 0.0);
	float cloud = smoothstep(0.42, 0.62, texture(grain, drift(world_pos.xz, 2.2, scenery_time) * 0.007).g);
	c *= 1.0 - 0.42 * cloud * scenery_clouds;
	vec3 lean = vec3(gn.x, 0.0, -gn.y) * b.x * 0.8 + vec3(en.x, 0.0, -en.y) * b.y + rock_lean * b.z * mix(1.3, 1.9, far);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up_way + lean * bump * (1.0 - 0.6 * snow)), 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
