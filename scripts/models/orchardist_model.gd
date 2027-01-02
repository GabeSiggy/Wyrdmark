class_name OrchardistModel
extends CharacterModel
## The Last Orchardist: 3.5 m tall, a face of pale bark without a mouth, a long coat, shears as long as a
## man, and the orchard's clock on their chest (specs/glassmere/orchardist.md). A stand-in until
## ChatGPT's model is there.

const SIZE := 1.72
const COAT := Color("39402c")
const LINING := Color("5a2a1c")
const FACE := Color("d8cdb4")
const BARK := Color("4a3a2c")
static var _made: Dictionary[StringName, ArrayMesh] = {}

## Stolen seconds: nothing on them sways.
var stopped: bool = false
## How far the shears are open, in radians.
var open: float = 0.12
var _open_to: float = 0.12
var _steps: float = 0.0
var _toll: float = 0.0
var _clock: StandardMaterial3D


func build() -> OrchardistModel:
	body_material = CharacterModel.mat(Color.WHITE)
	var root := Node3D.new()
	root.scale = Vector3.ONE * SIZE
	add_child(root)
	var hips := joint(&"hips", root, Vector3(0, 1.02, 0))
	var torso := joint(&"torso", hips, Vector3.ZERO)
	var head := joint(&"head", torso, Vector3(0, 0.66, -0.03), Vector3(-10, 0, 0))
	_show(hips, &"coat", _coat)
	_show(torso, &"torso", _torso)
	_show(head, &"head", _head)
	for side: float in [-1.0, 1.0]:
		var id := "r" if side > 0.0 else "l"
		var arm := joint(StringName("arm_" + id), torso, Vector3(side * 0.23, 0.48, 0), Vector3(16, 0, side * 7))
		_show(arm, StringName("arm_" + id), _arm.bind(side))
		var hand := joint(StringName("hand_" + id), arm, Vector3(side * 0.04, -0.4, 0), Vector3(38, 0, 0))
		_show(hand, StringName("hand_" + id), _hand)
	# Both blades turn on one bolt, in the right hand.
	var shears := joint(&"shears", joints[&"hand_r"], Vector3(0, -0.42, -0.06), Vector3(-52, 0, 0))
	for side: float in [-1.0, 1.0]:
		var blade := joint(StringName("blade_" + ("r" if side > 0.0 else "l")), shears, Vector3.ZERO)
		_show(blade, StringName("blade_" + ("r" if side > 0.0 else "l")), _blade.bind(side))
	var swing := joint(&"clock", torso, Vector3(0, 0.36, -0.2))
	_show(swing, &"clock", _clock_case)
	_clock = StandardMaterial3D.new()
	_clock.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_clock.albedo_color = Color(1.6, 1.25, 0.7)
	part(swing, CharacterModel.rod(0.062, 0.062, 0.006, 20), Vector3(0, -0.19, -0.022), _clock, Vector3(90, 0, 0))
	top = 3.75
	return self


func _show(on: Node3D, id: StringName, how: Callable) -> void:
	if not _made.has(id):
		var s := Sculpt.new(hash(id) % 999)
		s.stuff = Sculpt.Stuff.CLOTH
		s.floor_dark = 0.0
		s.jitter = 0.03
		how.call(s)
		_made[id] = s.mesh()
	var m := MeshInstance3D.new()
	m.mesh = _made[id]
	on.add_child(m)


static func _coat(s: Sculpt) -> void:
	s.lathe([Vector2(0.3, 0.02), Vector2(0.27, 0.35), Vector2(0.2, 0.8), Vector2(0.17, 1.04)], Vector3(0, -1.02, 0), COAT.darkened(0.3), 18)
	for k in 20:
		var a := TAU * k / 20.0
		# Open at the front, where the apron hangs.
		if absf(angle_difference(a, -PI * 0.5)) < 0.42:
			continue
		var out := Vector3(cos(a), 0, sin(a) * 0.9)
		s.tube([out * 0.18, out * 0.26 + Vector3(0, -0.45, 0), out * (0.36 + 0.03 * sin(k * 3.0)) + Vector3(0, -0.98, 0.04)], 0.055, 0.065, s.vary(COAT, 0.14), 6)
		s.tube([out * 0.36 + Vector3(0, -0.96, 0.04), out * 0.38 + Vector3(0, -1.01, 0.05)], 0.06, 0.02, LINING, 5)
	s.stuff = Sculpt.Stuff.PLANKS
	s.stuff = Sculpt.Stuff.CLOTH
	s.box(Vector3(0.27, 0.72, 0.02), Vector3(0, -0.42, -0.24), Color("7c6a48"), Vector3(7, 0, 0), Vector2(0.8, 1.0))
	s.box(Vector3(0.2, 0.16, 0.03), Vector3(0, -0.34, -0.255), Color("6a5838"), Vector3(7, 0, 0))
	for k in 3:
		s.tube([Vector3(-0.06 + k * 0.06, -0.24, -0.27), Vector3(-0.07 + k * 0.07, -0.12, -0.29)], 0.012, 0.005, Color("8a6c38"), 5)
	s.stuff = Sculpt.Stuff.BARK
	for side: float in [-1.0, 1.0]:
		for k in 4:
			s.tube([Vector3(side * 0.11, -0.95, -0.05), Vector3(side * (0.1 + 0.04 * (k - 1.5)), -1.0, -0.18), Vector3(side * 0.11 + 0.06 * (k - 1.5), -1.02, -0.32)], 0.035, 0.008, BARK, 5)


