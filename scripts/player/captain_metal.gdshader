shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flecks : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color;
uniform float scale_m;
uniform float metal;
uniform float rough;
uniform float depth;
uniform int slot;
uniform int family;
uniform bool standard_kit;
uniform bool pistol;
uniform bool worn;
varying vec3 p;
varying vec3 axis;

void vertex() {
	p = VERTEX;
	axis = NORMAL;
}

float patch_at(vec3 center, vec3 size) {
	return 1.0-smoothstep(0.38,1.0,length((p-center)/size));
}

void fragment() {
	// Local metres keep the brass and the grip fixed to the moving weapon.
	vec3 w = pow(abs(axis),vec3(5.0));
	w /= max(0.001,w.x+w.y+w.z);
	vec3 q = p*scale_m;
	if (slot==41) { q *= vec3(1.75,0.32,1.75); }
	if (slot==44 && pistol) { q *= vec3(1.7,1.7,0.36); }
	if (slot==43) { q *= vec3(1.8,1.8,0.36); }
	vec3 o = texture(orm,q.zy).rgb*w.x + texture(orm,q.xz).rgb*w.y + texture(orm,q.xy).rgb*w.z;
	vec3 g = texture(grain,q.zy).rgb*w.x + texture(grain,q.xz).rgb*w.y + texture(grain,q.xy).rgb*w.z;
	vec2 x = texture(relief,q.zy).rg*2.0-1.0;
	vec2 y = texture(relief,q.xz).rg*2.0-1.0;
	vec2 z = texture(relief,q.xy).rg*2.0-1.0;
	vec3 grad = vec3(0,x.y,x.x)*w.x + vec3(y.x,0,y.y)*w.y + vec3(z,0)*w.z;
	vec2 marks = texture(flecks,(p.xy+p.z*vec2(.7,-.85))*1.73).rg;
	vec3 base = tint.rgb * clamp(0.64 + g.g*1.1 + (o.r-.8)*.7,.34,1.38);
	float r = rough + (o.g-0.5)*.34;
	float m = metal;
	if (standard_kit && (slot==44 || slot==45)) {
		base = mix(base,pow(max(COLOR.rgb,vec3(.001)),vec3(2.2)),.6);
	}
	// Ground along the tool axis. Fade the finest striations at gameplay distance.
	if (slot==41 || slot==44) {
		float cut = (p.x+(pistol?p.y:p.z)*.8)*3100.0;
		float stroke = sin(cut)*(1.0-smoothstep(.6,3.0,fwidth(cut)));
		r += .065*stroke;
		base *= .87+stroke*.085;
	}
	float patches = smoothstep(.23,.78,marks.g);
	base *= mix(.70,1.13,patches);
	r += .14*(.5-patches);
	if (slot==46 && worn) {
		float patina = (1.0-smoothstep(.28,.59,marks.g))*.6;
		base = mix(base,vec3(.047,.077,.057),patina);
		r += patina*.37;
		m -= patina;
	}
	if (slot==45) {
		float stripe = fract(p.y*40.0+atan(p.x,p.z)*.15915);
		base *= .38+.62*smoothstep(.0,.12,min(stripe,1.0-stripe));
		grad.y += 1.4*(stripe-.5)*(1.0-smoothstep(.0,.14,min(stripe,1.0-stripe)));
	}
	if (slot==43) {
		// Long walnut pores, bending around the grip.
		float v = (p.y-0.09+p.z*.076)*mix(.22,1.0,smoothstep(-.02,.09,p.y))+p.x*.39;
		float line = v*1290.0 + sin(p.z*27.0)*2.1 + g.r*6.5;
		float pore = pow(.5+.5*sin(line),5.0)*(1.0-smoothstep(.55,2.8,fwidth(line)));
		base *= 1.1-.38*pore;
		r += .11*pore;
	}
	if (worn && pistol) {
		// Powder stain, impact on the stock and a polished latch.
		float soot = patch_at(vec3(.022,.146,-.018),vec3(.054,.039,.064));
		base *= 1.0-.76*soot;
		r += .37*soot;
		m *= 1.0-soot;
		float carbon = smoothstep(.26,.32,-p.z)*(.82-.39*patches);
		base *= 1.0-carbon;
		r += carbon*.25;
		if (slot==43) {
			float dent = patch_at(vec3(-.020,.093,-.103),vec3(.008,.008,.017));
			base *= 1.0-.54*dent;
			grad.y += dent*(p.y-.093)*200.0;
		}
		if (slot==46) {
			float rub = patch_at(vec3(.029,.175,.016),vec3(.018,.033,.031));
			r -= .18*rub;
			base *= 1.0+.4*rub;
		}
	} else if (worn && family!=5) {
		float rub = patch_at(vec3(.008,.035,.014),vec3(.046,.082,.045));
		float seam = (1.0-smoothstep(.002,.019,abs(p.y-.108)))*patches;
		float contact = 0.0;
		if (family==2) {
			contact = smoothstep(.225,.268,abs(p.x))*abs(axis.x);
		} else if (family==4) {
			contact = patch_at(vec3(.016,.55,.025),vec3(.065,.048,.045));
		} else if (slot==41) {
			contact = smoothstep(.34,.84,p.y)*(.3+.7*patches);
		}
		base *= 1.0+.17*rub+.34*contact-.44*seam;
		r += .24*seam-.13*rub-.14*contact;
		m *= 1.0-.45*seam;
	} else if (worn) {
		float thumb = patch_at(vec3(-.014,.088,.016),vec3(.05,.066,.031));
		r -= .16*thumb;
		base *= 1.0+.24*thumb;
		float salt = patch_at(vec3(.006,.128,.043),vec3(.041,.031,.029))*smoothstep(.43,.75,o.g+g.r*.42);
		salt = max(salt,patch_at(vec3(-.103,.015,.06),vec3(.022,.038,.024))*smoothstep(.45,.72,marks.g));
		base = mix(base,vec3(.39,.44,.38),salt*.8);
		m *= 1.0-salt;
		r += .44*salt;
		if (slot==46) {
			float nick = patch_at(vec3(.16,.15,.009),vec3(.013,.003,.012));
			r += .20*nick;
			grad.y += nick*1.6;
			base *= 1.0-.58*nick;
		}
	}
	NORMAL = normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*(axis+depth*(grad-axis*dot(axis,grad))));
	ALBEDO = base;
	METALLIC = m;
	ROUGHNESS = clamp(r,.14,.93);
	AO = mix(1.0,o.r,.55);
}
