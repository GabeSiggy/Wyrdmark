class_name ClassModel
extends HumanoidModel
## The player's model for each class (models spec V13, task VT3).
## - Barrow Knight: heavy grave-iron plate, a helm with a glowing visor, a two-handed greatsword.
## - Ogham Seer: green robe and leaf hood, a staff with a glowing sling stone, a stone pouch.
## - Stormcaller: deep-blue hooded robe and a staff tipped with storm-glass.
## Skin, build, height, hair, beard, markings and the wardrobe (head, outfit, weapon, dyes)
## come from the look dictionary (cosmetics spec K3, K8, K10).
## While a cast bar runs the model holds a casting pose; when an ability fires it plays a short
## strike that fits the ability (a sword swing, a staff thrust, a guard).

var player_class: StringName = &""
var _focus_mat: StandardMaterial3D = null
var _was_casting: bool = false


func build(p_class: StringName, look: Dictionary) -> ClassModel:
	player_class = p_class
	body_material = CharacterModel.mat(look["body"])
	var trim: Color = look["trim"]
	var outfit: StringName = look.get("outfit", &"class")
	var head_look: StringName = look.get("head", &"class")
	var weapon_look: StringName = look.get("weapon", &"class")
	var knight := p_class == &"barrow_knight"
	var default_skin := Color(0.7, 0.62, 0.55) if knight else (Color(0.78, 0.66, 0.55) if p_class == &"ogham_seer" else Color(0.72, 0.62, 0.55))
	var skin: Color = look.get("skin", default_skin)
	var bulk: float = (1.15 if knight else 0.9) * float(look.get("bulk", 1.0))
	# Robes: the casters' class robes and the Rune-Gnawed Mantle. Everything else shows legs.
	var robed := outfit == &"rune_mantle" or (outfit == &"class" and not knight)
	_humanoid(skin, bulk, robed)
	_outfit(outfit, trim, look)
	var bare_face := head_look == &"bare" or head_look == &"circlet" or (head_look == &"class" and not knight)
	if bare_face:
		_face(look)
	_hair(look, head_look == &"bare" or head_look == &"circlet")
	_beard_look(look)
	_head_look(head_look, trim)
	_weapon_look(weapon_look)
	scale = Vector3.ONE * 0.9 * float(look.get("height", 1.0))
	if _focus_mat != null:
		_focus_mat.emission_energy_multiplier = 1.5
	return self


# ------------------------------------------------------------ cosmetics (cosmetics spec K3, K8, K10)

## Eyes and woad markings (creation option "markings").
func _face(look: Dictionary) -> void:
	var head: Node3D = joints[&"head"]
	for side in [-1.0, 1.0]:
		part(head, CharacterModel.ball(0.022), Vector3(0.06 * side, 0.07, -0.15), CharacterModel.mat(Color(0.08, 0.08, 0.1)))
	var woad := CharacterModel.mat(look.get("marking_color", Color(0.2, 0.35, 0.85)))
	match int(look.get("markings", 0)):
		1:  # Woad stripes under each eye
			for side in [-1.0, 1.0]:
				part(head, CharacterModel.box(Vector3(0.025, 0.09, 0.02)), Vector3(0.065 * side, 0.0, -0.155), woad)
		2:  # Brow band
			part(head, CharacterModel.box(Vector3(0.24, 0.03, 0.03)), Vector3(0, 0.12, -0.145), woad)
		3:  # Cheek spirals
			for side in [-1.0, 1.0]:
				part(head, CharacterModel.ring(0.012, 0.032), Vector3(0.095 * side, 0.0, -0.135), woad, Vector3(90, 0, 0))
		4:  # Rune mark on the brow
			part(head, CharacterModel.box(Vector3(0.02, 0.08, 0.02)), Vector3(0, 0.14, -0.148), woad)
			for side in [-1.0, 1.0]:
				part(head, CharacterModel.box(Vector3(0.015, 0.05, 0.02)), Vector3(0.018 * side, 0.15, -0.147), woad, Vector3(0, 0, -35 * side))