static func _torso(s: Sculpt) -> void:
	s.pen = Transform3D(Basis.from_scale(Vector3(1.2, 1.0, 0.85)), Vector3.ZERO)
	s.lathe([Vector2(0.18, -0.02), Vector2(0.155, 0.16), Vector2(0.2, 0.4), Vector2(0.19, 0.5), Vector2(0.1, 0.6), Vector2(0.07, 0.72)], Vector3.ZERO, COAT, 16)
	s.pen = Transform3D.IDENTITY
	# A heavy collar, turned up, and moss on the shoulders.
	for k in 11:
		var a := lerpf(-2.3, 2.3, k / 10.0) + PI * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		s.tube([out * 0.15 + Vector3(0, 0.5, 0), out * 0.2 + Vector3(0, 0.72 + 0.06 * sin(a), 0)], 0.05, 0.03, s.vary(COAT.darkened(0.15), 0.12), 6)
	for side: float in [-1.0, 1.0]:
		for k in 9:
			s.ball(Vector3(0.07, 0.035, 0.06), Vector3(side * (0.14 + 0.02 * (k % 4)), 0.5 - 0.012 * (k % 4), -0.1 + 0.026 * k), s.vary(Color("6f7a34"), 0.25), 0.25, 1)
	s.tube([Vector3(-0.2, 0.02, 0), Vector3(0, 0.0, -0.17), Vector3(0.2, 0.02, 0), Vector3(0, 0.02, 0.17), Vector3(-0.2, 0.02, 0)], 0.028, 0.028, Color("4b3220"), 6)
	s.stuff = Sculpt.Stuff.HAY
	s.lathe([Vector2(0.1, 0), Vector2(0.17, 0.2), Vector2(0.18, 0.36)], Vector3(0, 0.1, 0.3), Color("8a6c38"), 12)
	s.stuff = Sculpt.Stuff.CLOTH
	for k in 7:
		s.ball(Vector3.ONE * 0.055, Vector3(cos(k * 2.4) * 0.09, 0.45 + (k % 3) * 0.03, 0.3 + sin(k * 2.4) * 0.09), Color("b3261c"), 0.0, 1)


static func _head(s: Sculpt) -> void:
	s.stuff = Sculpt.Stuff.BARK
	# A long mask of pale bark: two slits, a ridge, no mouth.
	s.ball(Vector3(0.105, 0.19, 0.11), Vector3(0, 0.15, 0.01), BARK, 0.08, 2)
	s.ball(Vector3(0.09, 0.185, 0.045), Vector3(0, 0.145, -0.085), FACE, 0.03, 3)
	s.tube([Vector3(0, 0.27, -0.12), Vector3(0, 0.15, -0.142), Vector3(0, 0.06, -0.13)], 0.014, 0.01, FACE.darkened(0.1), 5)
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.022, 0.178, -0.13), Vector3(side * 0.045, 0.186, -0.127), Vector3(side * 0.068, 0.176, -0.112)], 0.011, 0.005, Color("120c08"), 5)
		s.tube([Vector3(side * 0.02, 0.215, -0.13), Vector3(side * 0.075, 0.212, -0.105)], 0.012, 0.005, FACE.darkened(0.22), 5)
		for k in 3:
			s.tube([Vector3(side * 0.03, 0.03 + k * 0.03, -0.128), Vector3(side * 0.06, 0.02 + k * 0.035, -0.11)], 0.004, 0.002, FACE.darkened(0.45), 4)
	s.tube([Vector3(0, -0.1, 0.03), Vector3(0, 0.03, 0.0)], 0.055, 0.06, BARK, 8)
	# A crown of bare twigs, with one apple that never fell.
	for k in 13:
		var a := lerpf(-2.5, 2.5, k / 12.0) + PI * 0.5
		var root := Vector3(cos(a) * 0.08, 0.26, sin(a) * 0.08 + 0.01)
		var high := 0.22 + 0.16 * absf(sin(k * 2.1))
		var tip := root + Vector3(cos(a) * 0.14, high, sin(a) * 0.14)
		s.tube([root, root.lerp(tip, 0.5) + Vector3(0.02 * sin(k * 5.0), 0, 0), tip], 0.016, 0.003, BARK.darkened(0.2), 5)
		s.tube([root.lerp(tip, 0.55), root.lerp(tip, 0.7) + Vector3(0.07 * sin(k * 4.0), 0.08, 0.05 * cos(k * 4.0))], 0.008, 0.002, BARK.darkened(0.2), 4)
	s.stuff = Sculpt.Stuff.CLOTH
	s.ball(Vector3(0.042, 0.04, 0.042), Vector3(0.17, 0.44, -0.02), Color("c42c1e"), 0.0, 2)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.011, 0.006, 0.006), Vector3(side * 0.045, 0.181, -0.134), Color(1.4, 2.0, 2.3), 0.0, 1)


