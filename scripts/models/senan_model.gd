class_name SenanModel
extends CharacterModel
## A rough stand-in for Senan the Drainwarden: a hunched giant, 9 metres tall, with the sluice key.
## Tells: windup_key and sweep_key (Sluice Key), plug (Pull the Plug), dragged (his own plug).

const SKIN := Color(0.33, 0.39, 0.36)
const IRON := Color(0.3, 0.25, 0.22)
const WEED := Color(0.17, 0.27, 0.16)

var _sink: Tween
var _eyes: StandardMaterial3D


func build(coat: Color) -> SenanModel:
	walk_swing_degrees = 20.0
	body_material = mat(coat)
	var iron := mat(IRON, 0.0, 0.55)
	var weed := mat(WEED)
	_eyes = mat(Color(0.75, 0.95, 0.5), 3.0)
	var hips := joint(&"hips", null, Vector3(0, 3.5, 0))
	for side: float in [-1.0, 1.0]:
		var leg := joint(&"leg_r" if side > 0.0 else &"leg_l", hips, Vector3(side * 1.05, 0, 0))
		limb(leg, 3.3, 0.85, 0.62, body_material)
		part(leg, box(Vector3(1.5, 0.5, 2.1)), Vector3(0, -3.25, -0.35), iron)
	part(hips, rod(1.5, 1.35, 1.2), Vector3(0, 0.1, 0), weed)
	var torso := joint(&"torso", hips, Vector3(0, 0.5, 0), Vector3(-22, 0, 0))
	part(torso, ball(1.95, 5.0), Vector3(0, 2.1, 0), body_material)
	part(torso, ball(1.7, 2.6), Vector3(0, 3.4, 0.7), weed)
	var head := joint(&"head", torso, Vector3(0, 4.1, -1.0), Vector3(24, 0, 0))
	part(head, ball(0.85, 1.9), Vector3(0, 0.55, -0.2), body_material)
	for side: float in [-1.0, 1.0]:
		part(head, ball(0.13), Vector3(side * 0.32, 0.65, -0.95), _eyes)
	for i in 5:
		part(head, rod(0.02, 0.13, 1.9), Vector3(-0.5 + i * 0.25, -0.75, -0.6), weed, Vector3(6, 0, (i - 2) * 6.0))
	for side: float in [-1.0, 1.0]:
		var arm := joint(&"arm_r" if side > 0.0 else &"arm_l", torso, Vector3(side * 1.95, 3.3, -0.1), Vector3(26, 0, side * 8.0))
		part(arm, ball(0.85), Vector3.ZERO, body_material)
		limb(arm, 4.6, 0.72, 0.5, body_material)
		part(arm, ball(0.62), Vector3(0, -4.7, 0), body_material)
		if side > 0.0:
			var key := joint(&"key", arm, Vector3(0, -4.7, 0), Vector3(-62, 0, 0))
			part(key, rod(0.2, 0.2, 7.0), Vector3(0, -2.2, 0), iron)
			part(key, ring(0.7, 1.1), Vector3(0, 2.0, 0), iron, Vector3(90, 0, 0))
			for k in 3:
				part(key, box(Vector3(0.35, 0.45, 1.6 - k * 0.35)), Vector3(0, -5.5 + k * 0.75, -0.8), iron)
	return self


func windup_key(seconds: float) -> void:
	_sound("boss_windup")
	pose(&"windup_key", {&"torso": Vector3(10, -48, 0), &"arm_r": Vector3(35, -40, 55), &"head": Vector3(0, 40, 0)}, seconds * 0.8)


func sweep_key() -> void:
	_sound("slam")
	strike(&"sweep_key", {&"torso": Vector3(-14, 62, 0), &"arm_r": Vector3(35, 40, 15), &"head": Vector3(0, -30, 0)}, 0.16, 0.55)


## Down on one knee, both hands in the grate, pulling.
func plug(seconds: float) -> void:
	pose(&"plug", {&"torso": Vector3(-46, 0, 0), &"arm_l": Vector3(38, 0, 14), &"arm_r": Vector3(30, 0, -14), &"leg_l": Vector3(38, 0, 0), &"leg_r": Vector3(-24, 0, 0)}, minf(seconds, 0.8))


func dragged(seconds: float) -> void:
	_sound("slam")
	pose(&"dragged", {&"torso": Vector3(-62, 0, 14), &"arm_l": Vector3(70, 0, -20), &"arm_r": Vector3(60, 0, 30), &"head": Vector3(-20, 0, 0), &"leg_l": Vector3(50, 0, 0), &"leg_r": Vector3(45, 0, 0)}, 0.35)
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(self) and current_pose == &"dragged":
			relax(0.8))


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	match id:
		&"windup_key":
			windup_key(info["seconds"])
		&"sweep_key":
			sweep_key()
		&"plug":
			# No seconds: the plug is out, and he straightens up.
			if info.has("seconds"):
				plug(info["seconds"])
			else:
				relax(0.5)
		&"dragged":
			dragged(info["seconds"])
		_:
			return super.play_tell(id, info)
	return true


func fall_down() -> float:
	pose(&"dead", {&"torso": Vector3(-68, 0, 8), &"arm_l": Vector3(80, 0, 0), &"arm_r": Vector3(80, 0, 0), &"leg_l": Vector3(80, 0, 0), &"leg_r": Vector3(80, 0, 0)}, 1.6)
	_sink = create_tween()
	_sink.tween_property(self, "position:y", -2.3, 1.6).set_ease(Tween.EASE_IN)
	return 3.0


func get_up() -> void:
	if _sink != null:
		_sink.kill()
	position.y = 0.0
	relax(0.3)
