class_name HumanoidModel
extends CharacterModel
## Shared parts for people-shaped models (trash and player classes): a body with legs, arms and
## a head, plus helms, hoods, beards and weapons. Built at "2m human" size; callers scale it.

const SEA_SKIN := Color(0.52, 0.6, 0.6)
const PALE := Color(0.75, 0.78, 0.8)
const BONE := Color(0.86, 0.84, 0.74)
const WOOD := Color(0.36, 0.25, 0.15)
const IRON := Color(0.38, 0.4, 0.42)
const LEATHER := Color(0.28, 0.2, 0.13)
const GRAVE_GLOW := Color(0.55, 1.0, 0.7)
const WATER_GLOW := Color(0.35, 0.75, 1.0)

var weapon_mat: StandardMaterial3D = null
var _weapon_rest: float = 0.0


func _humanoid(skin_color: Color, bulk: float, robed: bool = false) -> void:
	var skin := CharacterModel.mat(skin_color)
	var trousers := CharacterModel.mat(body_material.albedo_color.darkened(0.35))
	for side in [-1.0, 1.0]:
		var leg := joint(&"leg_l" if side < 0 else &"leg_r", null, Vector3(0.17 * side * bulk, 0.95, 0))
		limb(leg, 0.85, 0.12 * bulk, 0.1 * bulk, trousers)
		part(leg, CharacterModel.box(Vector3(0.2 * bulk, 0.14, 0.32)), Vector3(0, -0.88, -0.06), CharacterModel.mat(LEATHER))
	var torso := joint(&"torso", null, Vector3(0, 0.95, 0))
	part(torso, CharacterModel.ball(0.3 * bulk, 0.85), Vector3(0, 0.4, 0), body_material, Vector3.ZERO, Vector3(1.0, 1.0, 0.75))
	part(torso, CharacterModel.rod(0.27 * bulk, 0.27 * bulk, 0.08), Vector3(0, 0.1, 0), CharacterModel.mat(LEATHER))
	if robed:
		part(null, CharacterModel.rod(0.4 * bulk, 0.26 * bulk, 1.0, 10), Vector3(0, 0.55, 0), body_material)
		walk_swing_degrees = 10.0
	var head := joint(&"head", torso, Vector3(0, 0.83, 0))
	part(head, CharacterModel.ball(0.17), Vector3(0, 0.05, 0), skin)
	for side in [-1.0, 1.0]:
		var arm := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(0.36 * side * bulk, 0.68, 0), Vector3(0, 0, 8 * side))
		part(arm, CharacterModel.ball(0.11 * bulk), Vector3.ZERO, body_material)
		limb(arm, 0.75, 0.085 * bulk, 0.07 * bulk, skin)
		joint(&"hand_l" if side < 0 else &"hand_r", arm, Vector3(0, -0.78, 0))
		part(joints[&"hand_l" if side < 0 else &"hand_r"], CharacterModel.ball(0.08 * bulk), Vector3.ZERO, skin)


func _beard(color: Color) -> void:
	part(joints[&"head"], CharacterModel.rod(0.14, 0.05, 0.3, 8), Vector3(0, -0.15, -0.1), CharacterModel.mat(color), Vector3(-15, 0, 0))


func _round_helm() -> void:
	var iron := CharacterModel.mat(IRON, 0.0, 0.45)
	part(joints[&"head"], CharacterModel.ball(0.185, 0.2), Vector3(0, 0.12, 0), iron)
	part(joints[&"head"], CharacterModel.box(Vector3(0.04, 0.16, 0.04)), Vector3(0, 0.03, -0.18), iron)


func _hood(color: Color) -> void:
	part(joints[&"head"], CharacterModel.ball(0.21, 0.36), Vector3(0, 0.09, 0.04), CharacterModel.mat(color))


func _glow_eyes(color: Color) -> void:
	for side in [-1.0, 1.0]:
		part(joints[&"head"], CharacterModel.ball(0.03), Vector3(0.06 * side, 0.07, -0.15), CharacterModel.mat(color, 4.0))


