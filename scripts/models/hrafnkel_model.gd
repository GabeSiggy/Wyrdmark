class_name HrafnkelModel
extends CharacterModel
## Hrafnkel the Unwritten: the drowned first rune-carver, a ghostly jarl in mail and a sea-blue cloak,
## with a long white beard, a pale gold crown and his glowing Unwritten Blade.
## Tells (models spec V11): he raises the blade before Unwritten Blade, lifts a crackling hand
## to the sky for Stormbrand, points at you for Judgment of the Dead and raises both arms for Tidal Crown.

const IRON := Color(0.42, 0.46, 0.5)
const GHOST := Color(0.55, 0.85, 1.0)
const GOLD := Color(0.95, 0.8, 0.35)
const CLOAK := Color(0.12, 0.2, 0.32)

var crown_mat: StandardMaterial3D
var blade_mat: StandardMaterial3D


func build(mail: Color) -> HrafnkelModel:
	body_material = CharacterModel.mat(mail, 0.0, 0.55)
	walk_swing_degrees = 24.0
	var iron := CharacterModel.mat(IRON, 0.0, 0.45)
	var skin := CharacterModel.mat(Color(0.62, 0.72, 0.76), 0.25)
	var cloak := CharacterModel.mat(CLOAK)
	var leather := CharacterModel.mat(Color(0.25, 0.18, 0.12))
	crown_mat = CharacterModel.mat(GOLD, 1.0, 0.3)
	blade_mat = CharacterModel.mat(Color(0.7, 0.88, 1.0), 1.5, 0.2)
	for side in [-1.0, 1.0]:
		var leg := joint(&"leg_l" if side < 0 else &"leg_r", null, Vector3(0.42 * side, 1.45, 0))
		limb(leg, 1.3, 0.3, 0.25, leather)
		part(leg, CharacterModel.rod(0.28, 0.3, 0.6), Vector3(0, -1.0, 0), iron)
		part(leg, CharacterModel.box(Vector3(0.42, 0.25, 0.65)), Vector3(0, -1.33, -0.1), leather)
	var torso := joint(&"torso", null, Vector3(0, 1.4, 0))
	# Long mail coat down to the knees, belt with a gold buckle.
	part(torso, CharacterModel.rod(0.95, 0.72, 1.9, 14), Vector3(0, 0.55, 0), body_material)
	part(torso, CharacterModel.ball(0.82, 1.4), Vector3(0, 1.4, 0), body_material, Vector3.ZERO, Vector3(1.05, 1.0, 0.85))
	part(torso, CharacterModel.rod(0.8, 0.8, 0.2, 14), Vector3(0, 0.7, 0), leather)
	part(torso, CharacterModel.box(Vector3(0.28, 0.22, 0.1)), Vector3(0, 0.7, -0.8), crown_mat)
	# Cloak from the shoulders, with a round brooch.
	part(torso, CharacterModel.box(Vector3(1.9, 2.8, 0.07)), Vector3(0, 0.75, 0.75), cloak, Vector3(-6, 0, 0))
	part(torso, CharacterModel.rod(0.16, 0.16, 0.06), Vector3(-0.6, 1.95, -0.62), crown_mat, Vector3(90, 0, 0))
	# Round shield with a carved rune on his back.
	var shield := part(torso, CharacterModel.rod(0.75, 0.75, 0.1, 16), Vector3(0, 1.3, 0.85), CharacterModel.mat(Color(0.3, 0.22, 0.15)), Vector3(90, 0, 0))
	part(shield, CharacterModel.rod(0.2, 0.2, 0.12, 10), Vector3.ZERO, iron)
	# Head: pale face, glowing eyes, long white beard, conical helm and crown.
	var head := joint(&"head", torso, Vector3(0, 2.25, -0.05))
	part(head, CharacterModel.ball(0.4), Vector3(0, 0.05, 0), skin)
	for side in [-1.0, 1.0]:
		part(head, CharacterModel.ball(0.06), Vector3(0.14 * side, 0.1, -0.35), CharacterModel.mat(GHOST, 5.0))
	part(head, CharacterModel.rod(0.35, 0.12, 1.2), Vector3(0, -0.6, -0.22), CharacterModel.mat(Color(0.9, 0.92, 0.95), 0.2), Vector3(-12, 0, 0))
	part(head, CharacterModel.rod(0.42, 0.08, 0.6, 12), Vector3(0, 0.42, 0), iron)
	part(head, CharacterModel.box(Vector3(0.08, 0.4, 0.08)), Vector3(0, 0.12, -0.4), iron)
	var crown := part(head, CharacterModel.ring(0.4, 0.5), Vector3(0, 0.3, 0), crown_mat)
	for i in 6:
		var a := TAU * i / 6.0
		part(crown, CharacterModel.rod(0.07, 0.0, 0.3, 4), Vector3(cos(a) * 0.45, 0.17, sin(a) * 0.45), crown_mat)
	# Arms: the blade in his right hand.
	for side in [-1.0, 1.0]:
		var arm := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(1.0 * side, 1.85, 0), Vector3(0, 0, 10 * side))
		part(arm, CharacterModel.ball(0.36), Vector3(0, 0, 0), iron)
		limb(arm, 1.6, 0.25, 0.2, body_material)
		part(arm, CharacterModel.rod(0.24, 0.24, 0.45), Vector3(0, -1.25, 0), leather)
		var hand := joint(&"hand_l" if side < 0 else &"hand_r", arm, Vector3(0, -1.7, 0))
		part(hand, CharacterModel.ball(0.2), Vector3.ZERO, skin)
	marker(&"palm_l", joints[&"hand_l"], Vector3(0, -0.2, 0))
	var sword := joint(&"sword", joints[&"hand_r"], Vector3.ZERO, Vector3(-150, 0, 0))
	part(sword, CharacterModel.box(Vector3(0.6, 0.1, 0.12)), Vector3(0, 0.15, 0), crown_mat)
	part(sword, CharacterModel.box(Vector3(0.1, 0.4, 0.1)), Vector3(0, -0.1, 0), leather)
	part(sword, CharacterModel.box(Vector3(0.24, 2.9, 0.07)), Vector3(0, 1.65, 0), blade_mat)
	part(sword, CharacterModel.rod(0.0, 0.17, 0.3, 4), Vector3(0, 3.2, 0), blade_mat, Vector3(0, 45, 180))
	return self


