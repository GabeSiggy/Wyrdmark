class_name ForestModel
extends TrashModel
## How a Glassmere enemy moves (living-forest.md LF14 to LF20). The shapes are in ForestBodies.

## Stopped in the middle of whatever it was doing (the Stilled, and everything while the queen looks).
var frozen: bool = false
var asleep: bool = false
## Crows: 0 folded to 1 spread, and how hard the wings beat.
var wings: float = 0.0
var diving: bool = false
var _turns: float = 0.0
var _beat: float = randf()
var _hard: float = 0.0
var _jerk: float = 0.0
var _lie: float = 0.0
var _was: Vector3


func build(d: EnemyData) -> TrashModel:
	kind = d.id
	_special = d.special
	body_material = CharacterModel.mat(d.body_color)
	ForestBodies.hang(self, [&"stilled", &"stilled1", &"stilled2"][randi() % 3] if kind == &"stilled" else kind, joint)
	if kind == &"stilled":
		_mid_step()
	elif kind == &"cinder_folk":
		_rest[&"torso"] = Vector3(-0.34, 0, 0)
		_rest[&"head"] = Vector3(0.12, 0, 0.1)
		for id: StringName in [&"arm_l", &"arm_r"]:
			_rest[id] = Vector3(0.55, 0, _rest[id].z)
	top = {&"picker": 3.55, &"briar_hound": 1.5, &"kite_crow": 1.0}.get(kind, 1.9)
	return self


## Everyone stopped in the middle of something else.
func _mid_step() -> void:
	var what := randi() % 4
	_rest[&"torso"] = Vector3(randf_range(-0.22, 0.0), randf_range(-0.3, 0.3), 0)
	_rest[&"head"] = Vector3(randf_range(-0.2, 0.25), randf_range(-0.7, 0.7), randf_range(-0.15, 0.15))
	match what:
		0:
			_rest[&"arm_r"] = Vector3(1.3, 0, 0.2)
			_rest[&"hand_r"] = Vector3(0.6, 0, 0)
		1:
			_rest[&"arm_l"] = Vector3(0.7, 0, -0.3)
			_rest[&"arm_r"] = Vector3(0.7, 0, 0.3)
			_rest[&"hand_l"] = Vector3(1.1, 0, 0)
			_rest[&"hand_r"] = Vector3(1.1, 0, 0)
		2:
			_rest[&"arm_l"] = Vector3(2.5, 0, -0.35)
		3:
			_rest[&"arm_l"] = Vector3(-0.5, 0, -0.1)
			_rest[&"arm_r"] = Vector3(0.6, 0, 0.1)


func _process(delta: float) -> void:
	if frozen:
		_was = global_position
		return
	if kind == &"stilled":
		# Six pictures a second: it never looks like a person walking.
		_jerk += delta
		if _jerk < 1.0 / 6.0:
			return
		delta = _jerk
		_jerk = 0.0
	super._process(delta)
	var speed := (global_position - _was).length() / maxf(delta, 0.001)
	_was = global_position
	if speed > 30.0:
		speed = 0.0
	_hard = move_toward(_hard, clampf(speed / 7.0, 0.0, 1.0), delta * 4.0)
	_turns += delta * (0.6 + speed * 0.42)
	match kind:
		&"briar_hound":
			_run_like_a_dog(delta)
		&"kite_crow":
			_beat += delta * (0.6 if diving else 2.4)
			ForestBodies.flap(joints, _beat, wings, 0.12 if diving else 0.7)
			(joints[&"torso"] as Node3D).rotation.x = -0.5 if diving else 0.0
			if wings < 0.1:
				# Pecking, head down, then a look round.
				var peck := maxf(0.0, sin(_time * 1.9 + _beat))
				(joints[&"torso"] as Node3D).rotation.x = -peck * 0.55
				(joints[&"head"] as Node3D).rotation.y = sin(_time * 0.8) * 0.9 * (1.0 - peck)
		&"picker":
			for side: float in [-1.0, 1.0]:
				var leg: Node3D = joints[&"leg_r" if side > 0.0 else &"leg_l"]
				leg.rotation.x = sin(_turns * 1.5 * PI) * side * 0.42 * minf(1.0, _hard * 3.0)
			(joints[&"hips"] as Node3D).rotation.z = sin(_turns * 1.5 * PI) * 0.06 * minf(1.0, _hard * 3.0) + sin(_time * 0.9) * 0.015
		_:
			# The robe hides the feet: the body bobs and rolls instead.
			var hips: Node3D = joints[&"hips"]
			hips.position.y = 0.98 + absf(sin(_turns * PI)) * 0.05 * _hard
			hips.rotation = Vector3(-0.22 * _hard, 0, sin(_turns * PI) * 0.07 * minf(1.0, _hard * 3.0))
			if kind == &"stilled" and _hard > 0.1:
				for id: StringName in [&"arm_l", &"arm_r"]:
					(joints[id] as Node3D).rotation.x = lerpf((joints[id] as Node3D).rotation.x, 1.45, minf(1.0, _hard * 2.0))


