class_name TrashModel
extends CharacterModel
## Models for trash enemies, one look per enemy type (models spec V12, task VT2).
## Each is built at "2m human" size and then scaled to the enemy's body_height.
## Tells: windup_special() when a special's cast starts, release_special() when it lands.

const SEA_SKIN := Color(0.52, 0.6, 0.6)
const PALE := Color(0.75, 0.78, 0.8)
const BONE := Color(0.86, 0.84, 0.74)
const WOOD := Color(0.36, 0.25, 0.15)
const IRON := Color(0.38, 0.4, 0.42)
const LEATHER := Color(0.28, 0.2, 0.13)
const GRAVE_GLOW := Color(0.55, 1.0, 0.7)
const WATER_GLOW := Color(0.35, 0.75, 1.0)

var kind: StringName = &""
var weapon_mat: StandardMaterial3D = null
var _special: StringName = &""
var _weapon_rest: float = 0.0


func build(d: EnemyData) -> TrashModel:
	kind = d.id
	_special = d.special
	body_material = CharacterModel.mat(d.body_color)
	match d.id:
		&"ebbwalker_raider":
			_humanoid(SEA_SKIN, 1.0)
			_beard(Color(0.2, 0.3, 0.22))
			_round_helm()
			_axe(false)
			_shield()
		&"ebbwalker_harpooner":
			_humanoid(SEA_SKIN, 0.9)
			_beard(Color(0.2, 0.3, 0.22))
			_hood(d.body_color.darkened(0.3))
			_spear(true)
		&"ebbwalker_tidecaller":
			_humanoid(SEA_SKIN, 0.85, true)
			_hood(d.body_color.darkened(0.35))
			_staff(WATER_GLOW)
		&"barrow_wight":
			_humanoid(PALE, 0.85)
			_glow_eyes(GRAVE_GLOW)
			_round_helm()
			_sword()
		&"wight_keener":
			floats = true
			_humanoid(PALE, 0.8, true)
			_glow_eyes(Color(0.7, 0.5, 1.0))
			_long_hair(Color(0.8, 0.8, 0.9))
		&"barrow_skeleton":
			_skeleton()
			_sword()
		&"drowned_huscarl":
			_humanoid(Color(0.45, 0.55, 0.58), 1.25)
			_beard(Color(0.25, 0.32, 0.3))
			_round_helm()
			_glow_eyes(WATER_GLOW)
			_axe(true)
		&"runeward_sentinel":
			_sentinel()
		&"skerry_crab":
			_crab()
		&"kelp_strangler":
			_kelp()
		&"saltwyrm_hatchling":
			_wyrm()
		&"hunt_ghost":
			floats = true
			_hound()
		_:
			_humanoid(SEA_SKIN, 1.0)
	var size := d.body_height / 2.0
	match d.id:
		&"skerry_crab", &"saltwyrm_hatchling", &"hunt_ghost":
			size = 1.0
	scale = Vector3.ONE * size
	return self


# ------------------------------------------------------------ shared builders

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


# ------------------------------------------------------------ odd shapes

func _skeleton() -> void:
	var bone := CharacterModel.mat(BONE)
	body_material = bone
	for side in [-1.0, 1.0]:
		var leg := joint(&"leg_l" if side < 0 else &"leg_r", null, Vector3(0.14 * side, 0.95, 0))
		limb(leg, 0.9, 0.04, 0.035, bone)
	var torso := joint(&"torso", null, Vector3(0, 0.95, 0))
	part(torso, CharacterModel.rod(0.04, 0.04, 0.75, 6), Vector3(0, 0.38, 0.05), bone)
	part(torso, CharacterModel.box(Vector3(0.34, 0.1, 0.1)), Vector3(0, 0.02, 0), bone)
	for i in 4:
		part(torso, CharacterModel.box(Vector3(0.42 - i * 0.04, 0.035, 0.26)), Vector3(0, 0.35 + i * 0.1, -0.02), bone)
	var head := joint(&"head", torso, Vector3(0, 0.83, 0))
	part(head, CharacterModel.ball(0.15), Vector3(0, 0.06, 0), bone)
	part(head, CharacterModel.box(Vector3(0.18, 0.08, 0.14)), Vector3(0, -0.06, -0.05), bone)
	_glow_eyes(GRAVE_GLOW)
	for side in [-1.0, 1.0]:
		var arm := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(0.24 * side, 0.68, 0), Vector3(0, 0, 8 * side))
		limb(arm, 0.75, 0.035, 0.03, bone)
		joint(&"hand_l" if side < 0 else &"hand_r", arm, Vector3(0, -0.78, 0))


