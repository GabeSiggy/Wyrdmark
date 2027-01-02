class_name WeaponFx
extends Node3D
## Everything about a weapon that isn't its shape (weapons spec W2 to W6): runes that light up with
## the Rune Slate, a trail behind each swing, pieces that turn and open, drifting particles and hits.
## ClassModel makes one for the weapon the player carries. WeaponLook holds its numbers.

const SLOTS := 3
## Glow of a rune slot: empty, carved, and all three carved.
const RUNE_GLOW := Vector3(0.0, 1.1, 1.7)
const EMPTY_RUNE := Color(0.05, 0.05, 0.06)
## The see-through edge of a blade: how much shows at rest and in a swing.
const VEIL := Vector2(0.05, 0.55)
## Extra trail points between two frames, so a fast swing draws a curve and not a corner.
const SMOOTH := 7
## Hits can land this long after the swing began: a thrown stone needs time to fly.
const HIT_WINDOW := 1.2
## Hits show on the near side of the enemy, this far from its middle, in metres.
const NEAR_SIDE := 0.6
const TRAIL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 glow : source_color;
uniform vec4 edge : source_color;
uniform int style;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	// UV.x: 0 = now, 1 = gone. UV.y: 0 = near the hand, 1 = the tip.
	float age = UV.x;
	float n = noise(vec2(UV2.x * 5.0, UV.y * 9.0 + TIME * 2.0));
	float fine = noise(vec2(UV2.x * 3.0, UV.y * 46.0));
	float body = 1.0 - age;
	if (style == 0) { body *= smoothstep(age * 1.1 - 0.2, age * 1.1 + 0.25, n); }              // ghost: torn away
	else if (style == 1) { body *= 0.25 + 1.2 * step(0.60 + 0.3 * age, fine); }                // scrap: scratches of hot metal
	else if (style == 2) { body *= 0.45 + 0.55 * sin(UV.y * 20.0 - UV2.x * 9.0 + n * 4.0); }   // water: ripples
	else if (style == 3) { body *= 0.4 + 0.8 * fine * n; }                                     // leaf: soft strands
	else if (style == 4) { body *= smoothstep(0.35 + age * 0.5, 0.75, n) * 1.3; }              // bone: smoke
	else if (style == 5) { body *= step(0.5 + 0.35 * age, noise(vec2(UV2.x * 16.0, UV.y * 7.0))); } // ink: broken strokes
	else if (style == 9) { body *= 0.3 + step(0.55,fract(UV2.x*10.0)); }
	else if (style == 10) { body *= 0.6 + 0.5*cos(UV.y*12.57); }
	else if (style == 11) { body *= 0.55 + 0.55*sin(UV.y*19.0-age*12.0); }
	else if (style == 12) { body *= 0.45 + 0.8*step(0.58,fine+age*0.15); }
	else if (style == 31) { body *= 0.16 + smoothstep(0.58,0.86, n + 0.26*cos(24.0*UV.y+age*9.0)); } // cinders in broken ribs
	else if (style == 32) { body *= step(0.25,abs(UV.y-0.56)+0.12*fine) * (0.4+fine); } // split
	else if (style == 33) { body *= pow(abs(cos(15.7*UV.y/(1.0+age))),5.0); } // sun rays
	else if (style == 34) { body *= 0.2+0.8*abs(sin(12.0*UV.y+3.0*sin(age*6.0))); } // rolling wake
	else if (style == 35) { body *= smoothstep(0.68,0.92,abs(cos(6.28*UV.y+age*3.14))); } // twin arcs
	else if (style == 36) { body *= 0.12+smoothstep(0.68,0.95,cos(19.0*UV.y-age*12.0)); } // jade comb
	else if (style == 37) { body *= smoothstep(0.2,0.6,UV.y-age*0.75+fine*0.22); } // narrowing cut
	else if (style >= 14) {
		float bands = 2.0 + mod(float(style), 5.0);
		float speed = float(style) * 0.6;
		body *= 0.32 + 0.78 * pow(0.5 + 0.5*cos(UV.y*6.283*bands - age*speed + n), 2.0);
	}
	else if (style == 13) { body *= 0.22 + pow(0.5 + 0.5*cos(UV.y*18.85 + sin(age*9.0)*2.0), 3.0); }
	else { body *= 0.2 + 1.6 * step(0.66, noise(vec2(UV2.x * 7.0 + TIME * 30.0, UV.y * 11.0))); } // storm: forks
	float tip = smoothstep(0.80, 0.98, UV.y) * (1.0 - age);
	float lead = smoothstep(0.15, 0.0, age);
	ALBEDO = mix(glow.rgb, edge.rgb, clamp(tip * 0.8 + lead * 0.35, 0.0, 1.0));
	ALPHA = clamp(body * smoothstep(0.0, 0.7, UV.y) * 0.8 + tip * 0.7, 0.0, 0.92) * smoothstep(1.0, 0.75, age) * smoothstep(1.0, 0.985, UV.y);
}
"""
const WATER_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.03, 0.26, 0.42, 1.0);
uniform vec4 light : source_color = vec4(0.30, 0.85, 0.95, 1.0);
uniform float surge = 0.0;
void vertex() {
	VERTEX += NORMAL * 0.006 * (1.0 + surge) * sin(TIME * 7.0 + UV.y * 30.0 + UV.x * 18.0);
}
void fragment() {
	float flow = sin(UV.y * 46.0 - TIME * (6.0 + surge * 8.0) + sin(UV.x * 60.0 + TIME * 2.0) * 1.4);
	float foam = smoothstep(0.86, 1.0, flow) + smoothstep(0.80, 1.0, COLOR.r);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = mix(deep.rgb, light.rgb, 0.35 + 0.35 * flow);
	EMISSION = light.rgb * (0.18 + 0.5 * foam + 0.7 * rim) * (0.8 + surge);
	ROUGHNESS = 0.08;
}
"""


