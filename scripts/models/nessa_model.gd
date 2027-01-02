class_name NessaModel
extends CharacterModel
## Nessa of the Gale: a tall falconer sewn into a cloak of leaves, blind under a falcon's leather hood
## (specs/glassmere/nessa.md). The cloak is two wings. A stand-in until ChatGPT's model is there.

const SIZE := 1.27
const LEATHER := Color("3e2a1e")
const SKIN := Color("cdbfae")
const LEAVES: Array[Color] = [Color("2e2422"), Color("4b2822"), Color("3a2e26"), Color("a87c3c")]
static var _made: Dictionary[StringName, ArrayMesh] = {}

## 0 is a cloak, 1 is a pair of wings.
var spread: float = 0.0
var _spread_to: float = 0.0
var _flying: bool = false
var _beat: float = 0.0
var _air: float = 0.0


func build() -> NessaModel:
	body_material = CharacterModel.mat(Color.WHITE)
	var root := Node3D.new()
	root.scale = Vector3.ONE * SIZE
	add_child(root)
	var hips := joint(&"hips", root, Vector3(0, 1.0, 0))
	var torso := joint(&"torso", hips, Vector3.ZERO)
	var head := joint(&"head", torso, Vector3(0, 0.62, 0))
	_show(hips, &"skirt", _skirt)
	_show(torso, &"torso", _torso)
	_show(head, &"head", _head)
	for side: float in [-1.0, 1.0]:
		var id := "r" if side > 0.0 else "l"
		var arm := joint(StringName("arm_" + id), torso, Vector3(side * 0.2, 0.44, 0), Vector3(8, 0, side * 10))
		_show(arm, StringName("arm_" + id), _arm.bind(side))
		var hand := joint(StringName("hand_" + id), arm, Vector3(side * 0.03, -0.32, 0), Vector3(22, 0, 0))
		_show(hand, StringName("hand_" + id), _hand.bind(side))
		if side > 0.0:
			marker(&"throw", hand, Vector3(0, -0.42, -0.1))
		var wing := joint(StringName("wing_" + id), torso, Vector3(side * 0.12, 0.47, 0.09))
		_show(wing, StringName("wing_" + id), _wing.bind(side, false))
		var tip := joint(StringName("tip_" + id), wing, Vector3(side * 0.62, 0.0, 0.0))
		_show(tip, StringName("tip_" + id), _wing.bind(side, true))
	top = 2.5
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


static func _leaf(s: Sculpt, at: Vector3, out: Vector3, down: Vector3, size: float, color: Color) -> void:
	var side := out.cross(down).normalized()
	var tip := at + down * size + out * size * 0.28
	var mid := at + down * size * 0.45 + out * size * 0.22
	for flip: bool in [false, true]:
		var c: Array[Vector3] = [at, mid - side * size * 0.36, tip, mid + side * size * 0.36]
		if flip:
			c.reverse()
		s.tri(c[0], c[1], c[2], color)
		s.tri(c[0], c[2], c[3], color)


## Rows of leaves round a body, like tiles on a roof.
static func _coat(s: Sculpt, rings: Array, count: int, size: float) -> void:
	for r in rings.size():
		var at: Vector2 = rings[r]
		for i in count:
			var a := TAU * (i + 0.5 * (r % 2)) / count
			var out := Vector3(cos(a), 0, sin(a) * 0.82)
			_leaf(s, out * at.x + Vector3(0, at.y, 0), out.normalized(), Vector3.DOWN, size * s.rng.randf_range(0.8, 1.25), s.vary(LEAVES[s.rng.randi() % 4], 0.22))


static func _skirt(s: Sculpt) -> void:
	s.lathe([Vector2(0.26, 0.1), Vector2(0.24, 0.5), Vector2(0.18, 0.9), Vector2(0.16, 1.02)], Vector3(0, -1.0, 0), Color("2a1c15"), 14)
	_coat(s, [Vector2(0.27, -0.72), Vector2(0.25, -0.58), Vector2(0.235, -0.44), Vector2(0.215, -0.3), Vector2(0.195, -0.16), Vector2(0.175, -0.02)], 15, 0.24)
	s.stuff = Sculpt.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.1, -0.85, 0), Vector3(side * 0.1, -0.98, -0.02), Vector3(side * 0.11, -0.97, -0.2)], 0.06, 0.035, LEATHER, 7)