func _sentinel() -> void:
	# A rune construct: stacked standing stones with a glowing carved rune in the chest.
	var stone := body_material
	var glow := CharacterModel.mat(Color(0.8, 0.6, 1.0), 3.0)
	for side in [-1.0, 1.0]:
		var leg := joint(&"leg_l" if side < 0 else &"leg_r", null, Vector3(0.22 * side, 0.7, 0))
		part(leg, CharacterModel.box(Vector3(0.28, 0.7, 0.3)), Vector3(0, -0.35, 0), stone)
	var torso := joint(&"torso", null, Vector3(0, 0.7, 0))
	part(torso, CharacterModel.box(Vector3(0.8, 0.75, 0.5)), Vector3(0, 0.45, 0), stone, Vector3(0, 0, 3))
	part(torso, CharacterModel.box(Vector3(0.2, 0.32, 0.04)), Vector3(0, 0.5, -0.26), glow)
	part(torso, CharacterModel.box(Vector3(0.05, 0.3, 0.05)), Vector3(0.12, 0.5, -0.27), glow, Vector3(0, 0, 30))
	var head := joint(&"head", torso, Vector3(0, 0.95, 0))
	part(head, CharacterModel.box(Vector3(0.32, 0.28, 0.3)), Vector3(0, 0.05, 0), stone)
	part(head, CharacterModel.box(Vector3(0.2, 0.04, 0.04)), Vector3(0, 0.07, -0.16), glow)
	for side in [-1.0, 1.0]:
		var arm := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(0.52 * side, 0.7, 0), Vector3(0, 0, 6 * side))
		part(arm, CharacterModel.box(Vector3(0.24, 0.24, 0.24)), Vector3.ZERO, stone)
		part(arm, CharacterModel.box(Vector3(0.2, 0.7, 0.22)), Vector3(0, -0.45, 0), stone)
		part(arm, CharacterModel.box(Vector3(0.28, 0.24, 0.28)), Vector3(0, -0.85, 0), stone)
		joint(&"hand_l" if side < 0 else &"hand_r", arm, Vector3(0, -0.85, 0))


func _crab() -> void:
	walk_swing_degrees = 20.0
	var shell := body_material
	var dark := CharacterModel.mat(body_material.albedo_color.darkened(0.3))
	var torso := joint(&"torso", null, Vector3(0, 0.45, 0))
	part(torso, CharacterModel.ball(0.55, 0.5), Vector3.ZERO, shell, Vector3.ZERO, Vector3(1.0, 1.0, 0.8))
	for side in [-1.0, 1.0]:
		part(torso, CharacterModel.rod(0.03, 0.03, 0.2, 4), Vector3(0.12 * side, 0.25, -0.35), dark)
		part(torso, CharacterModel.ball(0.05), Vector3(0.12 * side, 0.36, -0.35), CharacterModel.mat(Color.BLACK))
		for i in 3:
			var leg := joint(StringName("leg_%s%d" % ["l" if side < 0 else "r", i]), torso, Vector3(0.45 * side, -0.05, -0.2 + i * 0.22), Vector3(0, 0, 55 * side))
			limb(leg, 0.55, 0.05, 0.03, dark)
		var claw := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(0.38 * side, 0.05, -0.4), Vector3(70, 0, 30 * side))
		limb(claw, 0.35, 0.07, 0.06, shell)
		part(claw, CharacterModel.box(Vector3(0.14, 0.26, 0.1)), Vector3(0, -0.45, 0), shell)
		part(claw, CharacterModel.box(Vector3(0.06, 0.2, 0.08)), Vector3(0.08, -0.52, -0.05), dark, Vector3(0, 0, 15))


func _kelp() -> void:
	walk_swing_degrees = 0.0
	var kelp := body_material
	var frond := CharacterModel.mat(body_material.albedo_color.lightened(0.15))
	part(null, CharacterModel.rod(0.45, 0.3, 0.3, 8), Vector3(0, 0.15, 0), CharacterModel.mat(Color(0.3, 0.28, 0.25)))
	var torso := joint(&"torso", null, Vector3(0, 0.3, 0))
	for i in 5:
		var a := TAU * i / 5.0
		var stalk := part(torso, CharacterModel.rod(0.06, 0.03, 1.6, 5), Vector3(cos(a) * 0.15, 0.8, sin(a) * 0.15), kelp, Vector3(cos(a) * 8, 0, sin(a) * 8))
		for k in 3:
			part(stalk, CharacterModel.box(Vector3(0.22, 0.08, 0.02)), Vector3(0.1, -0.4 + k * 0.4, 0), frond, Vector3(0, rad_to_deg(a), 25))
	part(torso, CharacterModel.ball(0.12), Vector3(0, 1.65, 0), CharacterModel.mat(Color(0.8, 1.0, 0.5), 2.5))
	for side in [-1.0, 1.0]:
		var arm := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(0.2 * side, 1.3, 0), Vector3(0, 0, 25 * side))
		limb(arm, 1.0, 0.05, 0.025, kelp)


