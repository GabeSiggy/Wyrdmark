class_name KilnModel
extends CharacterModel
## The Hollow Kiln: a split oak 8 m tall on seven roots, with a charcoal fire inside (specs/glassmere/kiln.md).
## Four plates of thick bark burn off one by one, and at the end the trunk splits open. Made by script, a
## stand-in until ChatGPT's model is there.

const BARK := Color("4a392c")
const CHAR := Color("1f1714")
const PLATE := Color("5a4030")
const HOT := Color(3.2, 1.1, 0.25)
const ROOTS := 7
static var _made: Dictionary[StringName, ArrayMesh] = {}

var plates: Array[MeshInstance3D] = []
var _steps: float = 0.0
var _split: float = 0.0
var _split_to: float = 0.0
## How hard it burns: 1 is its everyday fire.
var _heat: float = 1.0
var _heat_to: float = 1.0
var _fires: Array[Node3D] = []
var _lamp: OmniLight3D


func build() -> KilnModel:
	body_material = CharacterModel.mat(Color.WHITE)
	var hips := joint(&"hips", self, Vector3(0, 1.7, 0))
	var torso := joint(&"torso", hips, Vector3.ZERO)
	_show(torso, &"core", _core)
	for side: float in [-1.0, 1.0]:
		var id := "r" if side > 0.0 else "l"
		var half := joint(StringName("half_" + id), torso, Vector3(side * 0.25, 0, 0))
		_show(half, StringName("half_" + id), _half.bind(side))
		for k in 2:
			plates.append(_show(half, StringName("plate_%s%d" % [id, k]), _plate.bind(side, k)))
		var arm := joint(StringName("arm_" + id), half, Vector3(side * 0.75, 3.5, 0))
		_show(arm, StringName("arm_" + id), _bough.bind(side))
	for k in ROOTS:
		var a := TAU * (k + 0.5) / ROOTS
		var root := joint(StringName("root_%d" % k), hips, Vector3(sin(a) * 0.85, 0.1, cos(a) * 0.85))
		_show(root, StringName("root_%d" % k), _root.bind(a))
	for k in 3:
		var s := Sculpt.new(70 + k)
		_fire(s)
		_fires.append(s.commit(torso, 0.0, 1.8, false))
		_fires[k].position = [Vector3(0, -0.2, -1.15), Vector3(0.1, 1.3, -1.05), Vector3(0, 4.0, 0)][k]
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.55, 0.22)
	_lamp.omni_range = 12.0
	_lamp.position = Vector3(0, 1.6, -1.9)
	torso.add_child(_lamp)
	top = 8.6
	return self


func _show(on: Node3D, id: StringName, how: Callable) -> MeshInstance3D:
	if not _made.has(id):
		var s := Sculpt.new(hash(id) % 997)
		s.stuff = Sculpt.Stuff.BARK
		s.floor_dark = 0.0
		s.jitter = 0.05
		how.call(s)
		_made[id] = s.mesh()
	var m := MeshInstance3D.new()
	m.mesh = _made[id]
	on.add_child(m)
	return m


## Where the trunk is round at this height (from the hips), and how wide.
static func _wide(y: float) -> float:
	return 1.35 + 0.5 * exp(-y * 1.6) - 0.1 * y + 0.35 * smoothstep(3.0, 4.6, y)


static func _core(s: Sculpt) -> void:
	# The burning inside, seen through the split.
	s.stuff = Sculpt.Stuff.PEAT
	s.lathe([Vector2(1.0, -0.2), Vector2(0.95, 1.5), Vector2(0.75, 3.4), Vector2(0.6, 4.4)], Vector3.ZERO, Color("120c0a"), 14)
	s.layer = Sculpt.Layer.GLOW
	for k in 46:
		var y := s.rng.randf_range(0.0, 4.0)
		var a := s.rng.randf_range(-0.85, 0.85)
		s.ball(Vector3(0.13, 0.09, 0.08) * s.rng.randf_range(0.6, 1.4), Vector3(sin(a) * 0.95, y, -cos(a) * (1.0 - y * 0.07)), HOT * s.rng.randf_range(0.35, 1.0), 0.2, 1)


