shader_type spatial;
// Red ribbons as long as rivers, tied in the Great Hawthorn by everyone who ever swore a vow.
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform vec3 dye : source_color = vec3(0.42, 0.02, 0.03);
uniform vec3 moonlight : source_color = vec3(0.75, 0.82, 1.0);

void vertex() {
	// COLOR.r runs from the knot to the loose end, COLOR.g differs for every ribbon.
	float t = TIME * 0.8 + COLOR.g * 30.0;
	float loose = COLOR.r * COLOR.r;
	VERTEX.x += (sin(t + COLOR.r * 5.0) * 2.4 + sin(t * 0.43) * 3.4 + 2.0) * loose;
	VERTEX.z += cos(t * 0.8 + COLOR.r * 4.0) * 1.8 * loose;
	VERTEX.y += abs(sin(t * 0.5)) * 2.6 * loose;
}

void fragment() {
	ALBEDO = dye;
	ROUGHNESS = 0.9;
	// Moonlight shines through thin cloth.
	EMISSION = dye * (0.16 + 0.12 * moonlight) * mix(1.0, 0.55, COLOR.r);
}