## Hair styles: Bald, Cropped, Long, Braids, Topknot, Mohawk. Under a helm or hood only the
## parts that hang below it (long hair, braids) show (K8).
func _hair(look: Dictionary, uncovered: bool) -> void:
	var head: Node3D = joints[&"head"]
	var m := CharacterModel.mat(look.get("hair_color", Color(0.25, 0.16, 0.1)))
	var style := int(look.get("hair_style", 1))
	if uncovered and style in [1, 2, 3, 4]:
		part(head, CharacterModel.ball(0.18, 0.26), Vector3(0, 0.16, 0.04), m)
	match style:
		2:
			part(head, CharacterModel.box(Vector3(0.3, 0.55, 0.07)), Vector3(0, -0.17, 0.14), m, Vector3(8, 0, 0))
		3:
			for side in [-1.0, 1.0]:
				part(head, CharacterModel.rod(0.035, 0.03, 0.45, 6), Vector3(0.13 * side, -0.2, 0.0), m, Vector3(-8, 0, 6 * side))
				part(head, CharacterModel.ring(0.02, 0.04), Vector3(0.135 * side, -0.4, 0.0), CharacterModel.mat(Color(0.75, 0.62, 0.3)))
		4:
			if uncovered:
				part(head, CharacterModel.ball(0.075), Vector3(0, 0.27, 0.05), m)
		5:
			if uncovered:
				part(head, CharacterModel.box(Vector3(0.05, 0.09, 0.32)), Vector3(0, 0.21, 0.03), m)


## Beards: None, Short, Long, Braided.
func _beard_look(look: Dictionary) -> void:
	var color: Color = look.get("hair_color", Color(0.25, 0.16, 0.1))
	match int(look.get("beard", 0)):
		1:
			part(joints[&"head"], CharacterModel.box(Vector3(0.17, 0.09, 0.09)), Vector3(0, -0.08, -0.12), CharacterModel.mat(color))
		2:
			_beard(color)
		3:
			_beard(color)
			part(joints[&"head"], CharacterModel.ring(0.025, 0.045), Vector3(0, -0.29, -0.14), CharacterModel.mat(Color(0.75, 0.62, 0.3)), Vector3(-15, 0, 0))


func _head_look(key: StringName, trim: Color) -> void:
	var head: Node3D = joints[&"head"]
	match key:
		&"bare":
			pass
		&"circlet":
			part(head, CharacterModel.ring(0.17, 0.19), Vector3(0, 0.13, 0), CharacterModel.mat(Color(0.72, 0.7, 0.62), 0.0, 0.4))
			part(head, CharacterModel.box(Vector3(0.035, 0.05, 0.02)), Vector3(0, 0.14, -0.18), CharacterModel.mat(Color(0.4, 0.9, 1.0), 3.0))
		&"jarl_helm":
			var iron := CharacterModel.mat(IRON.darkened(0.1), 0.0, 0.45)
			part(head, CharacterModel.rod(0.19, 0.03, 0.3, 10), Vector3(0, 0.27, 0), iron)
			part(head, CharacterModel.ball(0.19, 0.2), Vector3(0, 0.12, 0), iron)
			part(head, CharacterModel.box(Vector3(0.04, 0.17, 0.04)), Vector3(0, 0.04, -0.19), iron)
			for i in 6:
				var a := TAU * i / 6.0
				part(head, CharacterModel.ball(0.025), Vector3(cos(a) * 0.18, 0.1 + 0.03 * (i % 2), sin(a) * 0.18), CharacterModel.mat(BONE))
			part(head, CharacterModel.box(Vector3(0.36, 0.25, 0.04)), Vector3(0, -0.02, 0.17), CharacterModel.mat(Color(0.25, 0.4, 0.25)), Vector3(10, 0, 0))
		&"unwritten_crown":
			var gold := CharacterModel.mat(Color(0.85, 0.66, 0.2), 0.6, 0.3)
			part(head, CharacterModel.ring(0.17, 0.2), Vector3(0, 0.15, 0), gold)
			for i in 7:
				var a := TAU * i / 7.0
				part(head, CharacterModel.rod(0.025, 0.0, 0.13, 4), Vector3(cos(a) * 0.185, 0.24, sin(a) * 0.185), gold)
			part(head, CharacterModel.ball(0.035), Vector3(0, 0.17, -0.2), CharacterModel.mat(Color(0.55, 0.9, 1.0), 4.0))
		_:
			match player_class:
				&"barrow_knight":
					var plate := CharacterModel.mat(trim, 0.0, 0.45)
					part(head, CharacterModel.ball(0.2, 0.36), Vector3(0, 0.07, 0), plate)
					part(head, CharacterModel.box(Vector3(0.22, 0.04, 0.05)), Vector3(0, 0.08, -0.19), CharacterModel.mat(GRAVE_GLOW, 3.0))
					part(head, CharacterModel.box(Vector3(0.04, 0.16, 0.3)), Vector3(0, 0.28, 0.02), plate)
				&"ogham_seer":
					_hood(trim.lightened(0.1).lerp(Color(0.2, 0.36, 0.18), 0.6))
					for i in 5:
						var a := -PI * 0.5 + PI * i / 4.0
						part(head, CharacterModel.box(Vector3(0.1, 0.03, 0.16)), Vector3(cos(a) * 0.18, 0.22, sin(a) * 0.1 + 0.05), CharacterModel.mat(Color(0.4, 0.62, 0.25)), Vector3(30, rad_to_deg(a), 0))
				_:
					_hood(trim)


