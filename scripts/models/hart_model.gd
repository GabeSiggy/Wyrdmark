class_name HartModel
extends CharacterModel
## The Briar Hart: the forest's own stag, white and twice as big, with a young tree growing from a broken
## antler (specs/glassmere/briar-hart.md). A stand-in until ChatGPT's model is there.

const SIZE := 2.35
const COAT := preload("res://assets/models/glassmere/fur.gdshader")
const EYES := Color(3.0, 1.5, 0.4)
static var _crown: ArrayMesh
static var _mantle: ArrayMesh

## 1 is grazing, 0 is head up.
var grazing: float = 1.0
var dazed: bool = false
var _turns: float = 0.0
var _hard: float = 0.0
var _rear: float = 0.0
var _rear_to: float = 0.0
var _rear_speed: float = 3.0
var _was: Vector3
var _last_step: int = 0


func build() -> HartModel:
	body_material = CharacterModel.mat(Color.WHITE)
	var root := Node3D.new()
	root.scale = Vector3.ONE * SIZE
	add_child(root)
	ForestBodies.hang(root, &"stag", joint.bind())
	var skin := root.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in skin:
		if m.skin != null:
			m.mesh = _whiten(m.mesh as ArrayMesh)
	var head: Node3D = joints[&"head"]
	# The stag's own small crown goes. The tree takes its place.
	for c in head.get_children():
		if c is MeshInstance3D:
			c.free()
	_show(head, _make_crown())
	_show(joints[&"torso"], _make_mantle())
	top = 4.9
	return self


func _show(on: Node3D, mesh: ArrayMesh) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	on.add_child(m)


## The same body in a white winter coat, dark at the feet and the nose.
static func _whiten(from: ArrayMesh) -> ArrayMesh:
	var made := ArrayMesh.new()
	for i in from.get_surface_count():
		var a := from.surface_get_arrays(i)
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in colors.size():
			var light := colors[k].get_luminance()
			var pale := Color(0.93, 0.9, 0.84).darkened(0.35 * (1.0 - smoothstep(0.1, 0.45, light)))
			colors[k] = pale.lerp(Color(0.16, 0.12, 0.1), 1.0 - smoothstep(0.08, 0.5, points[k].y))
		a[Mesh.ARRAY_COLOR] = colors
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, from.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		made.surface_set_material(i, from.surface_get_material(i))
	return made


## In the head's own space: eyes, one whole antler, and the tree out of the broken one.
static func _make_crown() -> ArrayMesh:
	if _crown != null:
		return _crown
	var s := Sculpt.new(11)
	s.floor_dark = 0.0
	var top_of_head := Vector3(0, 0.115, -0.037)
	s.stuff = Sculpt.Stuff.BONE
	CourtProps.antler(s, top_of_head + Vector3(-0.04, 0, 0.02), -1.0, 0.72)
	s.tube([top_of_head + Vector3(0.04, -0.02, 0.02), top_of_head + Vector3(0.14, 0.12, 0.02), top_of_head + Vector3(0.2, 0.24, 0.03)], 0.058, 0.05, Props.BONE, 7)
	s.stuff = Sculpt.Stuff.BARK
	var bark := Color("4a3a30")
	var foot := top_of_head + Vector3(0.2, 0.2, 0.03)
	var ends: Array[Vector3] = []
	s.tube([foot, foot + Vector3(0.03, 0.26, 0.02), foot + Vector3(0.0, 0.5, 0.05), foot + Vector3(0.05, 0.78, 0.04)], 0.042, 0.018, bark, 7)
	for k in 9:
		var t := 0.35 + 0.07 * k
		var a := k * 2.4
		var from := foot + Vector3(0.02, 0.78 * t, 0.03)
		var tip := from + Vector3(cos(a) * 0.3, 0.16 + 0.03 * (k % 3), sin(a) * 0.26) * (1.25 - t * 0.5)
		s.tube([from, from.lerp(tip, 0.5) + Vector3(0, 0.03, 0), tip], 0.018, 0.005, bark, 5)
		ends.append(tip)
		ends.append(from.lerp(tip, 0.6))
	# Roots that hold on to the skull.
	for k in 4:
		s.tube([foot, foot + Vector3(-0.07 * k, -0.11, -0.03), top_of_head + Vector3(0.05 - 0.05 * k, -0.02 - 0.03 * k, -0.07 + 0.05 * k)], 0.02, 0.005, bark, 5)
	s.stuff = Sculpt.Stuff.CLOTH
	for e in ends:
		for k in 7:
			s.ball(Vector3(0.042, 0.006, 0.026), e + Vector3(s.rng.randf_range(-0.09, 0.09), s.rng.randf_range(-0.06, 0.07), s.rng.randf_range(-0.09, 0.09)), s.vary([Color("b8431c"), Color("d07a24"), Color("8c2418")][k % 3], 0.2), 0.0, 0, Vector3(s.rng.randf_range(-50, 50), k * 51.0, s.rng.randf_range(-50, 50)))
	# A red ribbon, left from a better autumn.
	s.tube([top_of_head + Vector3(-0.28, 0.42, 0.04), top_of_head + Vector3(-0.31, 0.28, 0.08), top_of_head + Vector3(-0.28, 0.12, 0.1)], 0.014, 0.008, Color("9c1f1c"), 4)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3.ONE * 0.021, Vector3(side * 0.0735, 0.06, -0.103), EYES, 0.0, 2)
	_crown = s.mesh()
	return _crown