static func _half(s: Sculpt, side: float) -> void:
	# Ribs of old wood round the back. The front stays open: a tall, crooked split.
	for k in 11:
		var a := lerpf(0.3, PI + 0.1, k / 10.0)
		var line: Array = []
		for i in 8:
			var y := lerpf(-0.5, 4.9 + 0.5 * sin(k * 2.0), i / 7.0)
			var gap := 0.14 * sin(y * 2.3 + 1.0) * (1.0 if k == 0 else 0.0)
			var r := _wide(maxf(0.0, y))
			line.append(Vector3(side * (sin(a) * r + gap) - side * 0.25, y, -cos(a) * r))
		s.tube(line, 0.36, 0.24, s.vary(BARK if k % 3 else BARK.darkened(0.25), 0.15), 8)
	# Charred lips of the split, and one eye: a knot hole with fire behind it.
	var eye := Vector3(side * 0.62 - side * 0.25, 3.25 + side * 0.12, -1.28)
	s.tube([eye + Vector3(-0.27, -0.05, 0), eye + Vector3(0, 0.24, -0.1), eye + Vector3(0.27, 0.02, 0), eye + Vector3(0, -0.2, -0.08), eye + Vector3(-0.27, -0.05, 0)], 0.1, 0.1, CHAR, 6)
	s.tube([eye + Vector3(-side * 0.3, 0.1, -0.1), eye + Vector3(side * 0.05, 0.36, -0.22), eye + Vector3(side * 0.5, 0.55, 0.05)], 0.14, 0.07, BARK.darkened(0.3), 6)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(0.2, 0.14, 0.08), eye, HOT * 1.1, 0.1, 2)
	# Cracks that glow where the bark has gone.
	for k in 7:
		var a := lerpf(0.7, 2.9, k / 6.0)
		var line: Array = []
		for i in 5:
			var y := 0.5 + k % 3 * 0.9 + i * 0.28
			var r := _wide(y) + 0.3
			line.append(Vector3(side * sin(a + 0.07 * sin(i * 3.0)) * r - side * 0.25, y, -cos(a + 0.07 * sin(i * 3.0)) * r))
		s.tube(line, 0.035, 0.012, HOT * 0.6, 4)


## A slab of thick, mossy bark over the ribs. 0 is the front one, 1 the back one.
static func _plate(s: Sculpt, side: float, which: int) -> void:
	var from := 0.62 if which == 0 else 1.75
	for row in 5:
		for k in 4:
			var a := from + (k + 0.5) * 0.26 + 0.05 * sin(row * 2.0)
			var y := 0.2 + row * 0.62 + 0.12 * sin(k * 2.2 + row)
			if which == 0 and row == 4 and k < 2:
				# Not over the eye.
				continue
			var r := _wide(y) + 0.3
			s.ball(Vector3(0.24, 0.62, 0.15), Vector3(side * sin(a) * r - side * 0.25, y, -cos(a) * r), s.vary(PLATE, 0.18), 0.18, 2, Vector3(0, -side * rad_to_deg(a), 0))
	s.stuff = Sculpt.Stuff.CLOTH
	for k in 16:
		var a := from + s.rng.randf_range(0.0, 1.05)
		var y := s.rng.randf_range(0.2, 2.9)
		var r := _wide(y) + 0.42
		s.ball(Vector3(0.2, 0.13, 0.07), Vector3(side * sin(a) * r - side * 0.25, y, -cos(a) * r), s.vary(Color("59602a"), 0.3), 0.3, 1, Vector3(0, -side * rad_to_deg(a), 0))


## A great bough with its twigs, reaching up and out.
static func _bough(s: Sculpt, side: float) -> void:
	var ends: Array = []
	for k in 4:
		var out := Vector3(side * (1.0 + 0.35 * k), 1.3 + 0.55 * absf(sin(k * 1.9)), 0.9 * sin(k * 2.1 + side))
		var line: Array = [Vector3(0, -0.5, 0), out * 0.45 + Vector3(0, 0.15, 0), out, out * 1.45 + Vector3(0, 0.5, 0)]
		s.tube(line, 0.3 - 0.035 * k, 0.05, s.vary(BARK.darkened(0.15), 0.15), 7)
		ends.append(line)
	for line: Array in ends:
		for k in 5:
			var from: Vector3 = (line[1] as Vector3).lerp(line[3], k / 5.0 + 0.1)
			var tip := from + Vector3(side * s.rng.randf_range(0.0, 0.8), s.rng.randf_range(0.3, 1.0), s.rng.randf_range(-0.7, 0.7))
			s.tube([from, from.lerp(tip, 0.5) + Vector3(0, -0.08, 0), tip], 0.06, 0.012, CHAR, 5)
			if k % 2 == 0:
				s.layer = Sculpt.Layer.GLOW
				s.ball(Vector3.ONE * 0.045, tip, HOT * 0.9, 0.0, 1)
				s.layer = Sculpt.Layer.SOLID
			else:
				s.stuff = Sculpt.Stuff.CLOTH
				for j in 5:
					s.ball(Vector3(0.17, 0.015, 0.1), tip + Vector3(s.rng.randf_range(-0.3, 0.3), s.rng.randf_range(-0.25, 0.15), s.rng.randf_range(-0.3, 0.3)), s.vary(Color("c4481c"), 0.3), 0.0, 0, Vector3(s.rng.randf_range(-50, 50), j * 70.0, 20))
				s.stuff = Sculpt.Stuff.BARK