## One moment of the trail: where the weapon was, and how long ago.
class Slice:
	var pose: Transform3D
	var age: float = 0.0
	var along: float = 0.0


var look: WeaponLook
var skeleton: Skeleton3D
var runes: Array[Color] = []
## Seconds since the last swing started. A big number means not swinging.
var since_swing: float = 99.0
var hits_shown: int = 0
var _swing_for: float = 0.0
var _bone: int = -1
var _slates: Array[StandardMaterial3D] = [null, null, null]
var _slate_heat: Array[float] = [0.0, 0.0, 0.0]
var _spent_flash: float = 0.0
var _spent_colors: Array[Color] = []
var _veil: StandardMaterial3D
var _water: ShaderMaterial
var _spins: Array[Array] = []
var _angle: float = 0.0
var _open_bone: int = -1
var _jaw_axis: Vector3 = Vector3.RIGHT
var _open: float = 0.0
var _slices: Array[Slice] = []
var _length: float = 0.0
var _mesh := ImmediateMesh.new()
var _trail := MeshInstance3D.new()
var _motes: CPUParticles3D
var _waiting: Array[Array] = []


## `key` is the weapon's part name without "weapon_".
func setup(p_skeleton: Skeleton3D, p_look: WeaponLook, key: String) -> void:
	skeleton = p_skeleton
	look = p_look
	_bone = skeleton.find_bone("weapon")
	for motion: Array in [["spin", 1.0], ["turn", -0.7]]:
		var bone := skeleton.find_bone("%s_%s" % [motion[0], key])
		if bone >= 0:
			_spins.append([bone, motion[1]])
	_open_bone = skeleton.find_bone("open_%s" % key)
	if _open_bone >= 0:
		_jaw_axis = (skeleton.get_bone_global_rest(_open_bone).basis.inverse() * Vector3.RIGHT).normalized()
	var m := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = TRAIL_SHADER
	m.shader = shader
	m.set_shader_parameter(&"glow", look.glow)
	m.set_shader_parameter(&"edge", look.edge)
	m.set_shader_parameter(&"style", look.style)
	_trail.mesh = _mesh
	_trail.material_override = m
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The trail stays where the blade was, so it lives in the world and not on the hero.
	_trail.top_level = true
	add_child(_trail)
	if look.motes > 0:
		var hold := BoneAttachment3D.new()
		skeleton.add_child(hold)
		hold.bone_name = "weapon"
		_motes = WeaponBurst.motes(look)
		_motes.position = Vector3(0, look.motes_at, 0)
		hold.add_child(_motes)


