class_name SwampBeastModel
extends CharacterModel
## The beasts that hide in Wispmire's water: the Mudjaw (an alligator, 4.5 m long) and the Blackpike (a
## pike as long as a man). Made by script, stand-ins until ChatGPT's models are there.
## Joints: body, jaw (the upper half of the mouth), tail_0 to tail_3, and legs for the Mudjaw.

const HIDE := Color(0.2, 0.23, 0.13)
const BELLY := Color(0.34, 0.33, 0.22)
const TOOTH := Color(0.78, 0.74, 0.6)
const GUM := Color(0.27, 0.075, 0.065)
const EYE := Color(2.2, 1.7, 0.3)
const SCALE := Color(0.22, 0.28, 0.18)
static var _meshes: Dictionary[StringName, ArrayMesh] = {}

var _open: float = 0.0
var _gape_left: float = 0.0
var _gator: bool = true


func build(id: StringName) -> SwampBeastModel:
	_gator = id == &"mudjaw"
	body_material = CharacterModel.mat(Color.WHITE)
	if _meshes.is_empty():
		_make_mudjaw()
		_make_pike()
	var kind := "gator_" if _gator else "pike_"
	var body := joint(&"body", null, Vector3(0, 0.42, 0))
	_put(body, kind + "body")
	_put(joint(&"jaw", body, Vector3(0, 0.05, -1.15) if _gator else Vector3(0, 0.02, -0.62)), kind + "jaw")
	var on: Node3D = body
	for i in 4:
		var long := 0.52 if _gator else 0.24
		on = joint(StringName("tail_%d" % i), on, Vector3(0, 0, (1.0 if _gator else 0.5) if i == 0 else long))
		_put(on, "%stail_%d" % [kind, i])
	if _gator:
		for k in 4:
			var side := 1.0 if k % 2 == 0 else -1.0
			_put(joint(StringName("leg_%d" % k), body, Vector3(side * 0.42, -0.08, -0.62 if k < 2 else 0.68)), "gator_leg_r" if side > 0 else "gator_leg_l")
	top = 1.1
	return self


func _put(on: Node3D, id: String) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _meshes[StringName(id)]
	on.add_child(m)


static func _new(seed_value: int) -> Sculpt:
	var s := Sculpt.new(seed_value)
	s.floor_dark = 0.0
	s.stuff = Sculpt.Stuff.WAX
	return s