static func _root(s: Sculpt, a: float) -> void:
	var out := Vector3(sin(a), 0, cos(a))
	var side := Vector3(cos(a), 0, -sin(a))
	s.tube([Vector3(0, 0.4, 0) - out * 0.3, out * 0.55 + Vector3(0, 0.05, 0), out * 1.15 + Vector3(0, -0.85, 0), out * 1.5 + Vector3(0, -1.72, 0)], 0.5, 0.2, s.vary(BARK.darkened(0.12), 0.1), 8)
	for k in 3:
		s.tube([out * 1.4 + Vector3(0, -1.55, 0), out * 1.8 + side * (k - 1) * 0.35 + Vector3(0, -1.68, 0), out * 2.25 + side * (k - 1) * 0.75 + Vector3(0, -1.76, 0)], 0.15, 0.02, BARK.darkened(0.25), 6)


static func _fire(s: Sculpt) -> void:
	for k in 3:
		s.fire(Vector3(0.28 * (k - 1), 0, 0.1 * (k % 2)), 2.3 + 0.7 * (k % 2), Color(0.9, 0.34, 0.07))


## A mouth of fire in the side of the trunk that you can break (HK6). Its front is -Z.
static func vent() -> Node3D:
	if not _made.has(&"vent"):
		var s := Sculpt.new(9)
		s.stuff = Sculpt.Stuff.BARK
		s.floor_dark = 0.0
		var rim: Array = []
		for k in 13:
			rim.append(Vector3(cos(k * TAU / 12.0) * 0.55, 1.9 + sin(k * TAU / 12.0) * 0.68, 0.06 * sin(k * 3.0)))
		s.tube(rim, 0.2, 0.2, CHAR, 7)
		s.layer = Sculpt.Layer.GLOW
		s.ball(Vector3(0.5, 0.62, 0.16), Vector3(0, 1.9, 0.05), HOT * 1.2, 0.15, 2)
		_made[&"vent"] = s.mesh()
	var n := MeshInstance3D.new()
	n.mesh = _made[&"vent"]
	var out := Sculpt.new(10)
	out.fire(Vector3(0, 1.5, -0.35), 1.5, Color(0.8, 0.3, 0.06))
	out.commit(n, 0.0, 1.8, false)
	return n


# ---------------------------------------------------------------- what the fight asks for

func show_bark(many: int) -> void:
	for k in plates.size():
		plates[[0, 3, 1, 2][k]].visible = k < many


func split(on: bool) -> void:
	_split_to = 1.0 if on else 0.0
	_heat_to = 1.7 if on else 1.0