static func _torso(s: Sculpt) -> void:
	s.pen = Transform3D(Basis.from_scale(Vector3(1.1, 1.0, 0.78)), Vector3.ZERO)
	s.lathe([Vector2(0.165, -0.02), Vector2(0.145, 0.15), Vector2(0.19, 0.36), Vector2(0.18, 0.46), Vector2(0.08, 0.55), Vector2(0.06, 0.66)], Vector3.ZERO, LEATHER, 14)
	s.pen = Transform3D.IDENTITY
	# Stitches down the front: she is sewn in.
	for k in 9:
		var y := 0.06 + k * 0.045
		s.tube([Vector3(-0.035, y, -0.155), Vector3(0.035, y + 0.02, -0.158)], 0.007, 0.005, Color("d8b46a"), 4)
	_coat(s, [Vector2(0.2, 0.44), Vector2(0.15, 0.53)], 13, 0.17)
	# A belt with lures and a bell.
	s.tube([Vector3(-0.17, 0.02, 0), Vector3(0, 0.0, -0.14), Vector3(0.17, 0.02, 0), Vector3(0, 0.03, 0.14), Vector3(-0.17, 0.02, 0)], 0.022, 0.022, Color("6b4526"), 6)
	s.stuff = Sculpt.Stuff.BRONZE
	s.ball(Vector3.ONE * 0.03, Vector3(0.1, -0.07, -0.13), Color("c8963c"), 0.0, 2)


static func _head(s: Sculpt) -> void:
	s.stuff = Sculpt.Stuff.WAX
	s.ball(Vector3(0.085, 0.12, 0.1), Vector3(0, 0.1, 0), SKIN, 0.01, 3)
	s.tube([Vector3(0, -0.04, 0.01), Vector3(0, 0.05, 0.0)], 0.045, 0.045, SKIN, 8)
	s.ball(Vector3(0.022, 0.006, 0.01), Vector3(0, 0.035, -0.094), Color("7c3b34"), 0.0, 1)
	# The hood of a hunting falcon: no holes for eyes, two bulges where they would be, a beak of leather.
	s.stuff = Sculpt.Stuff.CLOTH
	s.ball(Vector3(0.102, 0.088, 0.116), Vector3(0, 0.155, 0.004), LEATHER.lightened(0.05), 0.0, 3)
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.03, 0.034, 0.026), Vector3(side * 0.05, 0.145, -0.088), Color("7a2418"), 0.0, 2)
		s.tube([Vector3(side * 0.03, 0.13, 0.11), Vector3(side * 0.07, 0.02, 0.16), Vector3(side * 0.05, -0.1, 0.17)], 0.008, 0.004, Color("b0782f"), 4)
	s.tube([Vector3(0, 0.14, -0.1), Vector3(0, 0.115, -0.155), Vector3(0, 0.075, -0.168)], 0.03, 0.004, Color("2a1b13"), 7)
	s.tube([Vector3(-0.1, 0.09, 0.0), Vector3(0, 0.085, -0.108), Vector3(0.1, 0.09, 0.0)], 0.008, 0.008, Color("c8963c"), 4)
	# The plume on top.
	for k in 9:
		var a := k * 2.4
		_leaf(s, Vector3(0, 0.235, 0.02), Vector3(cos(a), 0, sin(a)), Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35 + 0.35).normalized(), 0.2 + 0.02 * (k % 3), s.vary(Color("b8481c") if k % 2 else Color("e0c9a0"), 0.15))
	# Hair the colour of ash, blown back.
	for k in 13:
		var x := lerpf(-0.08, 0.08, k / 12.0)
		s.tube([Vector3(x, 0.11, 0.075), Vector3(x * 1.5, 0.0, 0.14), Vector3(x * 2.0, -0.14, 0.2 + 0.03 * sin(k * 2.0))], 0.016, 0.003, s.vary(Color("b9b0a2"), 0.15), 4)