## ClassModel hands over the materials that belong to the weapon. Returns true if it took this one.
func take(m: StandardMaterial3D) -> bool:
	var id := m.resource_name
	if id.begins_with("Slate"):
		m.albedo_color = EMPTY_RUNE
		m.emission_enabled = true
		m.emission_energy_multiplier = 0.0
		_slates[int(id.right(1)) - 1] = m
		return true
	if id == "Veil":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = false
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.albedo_color = Color(look.glow, VEIL.x)
		_veil = m
		return true
	return false


func water() -> ShaderMaterial:
	if _water == null:
		_water = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = WATER_SHADER
		_water.shader = shader
	return _water


# ------------------------------------------------------------ the Rune Slate (W2)

## Show these runes, first carved first. Fewer than before means they were spent.
func set_runes(colors: Array[Color]) -> void:
	if colors == runes:
		return
	if colors.size() < runes.size():
		_spent_colors = runes.duplicate()
		_spent_flash = 1.0
	else:
		for i in range(runes.size(), mini(colors.size(), SLOTS)):
			_slate_heat[i] = 1.0
	runes = colors.duplicate()


func _light_runes(delta: float) -> void:
	_spent_flash = move_toward(_spent_flash, 0.0, delta * 2.5)
	var full := runes.size() >= SLOTS
	for i in SLOTS:
		var m := _slates[i]
		if m == null:
			continue
		_slate_heat[i] = move_toward(_slate_heat[i], 0.0, delta * 2.2)
		if i < runes.size():
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007 - i * 0.7)
			m.emission = runes[i].lerp(Color.WHITE, _slate_heat[i] * 0.7)
			m.emission_energy_multiplier = (RUNE_GLOW.z * (0.75 + 0.35 * pulse) if full else RUNE_GLOW.y) + _slate_heat[i] * 4.0
		elif _spent_flash > 0.0 and i < _spent_colors.size():
			m.emission = _spent_colors[i].lerp(Color.WHITE, _spent_flash)
			m.emission_energy_multiplier = 5.0 * _spent_flash * _spent_flash
		else:
			m.emission_energy_multiplier = RUNE_GLOW.x


# ------------------------------------------------------------ swings and hits (W3, W4)

## A swing started. The trail runs for `seconds`.
func swing(seconds: float) -> void:
	since_swing = 0.0
	_swing_for = seconds


## A blow landed at `at`. It shows when the swing gets there, or at once for something thrown.
func hit(at: Vector3, big: bool) -> void:
	_waiting.append([at, big, 0.0])


## Is a blow of the current swing landing right now? ClassModel holds the swing still for a moment.
func _land(delta: float) -> bool:
	var landed := false
	var left: Array[Array] = []
	for w in _waiting:
		w[2] = float(w[2]) + delta
		if since_swing < look.contact_seconds:
			left.append(w)
		elif since_swing < HIT_WINDOW:
			# Cutting through a whole pack makes one sound, not one for each enemy.
			burst(w[0], w[1], not landed)
			Net.mirror_fx(&"weapon_hit", [w[0], w[1], not landed])
			landed = true
		# Anything else is poison ticking by itself, not this weapon.
	_waiting = left
	return landed and since_swing < look.contact_seconds + 0.15


