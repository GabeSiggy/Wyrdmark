class_name ClassModel
extends HumanoidModel
## The player's model for each class (models spec V13, task VT3).
## - Barrow Knight: heavy grave-iron plate, a helm with a glowing visor, a two-handed greatsword.
## - Ogham Seer: green robe and leaf hood, a staff with a glowing sling stone, a stone pouch.
## - Stormcaller: deep-blue hooded robe and a staff tipped with storm-glass.
## While a cast bar runs the model holds a casting pose; when an ability fires it plays a short
## strike that fits the ability (a sword swing, a staff thrust, a guard).

var player_class: StringName = &""
var _focus_mat: StandardMaterial3D = null
var _was_casting: bool = false


func build(p_class: StringName, look: Dictionary) -> ClassModel:
	player_class = p_class
	body_material = CharacterModel.mat(look["body"])
	var trim: Color = look["trim"]
	match p_class:
		&"barrow_knight":
			_humanoid(Color(0.7, 0.62, 0.55), 1.15)
			var plate := CharacterModel.mat(trim, 0.0, 0.45)
			var head: Node3D = joints[&"head"]
			part(head, CharacterModel.ball(0.2, 0.36), Vector3(0, 0.07, 0), plate)
			part(head, CharacterModel.box(Vector3(0.22, 0.04, 0.05)), Vector3(0, 0.08, -0.19), CharacterModel.mat(GRAVE_GLOW, 3.0))
			part(head, CharacterModel.box(Vector3(0.04, 0.16, 0.3)), Vector3(0, 0.28, 0.02), plate)
			for side in [-1.0, 1.0]:
				var arm: Node3D = joints[&"arm_l" if side < 0 else &"arm_r"]
				part(arm, CharacterModel.ball(0.17, 0.22), Vector3(0.04 * side, 0.04, 0), plate)
				part(arm, CharacterModel.rod(0.105, 0.115, 0.7, 8), Vector3(0, -0.4, 0), plate)
				var leg: Node3D = joints[&"leg_l" if side < 0 else &"leg_r"]
				part(leg, CharacterModel.rod(0.13, 0.14, 0.45, 8), Vector3(0, -0.6, 0), plate)
			part(joints[&"torso"], CharacterModel.box(Vector3(0.5, 0.42, 0.08)), Vector3(0, 0.45, -0.24), plate)
			part(joints[&"torso"], CharacterModel.rod(0.34, 0.45, 0.4, 10), Vector3(0, -0.12, 0), CharacterModel.mat(look["body"].darkened(0.3)))
			# Greatsword: held point-down at rest, raised to swing.
			var w := _weapon_joint(-150.0)
			part(w, CharacterModel.box(Vector3(0.3, 0.05, 0.06)), Vector3(0, 0.12, 0), CharacterModel.mat(LEATHER))
			part(w, CharacterModel.box(Vector3(0.05, 0.28, 0.05)), Vector3(0, -0.06, 0), CharacterModel.mat(LEATHER))
			weapon_mat = CharacterModel.mat(Color(0.6, 0.68, 0.64), 0.0, 0.35)
			weapon_mat.emission = GRAVE_GLOW
			part(w, CharacterModel.box(Vector3(0.11, 1.25, 0.03)), Vector3(0, 0.78, 0), weapon_mat)
		&"ogham_seer":
			_humanoid(Color(0.78, 0.66, 0.55), 0.9, true)
			var leaf := CharacterModel.mat(trim.lightened(0.15))
			_hood(Color(0.2, 0.36, 0.18))
			for i in 5:
				var a := -PI * 0.5 + PI * i / 4.0
				part(joints[&"head"], CharacterModel.box(Vector3(0.1, 0.03, 0.16)), Vector3(cos(a) * 0.18, 0.22, sin(a) * 0.1 + 0.05), CharacterModel.mat(Color(0.4, 0.62, 0.25)), Vector3(30, rad_to_deg(a), 0))
			part(joints[&"torso"], CharacterModel.ball(0.1, 0.16), Vector3(-0.3, 0.05, -0.05), leaf)
			_staff(Color(0.7, 1.0, 0.6))
			_focus_mat = weapon_mat
			# Ogham notches up the staff.
			for i in 4:
				part(joints[&"weapon"], CharacterModel.box(Vector3(0.08, 0.015, 0.015)), Vector3(0, 0.5 + i * 0.12, -0.02), CharacterModel.mat(Color(0.85, 0.8, 0.6)))
		_:
			_humanoid(Color(0.72, 0.62, 0.55), 0.9, true)
			_hood(look["trim"])
			part(joints[&"torso"], CharacterModel.box(Vector3(0.5, 0.06, 0.06)), Vector3(0, 0.62, -0.22), CharacterModel.mat(Color(0.75, 0.7, 0.45)), Vector3(0, 0, 25))
			_staff(Color(0.6, 0.9, 1.0))
			_focus_mat = weapon_mat
			# Storm-glass shards around the tip.
			for side in [-1.0, 1.0]:
				part(joints[&"weapon"], CharacterModel.rod(0.03, 0.0, 0.25, 4), Vector3(0.09 * side, 1.35, 0), CharacterModel.mat(Color(0.8, 0.95, 1.0), 1.5), Vector3(0, 0, -25 * side))
	scale = Vector3.ONE * 0.9
	if _focus_mat != null:
		_focus_mat.emission_energy_multiplier = 1.5
	return self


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
