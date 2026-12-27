// Shared by the scenery shaders.
// How strongly cloud shadows drift over the ground, 0 (none, underground) to 1. Set per place.
global uniform float scenery_clouds;
// Seconds, for the clouds. Set by SceneryAir. Don't use TIME in a shader that also has a `discard`: Godot
// then thinks the shape itself moves, and redraws the shadows of every lamp near it in every frame.
global uniform float scenery_time;

// Mesh colours are written in sRGB, like a colour picker shows them.
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

// Where the wind has carried the clouds and gusts by now. Clouds, grass, leaves and flags all use
// this one wind, so a gust visibly crosses a field.
vec2 drift(vec2 at, float metres_per_second, float time) {
	return at - vec2(0.83, 0.55) * time * metres_per_second;
}