## The hit effect itself. Friends' copies call it directly.
func burst(at: Vector3, big: bool, heard: bool = true) -> void:
	if not is_inside_tree():
		return
	hits_shown += 1
	var to_me := global_position - at
	to_me.y = 0.0
	at += to_me.limit_length(NEAR_SIDE)
	var way := Vector3.UP
	if _slices.size() > 2:
		way = (_tip(_slices[0].pose) - _tip(_slices[2].pose)).normalized()
	# The new hit looks draw the blow themselves (combat look spec CL20). The sound and the held swing stay.
	if HitLook.style() == HitLook.Style.TODAY:
		WeaponBurst.spawn(get_tree().current_scene, look, at, way, big)
	if heard:
		Sfx.play(get_tree().current_scene, look.hit_sound, at, Sfx.tuning().weapon_hit_volume_db + (3.0 if big else 0.0), 0.1)


func _draw_trail(delta: float) -> void:
	for s in _slices:
		s.age += delta
	_slices = _slices.filter(func(s: Slice) -> bool: return s.age < look.trail_seconds)
	# The wind-up draws nothing: the trail starts when the blow does.
	if since_swing > look.contact_seconds * 0.5 and since_swing < _swing_for:
		var s := Slice.new()
		s.pose = skeleton.global_transform * skeleton.get_bone_global_pose(_bone)
		if not _slices.is_empty():
			var moved := _tip(_slices[0].pose).distance_to(_tip(s.pose))
			# A teleport is not a swing.
			if moved > 5.0:
				_slices.clear()
			else:
				_length += moved
		s.along = _length
		_slices.push_front(s)
	_mesh.clear_surfaces()
	if _slices.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _slices.size() - 1:
		var b := _slices[i]
		var c := _slices[i + 1]
		for k in SMOOTH + (1 if i == _slices.size() - 2 else 0):
			var t := float(k) / SMOOTH
			# Turning the whole weapon between two frames keeps the arc round at any frame rate.
			var pose := b.pose.interpolate_with(c.pose, t)
			var age := lerpf(b.age, c.age, t) / look.trail_seconds
			var along := Vector2(lerpf(b.along, c.along, t), float(_slices.size()))
			_mesh.surface_set_uv(Vector2(age, 0.0))
			_mesh.surface_set_uv2(along)
			# The trail narrows toward the tip's path as it fades.
			_mesh.surface_add_vertex(pose * Vector3(0, lerpf(look.trail_from, look.trail_to, age * 0.6), 0))
			_mesh.surface_set_uv(Vector2(age, 1.0))
			_mesh.surface_set_uv2(along)
			_mesh.surface_add_vertex(_tip(pose))
	_mesh.surface_end()


func _tip(pose: Transform3D) -> Vector3:
	return pose * Vector3(0, look.trail_to, 0)


# ------------------------------------------------------------ every frame

## Called by ClassModel after its animation moved. Returns true when a blow just landed.
func tick(delta: float, casting: float) -> bool:
	since_swing += delta
	var landed := _land(delta)
	_light_runes(delta)
	_draw_trail(delta)
	var strike := clampf(1.0 - since_swing / maxf(_swing_for * 1.6, 0.01), 0.0, 1.0)
	var heat := maxf(strike, casting)
	if _veil != null:
		_veil.albedo_color.a = lerpf(VEIL.x, VEIL.y, maxf(heat, 0.35 if runes.size() >= SLOTS else 0.0))
	if _water != null:
		_water.set_shader_parameter(&"surge", heat)
	if not _spins.is_empty():
		_angle = fmod(_angle + delta * TAU * look.spin * (1.0 + 4.0 * heat), TAU * 10.0)
		for s in _spins:
			var bone: int = s[0]
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, _angle * float(s[1])))
	if _open_bone >= 0:
		_open = move_toward(_open, heat, delta * (9.0 if heat > _open else 3.0))
		if look.jaw_degrees != 0.0:
			skeleton.set_bone_pose_rotation(_open_bone, skeleton.get_bone_rest(_open_bone).basis.get_rotation_quaternion() * Quaternion(_jaw_axis, deg_to_rad(look.jaw_degrees) * _open))
		skeleton.set_bone_pose_scale(_open_bone, Vector3.ONE * lerpf(look.bud, 1.0 + (0.25 if look.bud < 1.0 else 0.0), _open))
	return landed
