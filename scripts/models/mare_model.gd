class_name MareModel
extends CharacterModel
## Dorcha, the Black Mare: a wet black horse 2.6 m at the shoulder with a mane of water weed
## (specs/wispmire-hollow/dorcha.md). Made by script, a stand-in until ChatGPT's model is there.

const COAT := Color(0.075, 0.085, 0.1)
const WEED := Color(0.1, 0.24, 0.13)
const EYES := Color(0.9, 2.4, 1.5)
const HIP := 1.72
const LEGS: Array[StringName] = [&"fl", &"fr", &"bl", &"br"]
static var _meshes: Dictionary[StringName, ArrayMesh] = {}

var dazed: bool = false
var _daze: float = 0.0
var _turns: float = 0.0
var _hard: float = 0.0
var _rear: float = 0.0
var _rear_to: float = 0.0
var _rear_speed: float = 3.0
var _was: Vector3
var _last_step: int = 0


func build() -> MareModel:
	body_material = CharacterModel.mat(Color.WHITE)
	if _meshes.is_empty():
		_make()
	var torso := joint(&"torso", null, Vector3(0, HIP + 0.3, 0))
	_show(torso, &"body")
	var neck := joint(&"neck", torso, Vector3(0, 0.3, -1.0))
	_show(neck, &"neck")
	var head := joint(&"head", neck, Vector3(0, 1.0, -0.75))
	_show(head, &"head")
	_show(joint(&"tail", torso, Vector3(0, 0.3, 1.25)), &"tail")
	for id in LEGS:
		var back := String(id).begins_with("b")
		var side := 1.0 if String(id).ends_with("r") else -1.0
		var leg := joint(StringName("leg_" + id), torso, Vector3(side * 0.33, -0.25, 0.95 if back else -0.85))
		_show(leg, &"thigh" if back else &"arm")
		_show(joint(StringName("shin_" + id), leg, Vector3(0, -0.82, 0.08 if back else 0.0)), &"shin")
	marker(&"seat", torso, Vector3(0, 0.45, 0.1))
	top = 4.0
	return self


func _show(on: Node3D, id: StringName) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _meshes[id]
	on.add_child(m)


static func _make() -> void:
	var s := _new(1)
	# Barrel, chest and rump, one running into the next.
	s.ball(Vector3(0.56, 0.62, 0.95), Vector3(0, -0.02, 0.05), COAT, 0.0, 3)
	s.ball(Vector3(0.52, 0.64, 0.62), Vector3(0, 0.03, -0.75), COAT, 0.0, 3)
	s.ball(Vector3(0.55, 0.62, 0.64), Vector3(0, 0.08, 0.85), COAT, 0.0, 3)
	s.ball(Vector3(0.24, 0.24, 0.5), Vector3(0, 0.47, -0.65), COAT, 0.0, 2)
	# Ribs show through: she has been under water for a long time.
	for i in 6:
		for side: float in [-1.0, 1.0]:
			s.tube([Vector3(side * 0.3, 0.42, -0.35 + i * 0.16), Vector3(side * 0.57, 0.02, -0.3 + i * 0.16), Vector3(side * 0.36, -0.44, -0.25 + i * 0.16)], 0.035, 0.03, COAT.lightened(0.05), 5)
	_weed(s, 16, func(t: float) -> Vector3: return Vector3(0, 0.62, lerpf(-0.95, -0.45, t)), 0.55, 0.9)
	_meshes[&"body"] = s.mesh(0.9)

	s = _new(2)
	s.tube([Vector3(0, -0.25, 0.1), Vector3(0, 0.2, -0.12), Vector3(0, 0.62, -0.42), Vector3(0, 1.02, -0.72)], 0.46, 0.22, COAT, 12)
	s.ball(Vector3(0.3, 0.4, 0.4), Vector3(0, -0.02, 0.0), COAT, 0.0, 2)
	_weed(s, 84, func(t: float) -> Vector3: return Vector3(0, lerpf(0.22, 1.2, t), lerpf(0.22, -0.55, t)), 0.3, 1.15)
	_meshes[&"neck"] = s.mesh(0.9)

	s = _new(3)
	s.ball(Vector3(0.2, 0.25, 0.3), Vector3(0, 0.05, -0.08), COAT, 0.0, 3)
	s.tube([Vector3(0, 0.02, -0.15), Vector3(0, -0.14, -0.5), Vector3(0, -0.27, -0.82)], 0.19, 0.115, COAT, 10)
	s.ball(Vector3(0.13, 0.12, 0.14), Vector3(0, -0.29, -0.84), COAT, 0.0, 2)
	s.tube([Vector3(0, -0.14, -0.1), Vector3(0, -0.28, -0.45), Vector3(0, -0.37, -0.72)], 0.13, 0.07, COAT, 8)
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.1, 0.22, 0.02), Vector3(side * 0.13, 0.38, 0.0), Vector3(side * 0.12, 0.5, -0.05)], 0.06, 0.008, COAT, 6)
		s.ball(Vector3(0.035, 0.03, 0.03), Vector3(side * 0.065, -0.26, -0.95), Color(0.01, 0.01, 0.01), 0.0, 1)
	_weed(s, 9, func(t: float) -> Vector3: return Vector3(0, 0.28, lerpf(0.1, -0.1, t)), 0.16, 0.45)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.04, 0.045, 0.055), Vector3(side * 0.185, 0.07, -0.24), EYES, 0.0, 2)
	_meshes[&"head"] = s.mesh(0.9)

	s = _new(4)
	_weed(s, 54, func(t: float) -> Vector3: return Vector3(0, 0.05 * t, 0.06 * t), 0.24, 1.6)
	_meshes[&"tail"] = s.mesh(0.9)
	for id: StringName in [&"arm", &"thigh"]:
		s = _new(5)
		var wide := 0.3 if id == &"thigh" else 0.24
		s.ball(Vector3(wide * 0.8, 0.42, wide * 1.35), Vector3(0, 0.02, 0), COAT, 0.0, 2)
		s.tube([Vector3.ZERO, Vector3(0, -0.45, 0.02), Vector3(0, -0.84, 0.08 if id == &"thigh" else 0.0)], wide * 0.75, 0.115, COAT, 9)
		s.ball(Vector3(0.125, 0.14, 0.14), Vector3(0, -0.83, 0.08 if id == &"thigh" else 0.0), COAT, 0.0, 2)
		_meshes[id] = s.mesh(0.9)
	s = _new(6)
	s.tube([Vector3(0, 0.02, 0), Vector3(0, -0.4, 0.01), Vector3(0, -0.72, -0.03)], 0.105, 0.075, COAT, 8)
	s.ball(Vector3(0.1, 0.09, 0.1), Vector3(0, -0.68, -0.01), COAT, 0.0, 1)
	s.cyl(0.155, 0.095, 0.2, Vector3(0, -0.95, -0.05), Color(0.1, 0.11, 0.1), 9)
	_weed(s, 9, func(t: float) -> Vector3: return Vector3(sin(t * 6.0) * 0.06, -0.62, cos(t * 6.0) * 0.06), 0.1, 0.25)
	_meshes[&"shin"] = s.mesh(0.9)


