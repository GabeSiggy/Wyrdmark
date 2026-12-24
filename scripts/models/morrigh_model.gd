class_name MorrighModel
extends CharacterModel
## Morrigh the Rune-Eater: a tall, starved hag in tattered robes who floats above the floor.
## Her skull face has a hinged jaw, her long arms end in claws, and stolen runes circle her.
## Tells (models spec V9, V10): for Devour she throws her arms wide, her jaw gapes and the
## room is dragged into her mouth (DevourVortex); she flicks a claw for Rune-Hex.

const BONE := Color(0.82, 0.78, 0.68)
const HOOD := Color(0.16, 0.08, 0.2)
const GLOW := Color(0.85, 0.4, 1.0)

var orbit_speed: float = 0.8
var orbit_radius: float = 1.5
var _orbit: Node3D
var _maw_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _vortex: DevourVortex = null


func build(robe: Color) -> MorrighModel:
	body_material = CharacterModel.mat(robe)
	floats = true
	var bone := CharacterModel.mat(BONE)
	var hood := CharacterModel.mat(HOOD)
	var rag := CharacterModel.mat(robe.darkened(0.4))
	_eye_mat = CharacterModel.mat(GLOW, 4.0)
	# Robe, flared at the hem, with torn strips hanging down.
	part(null, CharacterModel.rod(1.0, 0.32, 2.1, 14), Vector3(0, 1.05, 0), body_material)
	for i in 10:
		var a := TAU * i / 10.0
		part(null, CharacterModel.box(Vector3(0.32, 0.9, 0.05)), Vector3(cos(a) * 0.85, 0.05, sin(a) * 0.85), rag, Vector3(randf_range(-15, 15), -rad_to_deg(a) + 90, 0))
	var torso := joint(&"torso", null, Vector3(0, 2.05, 0))
	part(torso, CharacterModel.rod(0.3, 0.38, 0.8), Vector3(0, 0.35, 0), body_material)
	# Ribs showing through the rags.
	for i in 3:
		part(torso, CharacterModel.box(Vector3(0.5 - i * 0.08, 0.05, 0.08)), Vector3(0, 0.25 + i * 0.15, -0.3), bone)
	# Head: skull face under a deep hood, a hinged jaw and a glowing maw behind it.
	var head := joint(&"head", torso, Vector3(0, 0.95, -0.05))
	part(head, CharacterModel.ball(0.3), Vector3(0, 0.05, 0), bone)
	part(head, CharacterModel.ball(0.42, 0.7), Vector3(0, 0.12, 0.08), hood)
	for side in [-1.0, 1.0]:
		part(head, CharacterModel.ball(0.06), Vector3(0.11 * side, 0.08, -0.27), _eye_mat)
		# Long grey hair down the back.
		part(head, CharacterModel.box(Vector3(0.1, 1.2, 0.05)), Vector3(0.18 * side, -0.5, 0.3), CharacterModel.mat(Color(0.55, 0.55, 0.6)), Vector3(10, 0, 6 * side))
	_maw_mat = CharacterModel.mat(Color(0.25, 0.05, 0.3), 0.5)
	part(head, CharacterModel.ball(0.16), Vector3(0, -0.12, -0.18), _maw_mat)
	var jaw := joint(&"jaw", head, Vector3(0, -0.08, 0.05))
	part(jaw, CharacterModel.box(Vector3(0.34, 0.09, 0.38)), Vector3(0, -0.06, -0.2), bone)
	for i in 4:
		part(jaw, CharacterModel.box(Vector3(0.04, 0.08, 0.04)), Vector3(-0.12 + i * 0.08, 0.0, -0.36), bone)
	marker(&"mouth", head, Vector3(0, -0.12, -0.45))
	# Long thin arms with claws.
	for side in [-1.0, 1.0]:
		var arm := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(0.42 * side, 0.65, 0), Vector3(10, 0, 12 * side))
		part(arm, CharacterModel.ball(0.14), Vector3.ZERO, body_material)
		limb(arm, 1.7, 0.09, 0.07, bone)
		part(arm, CharacterModel.rod(0.16, 0.12, 0.6, 8), Vector3(0, -0.45, 0), rag)
		var hand := joint(&"hand_l" if side < 0 else &"hand_r", arm, Vector3(0, -1.7, 0))
		for i in 3:
			part(hand, CharacterModel.rod(0.035, 0.0, 0.45, 4), Vector3(-0.08 + i * 0.08, -0.2, -0.05), bone, Vector3(15, 0, (i - 1) * 12))
	# Stolen runes circling her.
	_orbit = Node3D.new()
	add_child(_orbit)
	_orbit.position.y = 2.3
	var rune_mat := CharacterModel.mat(GLOW, 3.0)
	for i in 6:
		var a := TAU * i / 6.0
		part(_orbit, CharacterModel.box(Vector3(0.22, 0.34, 0.04)), Vector3(cos(a), sin(i * 1.7) * 0.25, sin(a)), rune_mat, Vector3(0, -rad_to_deg(a), 0))
	return self


