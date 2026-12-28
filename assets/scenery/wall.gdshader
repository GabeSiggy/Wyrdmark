shader_type spatial;
// A scanned wall. The flat sheet is pushed out where the scan is high, so stones really stand out
// and catch the light. `place` says where this piece sits in a longer wall, in metres.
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
uniform float dyed = 0.6;
uniform float bump = 1.2;
uniform float push = 0.16;
uniform float moss = 0.0;
uniform float damp = 0.5;
uniform float wet = 0.0;
instance uniform vec4 place = vec4(0.0, 0.0, 4.0, 4.0);
instance uniform vec4 colour = vec4(1.0);
#include "res://assets/scenery/sluice.gdshaderinc"
instance uniform vec4 sluice_fault = vec4(0.0);
varying vec2 at;
varying vec3 world_pos;

void vertex() {
	// The sheet is one metre square; place.zw is this piece's real width and height.
	vec2 here = place.xy + vec2(UV.x * place.z, (1.0 - UV.y) * place.w);
	at = vec2(here.x, -here.y) / metres;
	float h = textureLod(relief, at, 1.0).r;
	// Big slow bulges on top of the stones: old walls are never flat.
	h += (textureLod(grain, here * 0.05, 0.0).r - 0.5) * 0.9;
	VERTEX.z += h * push;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// colour.a is how ragged the top is, in metres.
	float x = at.x * metres;
	float y = -at.y * metres;
	float notch = texture(grain, vec2(floor(x / 0.7) * 0.137, 0.3)).r * 0.7 + texture(grain, vec2(x * 0.3, 0.7)).g * 0.3;
	if (colour.a > 0.0 && y > place.y + place.w - colour.a * smoothstep(0.3, 0.75, notch) - 0.02) {
		discard;
	}
	vec3 c = texture(picture, at).rgb;
	vec3 o = texture(orm, at).rgb;
	float low = texture(relief, at).r;
	vec2 slow = slow_noise(grain, world_pos);
	c = dye(c, average, to_linear(colour.rgb), gray, dyed);
	c *= mix(0.72, 1.25, slow.x) * mix(0.88, 1.12, slow.y);
	float rough = o.g;
	float depth = bump;
	weather(c, rough, depth, grain, world_pos, 0.0, low, slow, wet, damp, moss, 0.0);
	if (sluice_fault.w > 0.0) {
		vec3 glow;
		sluice_surface(world_pos, sluice_fault, slow, low, grain, c, rough, glow);
		EMISSION = glow;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL_MAP = texture(bumps, at).rgb;
	NORMAL_MAP_DEPTH = depth;
}