func _wyrm() -> void:
	walk_swing_degrees = 18.0
	var scales := body_material
	var belly := CharacterModel.mat(Color(0.75, 0.8, 0.65))
	var torso := joint(&"torso", null, Vector3(0, 0.6, 0))
	part(torso, CharacterModel.ball(0.55, 0.8), Vector3(0, 0, 0.1), scales, Vector3.ZERO, Vector3(1.0, 1.0, 1.6))
	part(torso, CharacterModel.rod(0.25, 0.05, 1.2, 8), Vector3(0, -0.1, 1.2), scales, Vector3(-80, 0, 0))
	for side in [-1.0, 1.0]:
		var leg := joint(&"leg_l" if side < 0 else &"leg_r", torso, Vector3(0.35 * side, -0.15, -0.3))
		limb(leg, 0.45, 0.1, 0.08, scales)
		var hind := joint(StringName("hind_%s" % ("l" if side < 0 else "r")), torso, Vector3(0.35 * side, -0.15, 0.5))
		limb(hind, 0.45, 0.12, 0.08, scales)
		part(torso, CharacterModel.box(Vector3(0.6, 0.03, 0.45)), Vector3(0.45 * side, 0.3, 0.1), CharacterModel.mat(body_material.albedo_color.lightened(0.2)), Vector3(0, 0, 25 * side))
	var neck := joint(&"neck", torso, Vector3(0, 0.25, -0.65), Vector3(-35, 0, 0))
	part(neck, CharacterModel.rod(0.2, 0.15, 0.6, 8), Vector3(0, 0.3, 0), scales)
	var head := joint(&"head", neck, Vector3(0, 0.6, 0), Vector3(35, 0, 0))
	part(head, CharacterModel.box(Vector3(0.3, 0.22, 0.5)), Vector3(0, 0, -0.15), scales)
	part(head, CharacterModel.box(Vector3(0.24, 0.06, 0.4)), Vector3(0, -0.12, -0.15), belly)
	for side in [-1.0, 1.0]:
		part(head, CharacterModel.ball(0.04), Vector3(0.12 * side, 0.08, -0.25), CharacterModel.mat(Color(1.0, 0.9, 0.3), 3.0))
		part(head, CharacterModel.rod(0.04, 0.0, 0.2, 4), Vector3(0.1 * side, 0.15, 0.05), belly, Vector3(-50, 0, 0))
	marker(&"mouth", head, Vector3(0, -0.05, -0.45))


func _hound() -> void:
	# A Wild Hunt hound: see-through and glowing.
	body_material = CharacterModel.see_through(Color(0.55, 0.95, 0.75), 0.55, 1.5)
	var ghost := body_material
	walk_swing_degrees = 35.0
	var torso := joint(&"torso", null, Vector3(0, 0.55, 0))
	part(torso, CharacterModel.ball(0.25, 0.5), Vector3.ZERO, ghost, Vector3.ZERO, Vector3(1.0, 1.0, 2.2))
	part(torso, CharacterModel.rod(0.12, 0.0, 0.7, 5), Vector3(0, 0.05, 0.75), ghost, Vector3(-60, 0, 0))
	for side in [-1.0, 1.0]:
		var leg := joint(&"leg_l" if side < 0 else &"leg_r", torso, Vector3(0.14 * side, -0.1, -0.3))
		limb(leg, 0.45, 0.06, 0.04, ghost)
		var hind := joint(&"arm_l" if side < 0 else &"arm_r", torso, Vector3(0.14 * side, -0.1, 0.35))
		limb(hind, 0.45, 0.07, 0.04, ghost)
	var head := joint(&"head", torso, Vector3(0, 0.22, -0.55))
	part(head, CharacterModel.box(Vector3(0.24, 0.22, 0.4)), Vector3(0, 0, -0.08), ghost)
	for side in [-1.0, 1.0]:
		part(head, CharacterModel.rod(0.06, 0.0, 0.2, 4), Vector3(0.08 * side, 0.18, 0.05), ghost)
		part(head, CharacterModel.ball(0.035), Vector3(0.07 * side, 0.05, -0.27), CharacterModel.mat(Color(0.9, 1.0, 0.9), 5.0))


# ------------------------------------------------------------ tells