static func _arm(s: Sculpt, side: float) -> void:
	s.tube([Vector3.ZERO, Vector3(side * 0.04, -0.16, 0.01), Vector3(side * 0.03, -0.32, 0)], 0.06, 0.045, LEATHER.darkened(0.2), 9)
	for k in 5:
		for j in 5:
			var a := j * TAU / 5.0 + k
			var out := Vector3(cos(a), 0, sin(a))
			_leaf(s, Vector3(side * 0.03, -0.02 - k * 0.055, 0) + out * 0.055, out, Vector3.DOWN, 0.13, s.vary(LEAVES[(k + j) % 4], 0.2))


static func _hand(s: Sculpt, side: float) -> void:
	# Left: the falconer's glove, thick and scarred. Right: a talon on every finger.
	var glove := side < 0.0
	s.tube([Vector3.ZERO, Vector3(0, -0.15, -0.01), Vector3(0, -0.27, -0.02)], 0.065 if glove else 0.042, 0.055 if glove else 0.032, Color("6b4526") if glove else LEATHER, 9)
	s.ball(Vector3(0.05, 0.06, 0.035) if glove else Vector3(0.032, 0.045, 0.022), Vector3(0, -0.31, -0.02), Color("6b4526") if glove else SKIN, 0.0, 2)
	if glove:
		for k in 3:
			s.tube([Vector3(-0.055, -0.04 - k * 0.07, 0.03), Vector3(0, -0.05 - k * 0.07, -0.07), Vector3(0.055, -0.04 - k * 0.07, 0.03)], 0.008, 0.008, Color("c8963c"), 4)
	for f in 4:
		var x := (f - 1.5) * (0.026 if glove else 0.018)
		s.tube([Vector3(x, -0.34, -0.02), Vector3(x * 1.4, -0.4, -0.04), Vector3(x * 1.4, -0.43, -0.07)], 0.018 if glove else 0.01, 0.014 if glove else 0.008, Color("6b4526") if glove else SKIN, 5)
		if not glove:
			s.stuff = Sculpt.Stuff.BONE
			s.tube([Vector3(x * 1.4, -0.42, -0.06), Vector3(x * 1.7, -0.5, -0.1), Vector3(x * 1.7, -0.54, -0.19)], 0.013, 0.002, Color("d9c9a0"), 5)
			s.stuff = Sculpt.Stuff.CLOTH


## Half a cloak: leaf upon leaf on a few long quills. Spread, it is a wing 2 m long.
static func _wing(s: Sculpt, side: float, outer: bool) -> void:
	var long := 0.9 if outer else 0.64
	s.tube([Vector3.ZERO, Vector3(side * long * 0.5, 0.05, 0.01), Vector3(side * long, 0.0 if not outer else -0.18, 0.02)], 0.03 if not outer else 0.022, 0.018 if not outer else 0.006, LEATHER, 6)
	var many := 11 if outer else 9
	for row in 6:
		for k in many:
			var t := (k + 0.5 * (row % 2)) / many
			var drop := (1.15 - 0.35 * t) if not outer else (0.95 - 0.55 * t)
			var at := Vector3(side * long * t, 0.02 - drop * row / 6.0 - (0.18 * t if outer else 0.0), 0.02 + 0.012 * (row % 2))
			var fan := Vector3(side * (0.75 * t if outer else 0.1), -1.0, 0).normalized()
			_leaf(s, at, Vector3.BACK, fan, (0.36 if row == 5 else 0.26) * s.rng.randf_range(0.85, 1.25), s.vary(LEAVES[s.rng.randi() % 4], 0.24))