func _outfit(key: StringName, trim: Color, look: Dictionary) -> void:
	var torso: Node3D = joints[&"torso"]
	match key:
		&"traveller":
			# A belted tunic and a short cloak.
			part(torso, CharacterModel.rod(0.33, 0.4, 0.35, 10), Vector3(0, -0.1, 0), body_material)
			part(torso, CharacterModel.box(Vector3(0.5, 0.75, 0.04)), Vector3(0, 0.3, 0.24), CharacterModel.mat(trim), Vector3(-6, 0, 0))
			part(torso, CharacterModel.box(Vector3(0.12, 0.1, 0.06)), Vector3(0, 0.1, -0.25), CharacterModel.mat(Color(0.7, 0.62, 0.4), 0.0, 0.4))
		&"wreckwalker":
			# Driftwood shoulder planks, rope, barnacles and heavy sea boots.
			var wood := CharacterModel.mat(WOOD.lightened(0.15))
			for side in [-1.0, 1.0]:
				var arm: Node3D = joints[&"arm_l" if side < 0 else &"arm_r"]
				part(arm, CharacterModel.box(Vector3(0.3, 0.06, 0.28)), Vector3(0.05 * side, 0.1, 0), wood, Vector3(0, 0, -15 * side))
				part(arm, CharacterModel.ball(0.03), Vector3(0.12 * side, 0.15, -0.06), CharacterModel.mat(BONE))
				var leg: Node3D = joints[&"leg_l" if side < 0 else &"leg_r"]
				part(leg, CharacterModel.rod(0.13, 0.14, 0.35, 8), Vector3(0, -0.68, 0), CharacterModel.mat(LEATHER.darkened(0.2)))
			part(torso, CharacterModel.ring(0.24, 0.29), Vector3(0, 0.35, 0), CharacterModel.mat(Color(0.65, 0.55, 0.35)), Vector3(0, 0, 25))
			part(torso, CharacterModel.box(Vector3(0.42, 0.06, 0.4)), Vector3(0, 0.1, 0), CharacterModel.mat(trim))
		&"rune_mantle":
			# Tattered mantle strips with half-eaten runes glowing on the chest.
			for i in 7:
				var x := -0.3 + 0.1 * i
				part(torso, CharacterModel.box(Vector3(0.09, 0.45 + 0.08 * (i % 3), 0.03)), Vector3(x, 0.45, 0.2 - absf(x) * 0.3), CharacterModel.mat(trim), Vector3(-10, 0, x * 25))
			for i in 3:
				part(torso, CharacterModel.box(Vector3(0.03, 0.08, 0.02)), Vector3(-0.08 + 0.08 * i, 0.5 - 0.05 * i, -0.24), CharacterModel.mat(Color(0.75, 0.4, 1.0), 3.0), Vector3(0, 0, 20 * (i - 1)))
		&"king_hauberk":
			# A long mail coat, a sea-blue cloak and a gold buckle.
			var mail := CharacterModel.mat(IRON.lightened(0.15), 0.0, 0.5)
			part(torso, CharacterModel.rod(0.34, 0.42, 0.75, 12), Vector3(0, -0.28, 0), mail)
			part(torso, CharacterModel.box(Vector3(0.6, 1.1, 0.04)), Vector3(0, 0.15, 0.26), CharacterModel.mat(trim), Vector3(-5, 0, 0))
			part(torso, CharacterModel.box(Vector3(0.12, 0.1, 0.06)), Vector3(0, 0.1, -0.26), CharacterModel.mat(Color(0.85, 0.66, 0.2), 0.5, 0.3))
			for side in [-1.0, 1.0]:
				var arm: Node3D = joints[&"arm_l" if side < 0 else &"arm_r"]
				part(arm, CharacterModel.rod(0.1, 0.11, 0.35, 8), Vector3(0, -0.2, 0), mail)
		_:
			match player_class:
				&"barrow_knight":
					var plate := CharacterModel.mat(trim, 0.0, 0.45)
					for side in [-1.0, 1.0]:
						var arm: Node3D = joints[&"arm_l" if side < 0 else &"arm_r"]
						part(arm, CharacterModel.ball(0.17, 0.22), Vector3(0.04 * side, 0.04, 0), plate)
						part(arm, CharacterModel.rod(0.105, 0.115, 0.7, 8), Vector3(0, -0.4, 0), plate)
						var leg: Node3D = joints[&"leg_l" if side < 0 else &"leg_r"]
						part(leg, CharacterModel.rod(0.13, 0.14, 0.45, 8), Vector3(0, -0.6, 0), plate)
					part(torso, CharacterModel.box(Vector3(0.5, 0.42, 0.08)), Vector3(0, 0.45, -0.24), plate)
					part(torso, CharacterModel.rod(0.34, 0.45, 0.4, 10), Vector3(0, -0.12, 0), CharacterModel.mat(Color(look["body"]).darkened(0.3)))
				&"ogham_seer":
					part(torso, CharacterModel.ball(0.1, 0.16), Vector3(-0.3, 0.05, -0.05), CharacterModel.mat(trim.lightened(0.15)))
				_:
					part(torso, CharacterModel.box(Vector3(0.5, 0.06, 0.06)), Vector3(0, 0.62, -0.22), CharacterModel.mat(Color(0.75, 0.7, 0.45)), Vector3(0, 0, 25))