func _process(delta: float) -> void:
	super._process(delta)
	_split = move_toward(_split, _split_to, delta * 1.6)
	_heat = move_toward(_heat, _heat_to, delta * 1.5)
	for side: float in [-1.0, 1.0]:
		var half: Node3D = joints[&"half_r" if side > 0.0 else &"half_l"]
		half.rotation.z -= side * deg_to_rad(15.0) * _split
	for k in _fires.size():
		_fires[k].scale = Vector3.ONE * maxf(0.02, 0.35 + 0.6 * _heat if _heat < 1.0 else 0.75 + 0.2 * _heat)
	_lamp.light_energy = 3.0 * _heat * (0.9 + 0.1 * sin(_time * 11.0) + 0.06 * sin(_time * 23.0))
	var speed := 0.0
	if host is CharacterBody3D:
		speed = Vector2((host as CharacterBody3D).velocity.x, (host as CharacterBody3D).velocity.z).length()
	if current_pose == &"run":
		speed = 9.0
	_steps += delta * speed * 0.9
	var going := minf(1.0, speed * 0.5)
	for k in ROOTS:
		var a := TAU * (k + 0.5) / ROOTS
		# The roots lift one after another, like a crab's legs.
		var lift := maxf(0.0, sin(_steps + k * 2.7)) * going
		var root: Node3D = joints[StringName("root_%d" % k)]
		root.position = Vector3(sin(a) * 0.85, 0.1 + lift * 0.45, cos(a) * 0.85 - cos(_steps + k * 2.7) * 0.28 * going)
	(joints[&"hips"] as Node3D).rotation.z += sin(_steps * 0.5) * 0.04 * going


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	var seconds: float = info.get("seconds", 0.5)
	match id:
		&"stomp_up":
			pose(&"stomp", {&"hips": Vector3(14, 0, 0), &"arm_l": Vector3(0, 0, 12), &"arm_r": Vector3(0, 0, -12)}, seconds * 0.8)
		&"stomp":
			strike(&"stomped", {&"hips": Vector3(-12, 0, 0), &"arm_l": Vector3(0, 0, -14), &"arm_r": Vector3(0, 0, 14)}, 0.1, 0.25)
			_sound("kiln_stomp")
		&"breath_up":
			_heat = 2.4
			pose(&"breath", {&"torso": Vector3(16, 0, 0), &"half_l": Vector3(0, 0, -5), &"half_r": Vector3(0, 0, 5)}, seconds * 0.8)
		&"breath":
			_heat = 3.0
			strike(&"breathed", {&"torso": Vector3(-18, 0, 0), &"half_l": Vector3(0, 0, 8), &"half_r": Vector3(0, 0, -8)}, 0.12, 0.5)
		&"shake":
			strike(&"shake", {&"arm_l": Vector3(20, 0, 25), &"arm_r": Vector3(-20, 0, -25), &"torso": Vector3(0, 12, 0)}, 0.2, 0.3)
		&"root":
			strike(&"rooted", {&"hips": Vector3(-6, 0, 0)}, 0.15, 0.3)
		&"vents":
			_heat = 2.0
			pose(&"vents", {&"arm_l": Vector3(0, 0, -22), &"arm_r": Vector3(0, 0, 22)}, seconds * 0.8)
		&"inhale":
			_heat = 3.0
			pose(&"inhale", {&"half_l": Vector3(0, 0, 10), &"half_r": Vector3(0, 0, -10), &"arm_l": Vector3(0, 0, 18), &"arm_r": Vector3(0, 0, -18), &"torso": Vector3(-8, 0, 0)}, 0.5)
			get_tree().create_timer(seconds).timeout.connect(func() -> void:
				if current_pose == &"inhale":
					relax(0.5))
		&"split":
			_heat = 3.0
			strike(&"splitting", {&"torso": Vector3(12, 0, 0), &"arm_l": Vector3(0, 0, 25), &"arm_r": Vector3(0, 0, -25)}, 0.2, 0.7)
		&"run_up":
			_heat = 2.4
			pose(&"run_up", {&"hips": Vector3(13, 0, 0)}, seconds * 0.7)
		&"run":
			pose(&"run", {&"hips": Vector3(-17, 0, 0), &"arm_l": Vector3(-35, 0, 0), &"arm_r": Vector3(-35, 0, 0)}, 0.12)
		&"ran":
			relax(0.5)
		&"log":
			_heat_to = 3.2
			pose(&"log", {&"half_l": Vector3(0, 0, -6), &"half_r": Vector3(0, 0, 6), &"arm_l": Vector3(0, 0, -28), &"arm_r": Vector3(0, 0, 28), &"hips": Vector3(6, 0, 0)}, 1.0)
		_:
			return super.play_tell(id, info)
	if id == &"ran":
		_heat_to = 1.7 if _split_to > 0.0 else 1.0
	return true


func fall_down() -> float:
	_sound("kiln_bark")
	_heat_to = 0.0
	_split_to = 2.6
	pose(&"dead", {&"arm_l": Vector3(0, 0, 30), &"arm_r": Vector3(0, 0, -30)}, 1.4)
	var tw := create_tween()
	tw.tween_property(self, "position:y", -1.1, 1.8).set_ease(Tween.EASE_IN)
	return 5.0


func get_up() -> void:
	position.y = 0.0
	split(false)
	cancel_tells()
