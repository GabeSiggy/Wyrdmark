shader_type spatial;
// Scenery built by Sculpt, wearing a photo scan. The mesh colour dyes the scan.
// Flat faces and round things carry their own picture position in metres; rough shapes are
// covered from three sides. Edges of blocks are rounded off and rubbed lighter by the shader.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/scenery/scan.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 average = vec3(0.2);
uniform float metres = 2.0;
uniform float gray = 0.0;
uniform float dyed = 0.7;
uniform float bump = 1.0;
uniform float rough_add = 0.0;
uniform float moss = 0.0;
uniform float damp = 0.0;
uniform float rounding = 0.04;
// 0 = dry, 1 = rain-wet.
uniform float wet : hint_range(0.0, 1.0) = 0.0;
varying vec3 spot;
varying vec3 way;
varying vec3 world_pos;
varying float up;

void vertex() {
	spot = VERTEX;
	way = NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	vec3 c;
	vec3 o;
	float low;
	vec3 n = normalize(NORMAL);
	vec2 slow = slow_noise(grain, world_pos);
	float worn = 0.0;
	float depth = bump;
	vec3 lean = vec3(0.0);
	float shift = COLOR.a;
	if (abs(UV2.x) > 0.0) {
		// Laid flat. The grain of wood runs along the longer side.
		bool turned = UV2.x > UV2.y;
		vec2 at = (turned ? UV.yx : UV) / metres + shift * vec2(7.31, 13.7);
		c = texture(picture, at).rgb;
		o = texture(orm, at).rgb;
		low = texture(relief, at).r;
		// Which way the picture runs across the face.
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		vec3 a = cross(py, n);
		vec3 b = cross(n, px);
		vec3 tu = normalize(a * ux.x + b * uy.x + vec3(1e-9));
		vec3 tv = normalize(a * ux.y + b * uy.y + vec3(1e-9));
		vec2 nm = texture(bumps, at).rg * 2.0 - 1.0;
		lean = turned ? tv * nm.x - tu * nm.y : tu * nm.x - tv * nm.y;
		if (UV2.x > 0.0) {
			// Round the edges off, more where the noise is high.
			float k = rounding * mix(0.5, 1.6, texture(grain, (UV + shift * 9.0) * 0.6).g);
			float r = min(k, min(UV2.x, UV2.y) * 0.22);
			vec2 near = clamp(1.0 - UV / r, 0.0, 1.0);
			vec2 far = clamp(1.0 - (UV2 - UV) / r, 0.0, 1.0);
			vec2 e = far * far - near * near;
			n = normalize(n + (tu * e.x + tv * e.y) * 0.85);
			worn = max(max(near.x, near.y), max(far.x, far.y)) * (1.0 - smoothstep(12.0, 40.0, -VERTEX.z));
		}
	} else {
		vec3 w = pow(abs(normalize(way)), vec3(6.0));
		w /= w.x + w.y + w.z;
		vec3 p = spot / metres;
		vec2 zy = vec2(p.z, -p.y);
		vec2 xz = p.xz;
		vec2 xy = vec2(p.x, -p.y);
		c = texture(picture, zy).rgb * w.x + texture(picture, xz).rgb * w.y + texture(picture, xy).rgb * w.z;
		o = texture(orm, zy).rgb * w.x + texture(orm, xz).rgb * w.y + texture(orm, xy).rgb * w.z;
		low = texture(relief, zy).r * w.x + texture(relief, xz).r * w.y + texture(relief, xy).r * w.z;
		vec2 nx = texture(bumps, zy).rg * 2.0 - 1.0;
		vec2 ny = texture(bumps, xz).rg * 2.0 - 1.0;
		vec2 nz = texture(bumps, xy).rg * 2.0 - 1.0;
		// Ragged sheets: UV.x is 1 + how much is left here; the highest stones stay longest.
		if (UV.x > 0.5 && UV.x - 1.0 < 0.98 && low * 0.8 + 0.1 < 1.0 - smoothstep(0.0, 0.9, UV.x - 1.0)) {
			discard;
		}
		vec3 l = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
		lean = (VIEW_MATRIX * MODEL_MATRIX * vec4(l, 0.0)).xyz;
	}
	c = dye(c, average, to_linear(COLOR.rgb), gray, dyed);
	c *= mix(0.78, 1.2, slow.x) * mix(0.9, 1.1, slow.y);
	c *= 1.0 + worn * 0.35;
	float rough = clamp(o.g + rough_add, 0.05, 1.0);
	weather(c, rough, depth, grain, world_pos, up, low, slow, wet, damp, moss, 0.0);
	float cloud = smoothstep(0.42, 0.62, texture(grain, drift(world_pos.xz, 2.2, scenery_time) * 0.007).g);
	c *= 1.0 - 0.42 * cloud * scenery_clouds;
	NORMAL = normalize(n + lean * depth);
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = o.b;
	SPECULAR = 0.45;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.3;
}