func _weapon_look(key: StringName) -> void:
	match key:
		&"witchbone_staff":
			var w := _weapon_joint(-10.0)
			part(w, CharacterModel.rod(0.03, 0.022, 1.9, 6), Vector3(0, 0.25, 0), CharacterModel.mat(BONE.darkened(0.1)))
			part(w, CharacterModel.ball(0.11, 0.15), Vector3(0, 1.25, 0), CharacterModel.mat(BONE))
			weapon_mat = CharacterModel.mat(Color(0.75, 0.4, 1.0), 1.0)
			for side in [-1.0, 1.0]:
				part(w, CharacterModel.ball(0.025), Vector3(0.04 * side, 1.26, -0.09), weapon_mat)
			_focus_mat = weapon_mat
		&"unwritten_staff":
			var w := _weapon_joint(-10.0)
			part(w, CharacterModel.rod(0.032, 0.025, 1.9, 6), Vector3(0, 0.25, 0), CharacterModel.mat(Color(0.18, 0.2, 0.24)))
			weapon_mat = CharacterModel.mat(Color(0.6, 0.9, 1.0), 1.0)
			part(w, CharacterModel.box(Vector3(0.07, 0.28, 0.03)), Vector3(0, 1.32, 0), weapon_mat, Vector3(0, 0, 12))
			part(w, CharacterModel.ring(0.1, 0.13), Vector3(0, 1.3, 0), CharacterModel.mat(Color(0.85, 0.66, 0.2), 0.0, 0.35), Vector3(90, 0, 0))
			_focus_mat = weapon_mat
		&"wreck_cleaver":
			var w := _weapon_joint(-150.0)
			part(w, CharacterModel.box(Vector3(0.06, 0.4, 0.06)), Vector3(0, 0.0, 0), CharacterModel.mat(WOOD))
			weapon_mat = CharacterModel.mat(IRON, 0.0, 0.4)
			weapon_mat.emission = Color(1.0, 0.45, 0.2)
			part(w, CharacterModel.box(Vector3(0.28, 1.0, 0.035)), Vector3(0.06, 0.7, 0), weapon_mat)
			part(w, CharacterModel.box(Vector3(0.1, 0.12, 0.04)), Vector3(0.15, 1.15, 0), CharacterModel.mat(IRON.darkened(0.3)))
		&"tide_greatsword":
			var w := _weapon_joint(-150.0)
			part(w, CharacterModel.box(Vector3(0.36, 0.06, 0.06)), Vector3(0, 0.12, 0), CharacterModel.mat(Color(0.75, 0.7, 0.5), 0.0, 0.35))
			part(w, CharacterModel.box(Vector3(0.05, 0.28, 0.05)), Vector3(0, -0.06, 0), CharacterModel.mat(LEATHER))
			weapon_mat = CharacterModel.mat(Color(0.35, 0.85, 0.85), 1.2, 0.3)
			part(w, CharacterModel.box(Vector3(0.12, 1.3, 0.03)), Vector3(0, 0.8, 0), weapon_mat)
			for i in 3:
				part(w, CharacterModel.box(Vector3(0.06, 0.12, 0.02)), Vector3(0.08, 0.5 + i * 0.35, 0), weapon_mat, Vector3(0, 0, -30))
		_:
			match player_class:
				&"barrow_knight":
					# Greatsword: held point-down at rest, raised to swing.
					var w := _weapon_joint(-150.0)
					part(w, CharacterModel.box(Vector3(0.3, 0.05, 0.06)), Vector3(0, 0.12, 0), CharacterModel.mat(LEATHER))
					part(w, CharacterModel.box(Vector3(0.05, 0.28, 0.05)), Vector3(0, -0.06, 0), CharacterModel.mat(LEATHER))
					weapon_mat = CharacterModel.mat(Color(0.6, 0.68, 0.64), 0.0, 0.35)
					weapon_mat.emission = GRAVE_GLOW
					part(w, CharacterModel.box(Vector3(0.11, 1.25, 0.03)), Vector3(0, 0.78, 0), weapon_mat)
				&"ogham_seer":
					_staff(Color(0.7, 1.0, 0.6))
					_focus_mat = weapon_mat
					# Ogham notches up the staff.
					for i in 4:
						part(joints[&"weapon"], CharacterModel.box(Vector3(0.08, 0.015, 0.015)), Vector3(0, 0.5 + i * 0.12, -0.02), CharacterModel.mat(Color(0.85, 0.8, 0.6)))
				_:
					_staff(Color(0.6, 0.9, 1.0))
					_focus_mat = weapon_mat
					# Storm-glass shards around the tip.
					for side in [-1.0, 1.0]:
						part(joints[&"weapon"], CharacterModel.rod(0.03, 0.0, 0.25, 4), Vector3(0.09 * side, 1.35, 0), CharacterModel.mat(Color(0.8, 0.95, 1.0), 1.5), Vector3(0, 0, -25 * side))