static func _make_mudjaw() -> void:
	var s := _new(1)
	s.ball(Vector3(0.52, 0.3, 0.85), Vector3(0, 0, -0.1), HIDE, 0.05, 3)
	s.ball(Vector3(0.46, 0.27, 0.7), Vector3(0, 0, 0.6), HIDE, 0.05, 3)
	s.ball(Vector3(0.44, 0.2, 1.1), Vector3(0, -0.12, 0.1), BELLY, 0.0, 2)
	s.ball(Vector3(0.36, 0.25, 0.5), Vector3(0, 0.0, -0.9), HIDE, 0.05, 2)
	# The bony plates on its back, in four rows.
	for i in 13:
		for x: float in [-0.3, -0.11, 0.11, 0.3]:
			var z := -0.95 + i * 0.16
			s.box(Vector3(0.13, 0.14 if absf(x) < 0.2 else 0.1, 0.13), Vector3(x, 0.27 - absf(x) * 0.28, z), s.vary(HIDE.darkened(0.15), 0.15), Vector3(-25, 0, -x * 70), Vector2(0.2, 0.3))
	# The lower jaw is part of the body: it lies in the water.
	s.tube([Vector3(0, -0.07, -1.1), Vector3(0, -0.1, -1.6), Vector3(0, -0.08, -2.1)], 0.27, 0.15, HIDE.lerp(BELLY, 0.4), 8)
	s.ball(Vector3(0.2, 0.05, 0.5), Vector3(0, 0.04, -1.6), GUM, 0.0, 1)
	_teeth(s, 0.21, 0.14, -1.25, -2.15, 9, 0.02, 0.13)
	_meshes[&"gator_body"] = s.mesh(0.9)

	s = _new(2)
	s.ball(Vector3(0.33, 0.17, 0.36), Vector3(0, 0.12, -0.1), HIDE, 0.04, 2)
	s.tube([Vector3(0, 0.1, -0.2), Vector3(0, 0.08, -0.6), Vector3(0, 0.07, -1.0)], 0.27, 0.17, HIDE, 9)
	s.ball(Vector3(0.18, 0.1, 0.13), Vector3(0, 0.1, -1.03), HIDE, 0.0, 2)
	s.ball(Vector3(0.2, 0.06, 0.55), Vector3(0, -0.06, -0.55), GUM, 0.0, 2)
	_teeth(s, 0.23, 0.15, -0.15, -1.08, 10, 0.03, -0.15)
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.1, 0.11, 0.13), Vector3(side * 0.19, 0.27, -0.1), HIDE, 0.0, 2)
		s.ball(Vector3(0.04, 0.03, 0.04), Vector3(side * 0.06, 0.19, -1.08), Color(0.03, 0.03, 0.02), 0.0, 1)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.05, 0.055, 0.06), Vector3(side * 0.23, 0.29, -0.16), EYE, 0.0, 2)
	_meshes[&"gator_jaw"] = s.mesh(0.9)
	for i in 4:
		s = _new(3 + i)
		var a := 0.37 - i * 0.085
		s.tube([Vector3(0, 0, -0.1), Vector3(0, 0, 0.28), Vector3(0, 0, 0.56)], a, a - 0.085, HIDE, 8)
		for k in 4:
			s.box(Vector3(0.06, 0.26, 0.13), Vector3(0, a * 0.95, k * 0.14), HIDE.darkened(0.15), Vector3(-20, 0, 0), Vector2(0.2, 0.2))
		_meshes[StringName("gator_tail_%d" % i)] = s.mesh(0.9)
	for side: float in [-1.0, 1.0]:
		s = _new(8)
		s.tube([Vector3.ZERO, Vector3(side * 0.34, -0.06, 0.05), Vector3(side * 0.42, -0.32, -0.05)], 0.16, 0.1, HIDE, 7)
		for k in 4:
			s.tube([Vector3(side * 0.42, -0.32, -0.05), Vector3(side * (0.34 + k * 0.08), -0.37, -0.26)], 0.05, 0.015, HIDE.darkened(0.2), 4)
		_meshes[&"gator_leg_r" if side > 0 else &"gator_leg_l"] = s.mesh(0.9)


static func _make_pike() -> void:
	var s := _new(20)
	s.ball(Vector3(0.2, 0.25, 0.75), Vector3(0, 0, -0.05), SCALE, 0.0, 3)
	s.ball(Vector3(0.15, 0.17, 0.7), Vector3(0, -0.1, -0.05), BELLY, 0.0, 2)
	s.tube([Vector3(0, -0.04, -0.55), Vector3(0, -0.08, -0.85), Vector3(0, -0.05, -1.15)], 0.15, 0.07, SCALE.lerp(BELLY, 0.5), 7)
	_teeth(s, 0.12, 0.06, -0.65, -1.17, 8, 0.0, 0.1)
	# Pale bars down its sides, and ribs where the flesh is gone.
	for i in 7:
		for side: float in [-1.0, 1.0]:
			s.tube([Vector3(side * 0.13, 0.17, -0.45 + i * 0.16), Vector3(side * 0.205, 0.02, -0.42 + i * 0.16), Vector3(side * 0.14, -0.16, -0.38 + i * 0.16)], 0.02, 0.01, Color(0.4, 0.45, 0.3), 4)
	for side: float in [-1.0, 1.0]:
		_fin(s, Vector3(side * 0.16, -0.1, -0.3), Vector3(side * 0.34, -0.12, 0.24))
	_meshes[&"pike_body"] = s.mesh(1.0)
	s = _new(21)
	s.tube([Vector3(0, 0.06, 0.08), Vector3(0, 0.05, -0.25), Vector3(0, 0.02, -0.55)], 0.17, 0.08, SCALE, 8)
	_teeth(s, 0.13, 0.07, -0.05, -0.56, 9, 0.01, -0.11)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.04, 0.045, 0.045), Vector3(side * 0.13, 0.12, -0.12), Color(1.6, 2.0, 1.2), 0.0, 2)
	_meshes[&"pike_jaw"] = s.mesh(1.0)
	for i in 4:
		s = _new(22 + i)
		var a := 0.17 - i * 0.035
		s.tube([Vector3(0, 0, -0.06), Vector3(0, 0, 0.26)], a, a - 0.035, SCALE, 7)
		if i == 0:
			_fin(s, Vector3(0, 0.1, 0.0), Vector3(0, 0.34, 0.26))
			_fin(s, Vector3(0, -0.1, 0.0), Vector3(0, -0.3, 0.26))
		if i == 3:
			_fin(s, Vector3(0, 0.02, 0.1), Vector3(0, 0.32, 0.38))
			_fin(s, Vector3(0, -0.02, 0.1), Vector3(0, -0.32, 0.38))
		_meshes[StringName("pike_tail_%d" % i)] = s.mesh(1.0)