func _run_like_a_dog(delta: float) -> void:
	_lie = move_toward(_lie, 1.0 if asleep else 0.0, delta * 1.6)
	var torso: Node3D = joints[&"torso"]
	torso.position.y = lerpf(0.86, 0.3, _lie) + absf(sin(_turns * TAU)) * 0.07 * _hard
	torso.rotation.x = sin(_turns * TAU) * 0.13 * _hard
	ForestBodies.stride(joints, _turns, _hard, _hard > 0.6)
	if _lie > 0.0:
		for id in ForestBodies.LEGS:
			var back := String(id).begins_with("b")
			(joints[StringName("leg_" + id)] as Node3D).rotation.x = lerpf(0.0, 1.35 if not back else 1.2, _lie)
			(joints[StringName("shin_" + id)] as Node3D).rotation.x = lerpf(0.0, 0.15 if not back else -2.3, _lie)
	(joints[&"neck"] as Node3D).rotation.x += -0.55 * _lie - 0.15 * _hard + sin(_time * 1.3) * 0.03
	(joints[&"tail"] as Node3D).rotation = Vector3(-0.7 * _lie, sin(_time * (2.0 + 5.0 * _hard)) * 0.3 * (1.0 - _lie), 0)


func melee_swing() -> void:
	match kind:
		&"briar_hound":
			strike(&"swing", {&"neck": Vector3(-28, 0, 0), &"head": Vector3(22, 0, 0), &"jaw": Vector3(-38, 0, 0), &"torso": Vector3(6, 0, 0)}, 0.1, 0.14)
		&"picker":
			strike(&"swing", {&"arm_r": Vector3(-70, 0, 0), &"torso": Vector3(-26, 0, 0)}, 0.16, 0.2)
		&"kite_crow":
			strike(&"swing", {&"head": Vector3(-35, 0, 0)}, 0.08, 0.1)
		_:
			strike(&"swing", {&"arm_r": Vector3(95, 0, -10), &"arm_l": Vector3(80, 0, 10), &"torso": Vector3(-16, 0, 0)}, 0.1, 0.2)


func windup_special(seconds: float) -> void:
	var hold := maxf(seconds * 0.8, 0.1)
	match kind:
		&"briar_hound":
			pose(&"windup", {&"neck": Vector3(32, 0, 0), &"head": Vector3(-15, 0, 0), &"jaw": Vector3(-45, 0, 0), &"torso": Vector3(-14, 0, 0)}, hold)
		&"picker":
			pose(&"windup", {&"arm_r": Vector3(125, 0, 0), &"torso": Vector3(18, 14, 0), &"head": Vector3(-12, 0, 0)}, hold)
		_:
			pose(&"windup", {&"arm_r": Vector3(120, 0, 40), &"arm_l": Vector3(95, 0, -45), &"torso": Vector3(16, -28, 0), &"head": Vector3(14, 0, 0)}, hold)


func release_special() -> void:
	_sound("hit_physical")
	match kind:
		&"briar_hound":
			strike(&"release", {&"neck": Vector3(-35, 0, 0), &"jaw": Vector3(0, 0, 0), &"torso": Vector3(10, 0, 0)}, 0.07, 0.25)
		&"picker":
			strike(&"release", {&"arm_r": Vector3(-95, 0, 0), &"torso": Vector3(-34, -10, 0)}, 0.1, 0.45)
		_:
			strike(&"release", {&"arm_r": Vector3(70, 0, -40), &"arm_l": Vector3(60, 0, 40), &"torso": Vector3(-14, 32, 0)}, 0.09, 0.35)


func fall_down() -> float:
	frozen = true
	var tw := create_tween()
	if kind == &"stilled" or kind == &"reflection":
		# Stone and mirror don't bleed. They come apart.
		Fx.spray(get_parent().get_parent(), global_position + Vector3.UP, body_material.albedo_color.lightened(0.2), 40, 4.0, true, 0.9)
		tw.tween_property(self, "scale", scale * Vector3(1.05, 0.05, 1.05), 0.35).set_ease(Tween.EASE_IN)
		return 1.0
	tw.tween_property(self, "rotation:z", PI * 0.5 * (1.0 if randf() < 0.5 else -1.0), 0.75 if kind == &"picker" else 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return 2.6


func get_up() -> void:
	frozen = false
	rotation.z = 0.0
	scale = Vector3.ONE