## A cast bar started: hold a casting pose until it ends.
func begin_cast() -> void:
	match player_class:
		&"barrow_knight":
			pose(&"casting", {&"arm_r": Vector3(-120, 0, -10), &"weapon": Vector3(30, 0, 0), &"arm_l": Vector3(-60, 0, 20), &"torso": Vector3(0, -15, 0)}, 0.3)
		_:
			pose(&"casting", {&"arm_r": Vector3(-150, 0, -10), &"weapon": Vector3(170, 0, 0), &"arm_l": Vector3(-80, 0, 35), &"head": Vector3(-10, 0, 0)}, 0.3)
	if _focus_mat != null:
		var tw := create_tween()
		tw.tween_property(_focus_mat, "emission_energy_multiplier", 5.0, 0.6)


## An ability fired. Pick a short motion from how it is aimed.
func use_ability(a: AbilityData) -> void:
	if _focus_mat != null:
		_focus_mat.emission_energy_multiplier = 1.5
	if a.targeting == AbilityData.Targeting.SELF:
		strike(&"guard", {&"arm_l": Vector3(-90, 0, 50), &"arm_r": Vector3(-90, 0, -50), &"head": Vector3(10, 0, 0)}, 0.12, 0.35)
		return
	if a.targeting == AbilityData.Targeting.GROUND:
		strike(&"slam", {&"arm_r": Vector3(-170, 0, -10), &"weapon": Vector3(170 if player_class != &"barrow_knight" else -25, 0, 0), &"torso": Vector3(-10, 0, 0)}, 0.12, 0.3)
		return
	match player_class:
		&"barrow_knight":
			strike(&"swing", {&"arm_r": Vector3(-40, 60, 20), &"arm_l": Vector3(-40, 50, 0), &"weapon": Vector3(100, 0, 0), &"torso": Vector3(10, 35, 0)}, 0.1, 0.25)
		&"ogham_seer":
			# Sling throw: the free arm whips over and forward.
			strike(&"throw", {&"arm_l": Vector3(-140, 0, 20), &"torso": Vector3(0, 20, 0)}, 0.08, 0.2)
		_:
			strike(&"thrust", {&"arm_r": Vector3(-95, 0, 0), &"weapon": Vector3(40, 0, 0), &"torso": Vector3(0, -10, 0)}, 0.08, 0.25)


func _process(delta: float) -> void:
	super._process(delta)
	var p := host as Player
	if p == null or p.combat == null:
		return
	var casting := p.combat.casting != null
	if casting and not _was_casting:
		begin_cast()
	elif not casting and _was_casting and current_pose == &"casting":
		relax(0.25)
		if _focus_mat != null:
			_focus_mat.emission_energy_multiplier = 1.5
	_was_casting = casting