static func _fin(s: Sculpt, root: Vector3, reach: Vector3) -> void:
	for i in 5:
		var t := i / 4.0
		s.tube([root + Vector3(0, 0, t * 0.22), root + Vector3(reach.x, reach.y, reach.z * 0.6 + t * 0.22) * Vector3(1.0 - t * 0.4, 1.0 - t * 0.4, 1)], 0.026, 0.008, SCALE.lerp(Color(0.4, 0.16, 0.1), 0.5), 4)


## A row of teeth down both sides of a jaw. `long` below 0 hangs down.
static func _teeth(s: Sculpt, wide: float, narrow: float, from: float, to: float, many: int, y: float, long: float) -> void:
	for i in many:
		var t := float(i) / (many - 1)
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * lerpf(wide, narrow, t), y, lerpf(from, to, t))
			s.tube([at, at + Vector3(side * 0.015, long * s.rng.randf_range(0.65, 1.1), 0)], 0.026, 0.003, TOOTH, 4)


## Opens its mouth as wide as it goes for this long.
func gape(seconds: float) -> void:
	_gape_left = seconds


func melee_swing() -> void:
	_gape_left = 0.16
	strike(&"swing", {&"body": Vector3(8, 0, 0)}, 0.1, 0.12)


func _process(delta: float) -> void:
	super._process(delta)
	_gape_left -= delta
	# It opens fast and snaps shut faster.
	_open = move_toward(_open, 1.0 if _gape_left > 0.0 else 0.06, delta * (9.0 if _gape_left > 0.0 else 16.0))
	(joints[&"jaw"] as Node3D).rotation.x = _open * deg_to_rad(40.0)
	var fast := 9.0 if _walk > 0.2 else 1.6
	var wide := 0.3 if _walk > 0.2 else 0.09
	for i in 4:
		(joints[StringName("tail_%d" % i)] as Node3D).rotation.y = sin(_time * fast - i * 0.9) * wide
	(joints[&"body"] as Node3D).rotation.y += sin(_time * fast + 0.9) * wide * 0.3
	if _gator:
		for k in 4:
			(joints[StringName("leg_%d" % k)] as Node3D).rotation.y = sin(_time * fast + (0.0 if k in [0, 3] else PI)) * 0.6 * _walk


## Rolls on its back.
func fall_down() -> float:
	_gape_left = 0.8
	var roll := create_tween().set_parallel()
	roll.tween_property(self, "rotation:z", PI, 0.7).set_trans(Tween.TRANS_SINE)
	roll.tween_property(self, "position:y", 0.8, 0.7)
	return 1.1


func get_up() -> void:
	rotation.z = 0.0
	position.y = 0.0