## Devour (3s cast): arms flung wide, jaw gaping, the room pulled into her mouth.
func devour_inhale(seconds: float, room_radius: float) -> void:
	_sound("devour_inhale")
	pose(&"devour", {
		&"arm_l": Vector3(-35, 0, -95),
		&"arm_r": Vector3(-35, 0, 95),
		&"head": Vector3(-28, 0, 0),
		&"jaw": Vector3(50, 0, 0),
		&"torso": Vector3(-14, 0, 0),
	}, 0.6)
	_stop_vortex()
	var level := get_parent().get_parent()
	if level != null:
		_vortex = DevourVortex.start(level, get_parent() as Node3D, markers[&"mouth"], room_radius, seconds)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "orbit_speed", 7.0, seconds)
	tw.tween_property(self, "orbit_radius", 0.4, seconds)
	tw.tween_property(_maw_mat, "emission_energy_multiplier", 6.0, seconds)
	tw.tween_property(_eye_mat, "emission_energy_multiplier", 9.0, seconds)


## The jaw snaps shut on what she ate.
func devour_snap() -> void:
	_sound("slam")
	strike(&"devour_snap", {
		&"arm_l": Vector3(-70, 0, 35),
		&"arm_r": Vector3(-70, 0, -35),
		&"head": Vector3(15, 0, 0),
		&"jaw": Vector3(0, 0, 0),
		&"torso": Vector3(18, 0, 0),
	}, 0.08, 0.6)
	_calm()


## Throwing the eaten ability back: claws thrust at the target.
func spit_back() -> void:
	strike(&"spit", {
		&"arm_l": Vector3(-95, 0, 15),
		&"arm_r": Vector3(-95, 0, -15),
		&"jaw": Vector3(40, 0, 0),
		&"head": Vector3(10, 0, 0),
	}, 0.1, 0.4)


func hex_flick() -> void:
	strike(&"hex", {&"arm_r": Vector3(-100, 0, -10)}, 0.1, 0.15)


func gorge() -> void:
	strike(&"gorge", {&"jaw": Vector3(45, 0, 0), &"head": Vector3(-20, 0, 0), &"arm_l": Vector3(-60, 0, -60), &"arm_r": Vector3(-60, 0, 60)}, 0.15, 0.7)


func melee_swing() -> void:
	hex_flick()


func cancel_tells() -> void:
	_stop_vortex()
	_calm()
	relax(0.3)


func _calm() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "orbit_speed", 0.8, 0.8)
	tw.tween_property(self, "orbit_radius", 1.5, 0.8)
	tw.tween_property(_maw_mat, "emission_energy_multiplier", 0.5, 0.5)
	tw.tween_property(_eye_mat, "emission_energy_multiplier", 4.0, 0.5)


func _stop_vortex() -> void:
	if _vortex != null and is_instance_valid(_vortex):
		_vortex.stop()
	_vortex = null


func _process(delta: float) -> void:
	super._process(delta)
	_orbit.rotation.y += orbit_speed * delta
	_orbit.scale = Vector3(orbit_radius, 1.0, orbit_radius)


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	match id:
		&"devour_inhale":
			devour_inhale(float(info.get("seconds", 3.0)), float(info.get("radius", 16.0)))
		&"devour_snap":
			devour_snap()
		&"spit_back":
			spit_back()
		&"hex_flick":
			hex_flick()
		&"gorge":
			gorge()
		_:
			return super.play_tell(id, info)
	return true