static func _new(seed_value: int) -> Sculpt:
	var s := Sculpt.new(seed_value)
	s.floor_dark = 0.0
	s.stuff = Sculpt.Stuff.WAX
	return s


## Strands of water weed hanging to both sides from a line.
static func _weed(s: Sculpt, many: int, line: Callable, out: float, long: float) -> void:
	for i in many:
		var at: Vector3 = line.call(float(i) / maxf(many - 1, 1))
		var side := 1.0 if i % 2 == 0 else -1.0
		var w := out * s.rng.randf_range(0.6, 1.25)
		var l := long * s.rng.randf_range(0.5, 1.15)
		var drift := s.rng.randf_range(-0.12, 0.2)
		s.tube([at, at + Vector3(side * w * 0.7, 0.04, drift * 0.4), at + Vector3(side * w, -l * 0.45, drift), at + Vector3(side * w * 0.95, -l, drift * 1.6)], 0.062, 0.012, s.vary(WEED, 0.35), 4)


func _process(delta: float) -> void:
	_time += delta
	var speed := (global_position - _was).length() / maxf(delta, 0.001)
	_was = global_position
	if speed > 60.0:
		speed = 0.0
	_hard = move_toward(_hard, clampf(speed / 13.0, 0.0, 1.0), delta * 5.0)
	_turns += delta * speed * 0.14
	_rear = move_toward(_rear, _rear_to, delta * _rear_speed)
	_daze = move_toward(_daze, 1.0 if dazed else 0.0, delta * 3.0)
	_stride(maxf(_hard, 0.25 if speed > 0.5 else 0.0), speed > 8.0)
	var lift := maxf(0.0, _rear)
	var torso: Node3D = joints[&"torso"]
	torso.position.y = HIP + 0.3 + absf(sin(_turns * TAU)) * 0.14 * _hard + lift * 0.5 - 0.35 * _daze
	torso.rotation = Vector3(cos(_turns * TAU) * 0.1 * _hard + _rear * 0.65, 0, 0.16 * _daze * sin(_time * 2.2)) + _pose_now[&"torso"]
	for side: String in ["l", "r"]:
		(joints[StringName("leg_f" + side)] as Node3D).rotation.x += lift * (1.0 if side == "l" else 0.6) + _pose_now[&"leg_fl"].x - 0.3 * _daze
		(joints[StringName("shin_f" + side)] as Node3D).rotation.x -= lift * 1.5 - 0.8 * _daze
		(joints[StringName("leg_b" + side)] as Node3D).rotation.x += _pose_now[&"leg_bl"].x - lift * 0.6
		(joints[StringName("shin_b" + side)] as Node3D).rotation.x += _pose_now[&"shin_bl"].x
	(joints[&"neck"] as Node3D).rotation = _pose_now[&"neck"] + Vector3(-0.3 * _hard + sin(_time * 1.1) * 0.03 - 0.7 * _daze + cos(_turns * TAU) * 0.1 * _hard, sin(_time * 2.6) * 0.3 * _daze, 0)
	(joints[&"head"] as Node3D).rotation = _pose_now[&"head"] + Vector3(-0.35 + 0.25 * _hard, 0, 0)
	(joints[&"tail"] as Node3D).rotation = Vector3(-0.75 * _hard - 0.15, sin(_time * 2.2) * 0.14, 0)
	var step := int(_turns * 2.0)
	if step != _last_step:
		_last_step = step
		if speed > 1.5:
			_sound("mare_hoof")
			Fx.spray(get_tree().current_scene, global_position + Vector3.UP * 0.1, Color(0.35, 0.45, 0.45), 6, 3.0 + speed * 0.15, false, 0.5)