func _long_hair(color: Color) -> void:
	var m := CharacterModel.mat(color)
	part(joints[&"head"], CharacterModel.box(Vector3(0.34, 0.7, 0.08)), Vector3(0, -0.25, 0.14), m, Vector3(8, 0, 0))
	part(joints[&"head"], CharacterModel.ball(0.19, 0.25), Vector3(0, 0.14, 0.02), m)


## A weapon joint in the right hand. Weapons are built pointing up (+Y).
## rest_x: the weapon's angle while the arm hangs (-150 points it down and forward).
func _weapon_joint(rest_x: float = -150.0) -> Node3D:
	_weapon_rest = rest_x
	return joint(&"weapon", joints[&"hand_r"], Vector3.ZERO, Vector3(rest_x, 0, 0))


func _axe(two_handed: bool) -> void:
	var w := _weapon_joint()
	var haft := 1.3 if two_handed else 0.8
	part(w, CharacterModel.rod(0.03, 0.03, haft, 6), Vector3(0, haft * 0.35, 0), CharacterModel.mat(WOOD))
	weapon_mat = CharacterModel.mat(IRON, 0.0, 0.4)
	weapon_mat.emission = Color(1.0, 0.4, 0.2)
	var head_size := Vector3(0.05, 0.32, 0.3) if two_handed else Vector3(0.05, 0.22, 0.2)
	part(w, CharacterModel.box(head_size), Vector3(0, haft * 0.8, -head_size.z * 0.5), weapon_mat)


func _spear(barbed: bool) -> void:
	var w := _weapon_joint(-70.0)
	part(w, CharacterModel.rod(0.025, 0.025, 1.8, 6), Vector3(0, 0.4, 0), CharacterModel.mat(WOOD))
	weapon_mat = CharacterModel.mat(IRON, 0.0, 0.4)
	weapon_mat.emission = Color(1.0, 0.45, 0.2)
	part(w, CharacterModel.rod(0.07, 0.0, 0.25, 6), Vector3(0, 1.42, 0), weapon_mat)
	if barbed:
		for side in [-1.0, 1.0]:
			part(w, CharacterModel.box(Vector3(0.02, 0.14, 0.02)), Vector3(0.06 * side, 1.3, 0), weapon_mat, Vector3(0, 0, 35 * side))
	part(w, CharacterModel.ring(0.03, 0.06), Vector3(0, 0.9, 0), CharacterModel.mat(Color(0.6, 0.5, 0.33)))


func _sword() -> void:
	var w := _weapon_joint()
	weapon_mat = CharacterModel.mat(Color(0.55, 0.58, 0.55), 0.0, 0.4)
	weapon_mat.emission = GRAVE_GLOW
	part(w, CharacterModel.box(Vector3(0.22, 0.04, 0.05)), Vector3(0, 0.08, 0), CharacterModel.mat(LEATHER))
	part(w, CharacterModel.box(Vector3(0.07, 0.8, 0.025)), Vector3(0, 0.5, 0), weapon_mat)


func _staff(glow: Color) -> void:
	var w := _weapon_joint(-10.0)
	part(w, CharacterModel.rod(0.03, 0.025, 1.9, 6), Vector3(0, 0.25, 0), CharacterModel.mat(Color(0.45, 0.4, 0.35)))
	weapon_mat = CharacterModel.mat(glow, 1.0)
	part(w, CharacterModel.ball(0.1), Vector3(0, 1.25, 0), weapon_mat)
	part(w, CharacterModel.ring(0.08, 0.13), Vector3(0, 1.25, 0), CharacterModel.mat(Color(0.7, 0.65, 0.5)))


func _shield() -> void:
	var s := part(joints[&"arm_l"], CharacterModel.rod(0.3, 0.3, 0.05, 12), Vector3(-0.1, -0.5, 0), CharacterModel.mat(Color(0.5, 0.3, 0.18)), Vector3(0, 0, 90))
	part(s, CharacterModel.rod(0.08, 0.08, 0.07, 8), Vector3.ZERO, CharacterModel.mat(IRON))