## Unwritten Blade wind-up: the sword rises over his right shoulder, glowing brighter.
func windup_blade(seconds: float) -> void:
	_sound("boss_windup")
	pose(&"blade_windup", {
		&"arm_r": Vector3(-160, 0, -35),
		&"sword": Vector3(-30, 0, 0),
		&"torso": Vector3(0, -30, 0),
		&"arm_l": Vector3(-45, 0, 20),
	}, seconds * 0.8)
	var tw := create_tween()
	tw.tween_property(blade_mat, "emission_energy_multiplier", 6.0, seconds)


## The blade sweeps across in front of him.
func sweep_blade() -> void:
	strike(&"blade_sweep", {
		&"arm_r": Vector3(-80, 70, 30),
		&"sword": Vector3(80, 0, 0),
		&"torso": Vector3(10, 40, 0),
	}, 0.1, 0.4)
	var tw := create_tween()
	tw.tween_property(blade_mat, "emission_energy_multiplier", 1.5, 0.4)


## Stormbrand: left hand raised to the sky, crackling.
func call_storm() -> void:
	_sound("hit_lightning")
	strike(&"storm", {&"arm_l": Vector3(-175, 0, 10), &"head": Vector3(-25, 0, 0)}, 0.2, 1.0)
	var parent := get_parent().get_parent()
	if parent != null:
		var palm := marker_position(&"palm_l")
		Fx.lightning(parent, palm + Vector3(0, 0.3, 0), palm + Vector3(0, 9, 0), Fx.LIGHTNING_COLOR, 0.1)


## Judgment of the Dead: he points the blade at the judged.
func point_judgment() -> void:
	strike(&"judgment", {&"arm_r": Vector3(-90, 0, 0), &"sword": Vector3(80, 0, 0), &"head": Vector3(5, 0, 0)}, 0.25, 1.5)


## Tidal Crown: both arms raised, the crown blazes.
func raise_tide(seconds: float) -> void:
	_sound("boss_windup")
	strike(&"tidal_crown", {&"arm_l": Vector3(-150, 0, 35), &"arm_r": Vector3(-150, 0, -35), &"head": Vector3(-20, 0, 0)}, 0.4, seconds)
	var tw := create_tween()
	tw.tween_property(crown_mat, "emission_energy_multiplier", 8.0, seconds)
	tw.tween_property(crown_mat, "emission_energy_multiplier", 1.0, 0.5)


func melee_swing() -> void:
	strike(&"swing", {&"arm_r": Vector3(-100, 40, 0), &"sword": Vector3(60, 0, 0), &"torso": Vector3(0, 25, 0)}, 0.15, 0.2)


func cancel_tells() -> void:
	blade_mat.emission_energy_multiplier = 1.5
	crown_mat.emission_energy_multiplier = 1.0
	relax(0.3)


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	match id:
		&"windup_blade":
			windup_blade(float(info.get("seconds", 1.6)))
		&"sweep_blade":
			sweep_blade()
		&"call_storm":
			call_storm()
		&"point_judgment":
			point_judgment()
		&"raise_tide":
			raise_tide(float(info.get("seconds", 2.5)))
		_:
			return super.play_tell(id, info)
	return true