func windup_special(seconds: float) -> void:
	var hold := maxf(seconds * 0.8, 0.1)
	match _special:
		&"cleave":
			if kind == &"drowned_huscarl":
				pose(&"windup", {&"arm_r": Vector3(-170, 0, -15), &"arm_l": Vector3(-160, 0, 15), &"weapon": Vector3(-20, 0, 0), &"torso": Vector3(-12, 0, 0)}, hold)
			else:
				pose(&"windup", {&"arm_r": Vector3(-165, 0, -20), &"weapon": Vector3(-25, 0, 0), &"torso": Vector3(0, -25, 0)}, hold)
			_heat(seconds)
		&"harpoon":
			pose(&"windup", {&"arm_r": Vector3(-150, 0, -15), &"weapon": Vector3(130, 0, 0), &"torso": Vector3(0, -30, 0), &"arm_l": Vector3(-60, 0, 20)}, hold)
			_heat(seconds)
		&"brine_bolt":
			pose(&"windup", {&"arm_r": Vector3(-160, 0, -10), &"weapon": Vector3(170, 0, 0), &"arm_l": Vector3(-90, 0, 30), &"head": Vector3(-15, 0, 0)}, hold)
			_heat(seconds)
		&"keen":
			pose(&"windup", {&"arm_l": Vector3(-40, 0, -100), &"arm_r": Vector3(-40, 0, 100), &"head": Vector3(-35, 0, 0), &"torso": Vector3(-15, 0, 0)}, hold)
		&"strangle":
			pose(&"windup", {&"arm_l": Vector3(-110, 0, -10), &"arm_r": Vector3(-110, 0, 10), &"torso": Vector3(-20, 0, 0)}, hold)
		&"spray":
			pose(&"windup", {&"neck": Vector3(-40, 0, 0), &"head": Vector3(-20, 0, 0), &"torso": Vector3(-12, 0, 0)}, hold)
		&"shell_up":
			strike(&"shell", {&"arm_l": Vector3(-40, 0, -60), &"arm_r": Vector3(-40, 0, 60), &"torso": Vector3(0, 0, 0)}, 0.15, 3.5)
		&"ward_glyph":
			strike(&"ward", {&"arm_l": Vector3(-150, 0, 20), &"arm_r": Vector3(-150, 0, -20), &"head": Vector3(-20, 0, 0)}, 0.25, 0.8)


func release_special() -> void:
	_cool()
	match _special:
		&"cleave":
			strike(&"release", {&"arm_r": Vector3(-40, 60, 20), &"arm_l": Vector3(-40, 50, 0), &"weapon": Vector3(100, 0, 0), &"torso": Vector3(10, 35, 0)}, 0.1, 0.35)
		&"harpoon":
			strike(&"release", {&"arm_r": Vector3(70, 0, -10), &"weapon": Vector3(-90, 0, 0), &"torso": Vector3(10, 20, 0)}, 0.1, 0.4)
		&"brine_bolt":
			strike(&"release", {&"arm_r": Vector3(-90, 0, 0), &"weapon": Vector3(40, 0, 0)}, 0.1, 0.35)
		&"keen":
			strike(&"release", {&"arm_l": Vector3(-70, 0, -60), &"arm_r": Vector3(-70, 0, 60), &"head": Vector3(10, 0, 0)}, 0.08, 0.4)
		&"strangle":
			strike(&"release", {&"arm_l": Vector3(-70, 0, 20), &"arm_r": Vector3(-70, 0, -20)}, 0.1, 0.5)
		&"spray":
			strike(&"release", {&"neck": Vector3(25, 0, 0), &"head": Vector3(10, 0, 0)}, 0.1, 0.5)
		_:
			relax(0.2)


func melee_swing() -> void:
	match kind:
		&"saltwyrm_hatchling":
			strike(&"bite", {&"neck": Vector3(30, 0, 0), &"head": Vector3(15, 0, 0)}, 0.1, 0.2)
		&"hunt_ghost":
			strike(&"bite", {&"head": Vector3(25, 0, 0), &"torso": Vector3(10, 0, 0)}, 0.1, 0.15)
		&"kelp_strangler":
			strike(&"lash", {&"arm_r": Vector3(-90, 0, 30)}, 0.12, 0.2)
		_:
			if joints.has(&"weapon"):
				strike(&"swing", {&"arm_r": Vector3(-110, 30, 0), &"weapon": Vector3(20.0 - _weapon_rest, 0, 0), &"torso": Vector3(0, 25, 0)}, 0.12, 0.18)
			else:
				super.melee_swing()


func cancel_tells() -> void:
	_cool()
	relax(0.25)


## The weapon or staff glows hotter through the cast.
func _heat(seconds: float) -> void:
	if weapon_mat == null:
		return
	weapon_mat.emission_enabled = true
	var tw := create_tween()
	tw.tween_property(weapon_mat, "emission_energy_multiplier", 4.0, maxf(seconds, 0.1))


func _cool() -> void:
	if weapon_mat != null:
		weapon_mat.emission_energy_multiplier = 1.0 if _special == &"brine_bolt" else 0.0
