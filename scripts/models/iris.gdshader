shader_type spatial;
uniform bool storm;
uniform bool human;
uniform float lid = 0.;

uniform float focus_energy = 1.6;

void fragment(){
	vec2 p = vec2(abs(UV.x),UV.y);
	vec2 center = storm ? vec2(3.17,-1.48) : vec2(19.12,1.58);
	vec2 d = p-center;
	bool eye = !storm || (abs(d.y)<1.84 && abs(d.x)<1.76);
	if (!eye) {
		// Lightning that shares the eye surface stays lit through blinks.
		ALBEDO = vec3(0.);
		EMISSION = vec3(.19,.87,2.1);
		ROUGHNESS = .4;
	} else {
		d.y += storm ? .09 : 0.;
		float r = length(d);
		float iris = 1.-smoothstep(.53,.67,r);
		float pupil = 1.-smoothstep(.22,.32,length(d*(storm ? vec2(1.) : vec2(.58,1.9))));
		float catchlight = 1.-smoothstep(.04,.13,length(d-vec2(.22,.25)));
		float aperture = storm ? .46 : 1.06;
		float rim = 1.-smoothstep(aperture-.14,aperture+.09,abs(d.y+.16*lid)+.19*d.x*d.x+lid*(aperture+.15));
		vec3 tint = storm ? vec3(.12,.51,1.) : vec3(.48,.83,.17)*focus_energy*.6;
		ALBEDO = mix(storm ? vec3(.22,.105,.062) : vec3(.075,.031,.009),vec3(.022),rim);
		EMISSION = rim*(tint*(.17+iris*.86)*(1.-.98*pupil)+vec3(catchlight*2.));
		ROUGHNESS = mix(.58,.23,rim);
		if (human) {
			vec3 eye_color = mix(vec3(.53,.48,.41),vec3(.042,.09,.072),iris)*(1.-pupil);
			ALBEDO = mix(vec3(.16,.068,.04),eye_color,rim);
			EMISSION = vec3(.32*catchlight*rim);
		}
	}
}