## Thorn stems over its back and round its neck.
static func _make_mantle() -> ArrayMesh:
	if _mantle != null:
		return _mantle
	var s := Sculpt.new(12)
	s.floor_dark = 0.0
	s.stuff = Sculpt.Stuff.BARK
	for k in 7:
		var z := lerpf(-0.56, 0.5, k / 6.0)
		var line: Array = []
		for i in 9:
			var a := lerpf(-1.9, 1.9, i / 8.0) + (k % 2) * 0.2
			line.append(Vector3(sin(a) * 0.255, cos(a) * 0.27 + 0.03, z + sin(i * 1.3 + k) * 0.1))
		s.tube(line, 0.024, 0.01, s.vary(Color("3a2b21"), 0.2), 5)
		for i in 8:
			var at: Vector3 = (line[i] as Vector3).lerp(line[i + 1], 0.5)
			var out := Vector3(at.x, at.y - 0.03, 0).normalized()
			s.tube([at, at + out * 0.1 + Vector3(0, 0, 0.05)], 0.011, 0.001, Color("7a3324"), 4)
	s.stuff = Sculpt.Stuff.CLOTH
	for k in 34:
		var a := s.rng.randf_range(-1.3, 1.3)
		s.ball(Vector3(0.045, 0.008, 0.03), Vector3(sin(a) * 0.27, cos(a) * 0.285 + 0.03, s.rng.randf_range(-0.6, 0.6)), s.vary(Color("a8481e"), 0.25), 0.0, 0, Vector3(0, k * 40.0, rad_to_deg(-a)))
	_mantle = s.mesh()
	return _mantle