func _process(delta: float) -> void:
	super._process(delta)
	spread = move_toward(spread, _spread_to, delta * 2.6)
	_air = move_toward(_air, 1.0 if _flying else 0.0, delta * 2.5)
	_beat += delta * (1.15 if _flying else 0.35)
	var wave := sin(_beat * TAU)
	for side: float in [-1.0, 1.0]:
		var id := "r" if side > 0.0 else "l"
		# Folded it hangs down her back and sides. Open it stands out like a falcon's wing.
		var wing: Node3D = joints[StringName("wing_" + id)]
		wing.rotation = Vector3(0.1 * (1.0 - spread), -side * lerpf(0.65, 0.12, spread), side * lerpf(-0.8, 0.42 + wave * 0.34 * _air, spread)) + _pose_now[StringName("wing_" + id)]
		var tip: Node3D = joints[StringName("tip_" + id)]
		tip.rotation = Vector3(0, -side * lerpf(0.35, 0.1, spread) + side * 0.05 * wave, side * lerpf(-0.6, 0.12 + sin(_beat * TAU - 0.9) * 0.3 * _air, spread)) + _pose_now[StringName("tip_" + id)]
	(joints[&"hips"] as Node3D).rotation.x -= 0.5 * _air
	(joints[&"head"] as Node3D).rotation.x += 0.4 * _air


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	var seconds: float = info.get("seconds", 0.5)
	match id:
		&"dart":
			strike(&"dart", {&"arm_r": Vector3(115, 0, -20), &"hand_r": Vector3(20, 0, 0), &"torso": Vector3(-6, 22, 0)}, 0.12, 0.16)
		&"slash_up":
			pose(&"slash", {&"arm_r": Vector3(135, 0, 45), &"torso": Vector3(8, -34, 0)}, seconds * 0.8)
		&"slash":
			strike(&"slashed", {&"arm_r": Vector3(70, 0, -60), &"torso": Vector3(-16, 38, 0)}, 0.09, 0.22)
			_sound("swing_barrow_knight")
		&"whistle":
			# The glove goes up, as if something should land on it.
			strike(&"whistle", {&"arm_l": Vector3(150, 0, -12), &"head": Vector3(28, 0, 0)}, 0.3, 1.0)
			_sound("nessa_falcon")
		&"gale_up":
			_spread_to = 1.0
			pose(&"gale", {&"arm_l": Vector3(155, 0, -38), &"arm_r": Vector3(155, 0, 38), &"head": Vector3(24, 0, 0), &"torso": Vector3(13, 0, 0)}, seconds * 0.5)
		&"gale":
			_spread_to = 1.0 if _flying else 0.0
			strike(&"galed", {&"arm_l": Vector3(70, 0, 20), &"arm_r": Vector3(70, 0, -20), &"torso": Vector3(-26, 0, 0)}, 0.14, 0.5)
		&"rise":
			_spread_to = 1.0
			_flying = true
			relax(0.3)
		&"slam_up":
			pose(&"slam", {&"arm_l": Vector3(165, 0, -20), &"arm_r": Vector3(165, 0, 20), &"torso": Vector3(22, 0, 0), &"wing_l": Vector3(0, 0, -50), &"wing_r": Vector3(0, 0, 50)}, seconds * 0.7)
		&"slam":
			_flying = false
			_spread_to = 0.55
			pose(&"slammed", {&"torso": Vector3(-46, 0, 0), &"arm_l": Vector3(20, 0, -20), &"arm_r": Vector3(20, 0, 20), &"head": Vector3(25, 0, 0)}, 0.1)
		&"fallen":
			_flying = false
			_spread_to = 0.7
			pose(&"fallen", {&"hips": Vector3(-28, 0, 9), &"torso": Vector3(-42, 0, 0), &"head": Vector3(-24, 0, 14), &"wing_l": Vector3(0, 0, 55), &"wing_r": Vector3(0, 0, -30)}, 0.25)
		&"grief":
			_spread_to = 0.0
			pose(&"grief", {&"torso": Vector3(-20, 0, 0), &"head": Vector3(-26, 0, 10), &"arm_l": Vector3(95, 0, 0), &"arm_r": Vector3(40, 0, 0)}, 0.3)
			_sound("nessa_falcon")
		&"land", &"awake":
			_flying = false
			_spread_to = 0.0
			relax(0.4)
		_:
			return super.play_tell(id, info)
	return true


func cancel_tells() -> void:
	_flying = false
	_spread_to = 0.0
	relax(0.3)


func fall_down() -> float:
	_flying = false
	_spread_to = 1.0
	_sound("nessa_falcon")
	pose(&"dead", {&"hips": Vector3(-80, 0, 0), &"head": Vector3(-10, 30, 0)}, 0.9)
	var tw := create_tween()
	tw.tween_property(self, "position:y", -0.85, 0.9).set_ease(Tween.EASE_IN)
	return 5.0


func get_up() -> void:
	position.y = 0.0
	cancel_tells()