static func _arm(s: Sculpt, side: float) -> void:
	s.tube([Vector3.ZERO, Vector3(side * 0.05, -0.2, 0.01), Vector3(side * 0.04, -0.4, 0)], 0.08, 0.06, COAT, 9)


static func _hand(s: Sculpt) -> void:
	s.tube([Vector3.ZERO, Vector3(0, -0.18, -0.01), Vector3(0, -0.33, -0.02)], 0.06, 0.07, COAT, 9)
	s.stuff = Sculpt.Stuff.BARK
	s.tube([Vector3(0, -0.28, -0.02), Vector3(0, -0.4, -0.03)], 0.035, 0.03, BARK, 7)
	for f in 4:
		var x := (f - 1.5) * 0.02
		s.tube([Vector3(x, -0.4, -0.03), Vector3(x * 1.6, -0.47, -0.05), Vector3(x * 1.4, -0.52, -0.1), Vector3(x, -0.49, -0.14)], 0.013, 0.006, BARK, 5)


## One half of the shears: a handle behind the bolt and a blade 1.1 m long before it.
static func _blade(s: Sculpt, side: float) -> void:
	s.stuff = Sculpt.Stuff.WOOD
	s.tube([Vector3(0, 0, 0.02), Vector3(-side * 0.07, 0, 0.3), Vector3(-side * 0.05, 0, 0.58)], 0.022, 0.03, Color("6b4a2e"), 7)
	s.stuff = Sculpt.Stuff.IRON
	s.cyl(0.04, 0.04, 0.05, Vector3.ZERO, Color("2e2c2e"), 10)
	var edge := Color("aab4b8")
	var back := Color("56585c")
	var last: Array[Vector3] = []
	for i in 9:
		var t := i / 8.0
		var z := -0.05 - 1.1 * t
		var wide := 0.1 * sin(PI * minf(1.0, 0.25 + t * 0.75)) + 0.004
		var inner := Vector3(side * 0.006, 0, z)
		var outer := Vector3(side * (0.006 + wide), 0.0, z)
		var ridge := Vector3(side * (0.006 + wide * 0.65), 0.018, z)
		var under := Vector3(ridge.x, -0.018, z)
		if not last.is_empty():
			for both: Array in [[last[0], inner, ridge, last[2], edge], [last[2], ridge, outer, last[1], back], [last[0], inner, under, last[3], edge], [last[3], under, outer, last[1], back]]:
				s.quad(both[0], both[1], both[2], both[3], both[4])
				s.quad(both[3], both[2], both[1], both[0], both[4])
		last = [inner, outer, ridge, under]


static func _clock_case(s: Sculpt) -> void:
	s.stuff = Sculpt.Stuff.BRONZE
	s.tube([Vector3(-0.09, 0.14, 0.03), Vector3(-0.02, -0.08, 0), Vector3(0, -0.11, 0)], 0.008, 0.008, Color("b58a3c"), 5)
	s.tube([Vector3(0.09, 0.14, 0.03), Vector3(0.02, -0.08, 0), Vector3(0, -0.11, 0)], 0.008, 0.008, Color("b58a3c"), 5)
	var rim: Array = []
	for k in 21:
		rim.append(Vector3(cos(k * TAU / 20.0) * 0.07, -0.19 + sin(k * TAU / 20.0) * 0.07, -0.01))
	s.tube(rim, 0.014, 0.014, Color("c8963c"), 6)
	s.ball(Vector3(0.07, 0.07, 0.012), Vector3(0, -0.19, 0.0), Color("8a6428"), 0.0, 2)
	# Both hands almost at twelve.
	s.tube([Vector3(0, -0.19, -0.03), Vector3(-0.005, -0.135, -0.03)], 0.004, 0.003, Color("17110c"), 4)
	s.tube([Vector3(0, -0.19, -0.03), Vector3(-0.018, -0.155, -0.03)], 0.005, 0.004, Color("17110c"), 4)