func _process(delta: float) -> void:
	_time += delta
	var speed := (global_position - _was).length() / maxf(delta, 0.001)
	_was = global_position
	if speed > 60.0:
		speed = 0.0
	_hard = move_toward(_hard, clampf(speed / 14.0, 0.0, 1.0), delta * 5.0)
	_turns += delta * speed * 0.15
	_rear = move_toward(_rear, _rear_to, delta * _rear_speed)
	var legs := maxf(_hard, 0.25 if speed > 0.5 else 0.0)
	ForestBodies.stride(joints, _turns, legs, speed > 9.0)
	var torso: Node3D = joints[&"torso"]
	var lift := maxf(0.0, _rear)
	torso.position.y = 1.07375 + absf(sin(_turns * TAU)) * 0.1 * _hard + lift * 0.34 - (0.28 if dazed else 0.0) * smoothstep(0.0, 1.0, _daze)
	_daze = move_toward(_daze, 1.0 if dazed else 0.0, delta * 3.0)
	torso.rotation = Vector3(cos(_turns * TAU) * 0.12 * _hard + _rear * 0.62, 0, 0.16 * _daze * sin(_time * 2.2)) + _pose_now[&"torso"]
	# Rearing folds the front legs, kicking throws the back ones out.
	for side: String in ["l", "r"]:
		(joints[StringName("leg_f" + side)] as Node3D).rotation.x += lift * (0.9 if side == "l" else 0.55) - 0.35 * _daze
		(joints[StringName("shin_f" + side)] as Node3D).rotation.x -= lift * 1.5 - 0.9 * _daze
		(joints[StringName("leg_b" + side)] as Node3D).rotation.x -= lift * 0.6
		(joints[StringName("leg_b" + side)] as Node3D).rotation += _pose_now[&"leg_bl"]
		(joints[StringName("shin_b" + side)] as Node3D).rotation += _pose_now[&"shin_bl"]
	var neck: Node3D = joints[&"neck"]
	var head: Node3D = joints[&"head"]
	neck.rotation = _pose_now[&"neck"] + Vector3(lerpf(0.1, -1.5, grazing) - 0.35 * _hard + sin(_time * 1.1) * 0.03 - 0.8 * _daze, sin(_time * 2.6) * 0.3 * _daze, 0)
	head.rotation = _pose_now[&"head"] + Vector3(lerpf(0.0, 0.45, grazing) + 0.2 * _hard, 0, 0)
	(joints[&"tail"] as Node3D).rotation = Vector3(0.7 * _hard, sin(_time * 3.0) * 0.15, 0)
	# One beat for every half turn of the legs.
	var step := int(_turns * 2.0)
	if step != _last_step:
		_last_step = step
		if speed > 1.5:
			_sound("hart_hoof")


var _daze: float = 0.0


func rear(to: float, speed: float = 3.0) -> void:
	_rear_to = to
	_rear_speed = speed


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	var seconds: float = info.get("seconds", 0.5)
	match id:
		&"sweep_up":
			pose(&"sweep", {&"neck": Vector3(-46, 52, 0), &"head": Vector3(-14, 10, 0)}, seconds * 0.9)
		&"sweep":
			strike(&"swept", {&"neck": Vector3(-40, -62, 0), &"head": Vector3(-22, -16, 14), &"torso": Vector3(0, -8, 0)}, 0.13, 0.3)
			_sound("swing_barrow_knight")
		&"paw":
			# Head down, antlers forward: this is the whole warning, so it has to be big.
			pose(&"paw", {&"neck": Vector3(-66, 0, 0), &"head": Vector3(-38, 0, 0), &"torso": Vector3(-9, 0, 0)}, seconds * 0.35)
			_sound("hart_bark")
		&"run":
			rear(0.0, 8.0)
			pose(&"run", {&"neck": Vector3(-42, 0, 0), &"head": Vector3(-34, 0, 0)}, 0.1)
		&"stop":
			rear(0.0)
			relax(0.4)
		&"kick_up":
			pose(&"kick", {&"torso": Vector3(-13, 0, 0), &"neck": Vector3(-25, 35, 0), &"leg_bl": Vector3(25, 0, 0), &"shin_bl": Vector3(-35, 0, 0)}, seconds * 0.8)
		&"kick":
			strike(&"kicked", {&"torso": Vector3(-26, 0, 0), &"leg_bl": Vector3(-62, 0, 0), &"shin_bl": Vector3(40, 0, 0)}, 0.09, 0.25)
			_sound("hart_hoof")
		&"roar_up":
			rear(1.0, 1.6)
			pose(&"roar", {&"neck": Vector3(34, 0, 0), &"head": Vector3(38, 0, 0)}, seconds * 0.7)
			_sound("hart_roar")
		&"roar":
			rear(0.0, 5.0)
			strike(&"roared", {&"neck": Vector3(-30, 0, 0), &"head": Vector3(-10, 0, 0)}, 0.14, 0.5)
		&"dazed":
			dazed = true
			rear(0.0, 8.0)
			relax(0.2)
			_sound("hart_bark")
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
	_sound("hart_roar")
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", PI * 0.48, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return 5.0


func get_up() -> void:
	rotation.z = 0.0
	set_process(true)
