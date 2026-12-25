// Shared by the scenery shaders. Mesh colours are written in sRGB, like a colour picker shows them.
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