func _process(delta: float) -> void:
	if stopped:
		delta *= 0.0
	super._process(delta)
	open = move_toward(open, _open_to, delta * 9.0)
	for side: float in [-1.0, 1.0]:
		(joints[StringName("blade_" + ("r" if side > 0.0 else "l"))] as Node3D).rotation.y = -side * open
	var speed := 0.0
	if host is CharacterBody3D:
		speed = Vector2((host as CharacterBody3D).velocity.x, (host as CharacterBody3D).velocity.z).length()
	_steps += delta * speed * 0.42
	(joints[&"hips"] as Node3D).position.y = 1.02 + absf(sin(_steps * PI)) * 0.03 * minf(1.0, speed)
	(joints[&"hips"] as Node3D).rotation.z += sin(_steps * PI) * 0.05 * minf(1.0, speed)
	_toll = move_toward(_toll, 0.0, delta * 1.1)
	(joints[&"clock"] as Node3D).rotation = Vector3(0, 0, sin(_time * (3.14 + 6.0 * _toll)) * (0.14 + 0.5 * _toll))
	_clock.albedo_color = Color(1.6, 1.25, 0.7) * (1.0 + 2.5 * _toll)


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	var seconds: float = info.get("seconds", 0.5)
	match id:
		&"shears_up":
			_open_to = 0.6
			pose(&"shears", {&"arm_r": Vector3(38, -25, 20), &"arm_l": Vector3(25, 0, 0), &"torso": Vector3(8, -28, 0)}, seconds * 0.8)
		&"shears":
			_open_to = 0.0
			strike(&"snip", {&"arm_r": Vector3(72, 0, -18), &"arm_l": Vector3(50, 0, 10), &"torso": Vector3(-20, 18, 0)}, 0.09, 0.25)
			_sound("orchard_snip")
		&"long_up":
			# Straight up over the head: a line straight ahead.
			_open_to = 0.0
			pose(&"long", {&"arm_r": Vector3(150, 0, -12), &"arm_l": Vector3(150, 0, 12), &"torso": Vector3(16, 0, 0), &"head": Vector3(-10, 0, 0)}, seconds * 0.7)
		&"long":
			_open_to = 0.12
			strike(&"longed", {&"arm_r": Vector3(48, 0, -10), &"arm_l": Vector3(45, 0, 10), &"torso": Vector3(-34, 0, 0)}, 0.1, 0.4)
		&"wide_up":
			# Out to the side: an arc.
			_open_to = 0.0
			pose(&"wide", {&"arm_r": Vector3(70, -75, 30), &"arm_l": Vector3(20, 0, 0), &"torso": Vector3(0, -48, 0)}, seconds * 0.7)
		&"wide":
			_open_to = 0.12
			strike(&"wided", {&"arm_r": Vector3(75, 60, -25), &"arm_l": Vector3(30, 0, -20), &"torso": Vector3(-8, 46, 0)}, 0.14, 0.4)
		&"chime":
			pose(&"chime", {&"arm_l": Vector3(62, 0, 30), &"hand_l": Vector3(70, 0, 0), &"head": Vector3(-22, 0, 0), &"arm_r": Vector3(-10, 0, 8)}, 0.4)
		&"toll":
			_toll = 1.0
		&"chimed":
			_open_to = 0.0
			strike(&"chimed", {&"head": Vector3(24, 0, 0), &"arm_l": Vector3(20, 0, -30), &"torso": Vector3(10, 0, 0)}, 0.12, 0.6)
			_sound("orchard_snip")
		&"graft":
			pose(&"graft", {&"arm_l": Vector3(95, 0, -25), &"hand_l": Vector3(-30, 0, 0), &"torso": Vector3(-6, 18, 0)}, seconds * 0.6)
			get_tree().create_timer(seconds + 0.3).timeout.connect(func() -> void:
				if current_pose == &"graft":
					relax(0.4))
		_:
			return super.play_tell(id, info)
	return true


func cancel_tells() -> void:
	stopped = false
	_open_to = 0.12
	relax(0.3)


func fall_down() -> float:
	_sound("orchard_bell")
	pose(&"dead", {&"hips": Vector3(-20, 0, 0), &"torso": Vector3(-62, 0, 0), &"head": Vector3(-30, 0, 0), &"arm_r": Vector3(40, 0, 0), &"arm_l": Vector3(40, 0, 0)}, 1.6)
	var tw := create_tween()
	tw.tween_property(self, "position:y", -0.9, 1.6).set_ease(Tween.EASE_IN)
	return 5.0


func get_up() -> void:
	position.y = 0.0
	cancel_tells()