## A trot moves opposite corners together. A gallop throws the front pair, then the back pair.
func _stride(hard: float, gallop: bool) -> void:
	for id in LEGS:
		var back := String(id).begins_with("b")
		var right := String(id).ends_with("r")
		var lag := ((0.5 if back else 0.0) + (0.1 if right else 0.0)) if gallop else (0.5 if back != right else 0.0)
		var a := (_turns + lag) * TAU
		var go := minf(1.0, hard * 4.0)
		(joints[StringName("leg_" + id)] as Node3D).rotation = Vector3(sin(a) * (0.25 + 0.5 * hard) * go, 0, 0)
		(joints[StringName("shin_" + id)] as Node3D).rotation = Vector3((0.15 if back else 0.0) + (-0.7 if back else -1.0) * maxf(0.0, cos(a)) * (0.35 + 0.8 * hard) * go, 0, 0)


func rear(to: float, speed: float = 3.0) -> void:
	_rear_to = to
	_rear_speed = speed


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	var seconds: float = info.get("seconds", 0.5)
	match id:
		&"hooves_up":
			rear(0.75, 2.2 / maxf(seconds, 0.1) * 0.75)
		&"hooves":
			rear(0.0, 9.0)
			_sound("mare_hoof")
		&"kick_up":
			pose(&"kick", {&"torso": Vector3(-12, 0, 0), &"neck": Vector3(-25, 35, 0), &"leg_bl": Vector3(30, 0, 0), &"shin_bl": Vector3(-35, 0, 0)}, seconds * 0.8)
		&"kick":
			strike(&"kicked", {&"torso": Vector3(-26, 0, 0), &"leg_bl": Vector3(-62, 0, 0), &"shin_bl": Vector3(30, 0, 0)}, 0.09, 0.25)
			_sound("mare_hoof")
		&"paw":
			# Head low, one foot scraping the water: this is the whole warning, so it has to be big.
			pose(&"paw", {&"neck": Vector3(-62, 0, 0), &"head": Vector3(25, 0, 0), &"torso": Vector3(-8, 0, 0), &"leg_fl": Vector3(28, 0, 0)}, seconds * 0.35)
			_sound("mare_snort")
		&"run":
			rear(0.0, 8.0)
			pose(&"run", {&"neck": Vector3(-28, 0, 0), &"head": Vector3(12, 0, 0)}, 0.1)
		&"mane_up":
			# The neck goes up and round, and the weed swings wide.
			rear(0.3, 1.0)
			pose(&"mane", {&"neck": Vector3(22, 38, 18), &"head": Vector3(-20, 20, 0)}, seconds * 0.7)
			_sound("mare_scream")
		&"mane":
			rear(0.0, 6.0)
			strike(&"swung", {&"neck": Vector3(-42, -50, -25), &"head": Vector3(0, -12, 0)}, 0.14, 0.3)
			_sound("wave")
		&"stop":
			rear(0.0)
			relax(0.4)
		&"scream":
			rear(1.0, 2.2)
			_sound("mare_scream")
		&"dazed":
			dazed = true
			rear(0.0, 8.0)
			relax(0.2)
			_sound("mare_scream")
		&"awake":
			dazed = false
		_:
			return super.play_tell(id, info)
	return true


func cancel_tells() -> void:
	dazed = false
	rear(0.0)
	relax(0.3)


func fall_down() -> float:
	set_process(false)
	_sound("mare_scream")
	create_tween().tween_property(self, "rotation:z", PI * 0.48, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return 5.0


func get_up() -> void:
	rotation.z = 0.0
	set_process(true)
