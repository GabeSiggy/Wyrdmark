class_name WidowModel
extends CharacterModel
## The Widow Under the Loom: a pale, bark-armoured spider 6 m across, with the daughter's red winter cloak
## half finished on her back (specs/glassmere/widow.md). Shape after ChatGPT's trial
## (tools/creative/widow/spider.gd). Made by script, a stand-in until a finished model is there.

const SIZE := 1.7
const PALE := Color("a8957a")
const ASH := Color("3a2c2e")
const RED := Color("8e2018")
const CEILING := 7.8
static var _made: Dictionary[StringName, ArrayMesh] = {}

## Borrowed seconds: nothing on her moves.
var stopped: bool = false
var _steps: float = 0.0
var _rush: float = 0.0
var _up: Tween


func build() -> WidowModel:
	body_material = CharacterModel.mat(Color.WHITE)
	var root := Node3D.new()
	root.scale = Vector3.ONE * SIZE
	add_child(root)
	var hips := joint(&"hips", root, Vector3(0, 1.3, 0))
	_show(hips, &"chest", _chest)
	var belly := joint(&"belly", hips, Vector3(0, 0.1, 0.45))
	_show(belly, &"belly", _belly)
	var head := joint(&"head", hips, Vector3(0, -0.05, -0.75))
	_show(head, &"head", _head)
	for side: float in [-1.0, 1.0]:
		var id := "r" if side > 0.0 else "l"
		var fang := joint(StringName("fang_" + id), head, Vector3(side * 0.2, -0.1, -0.5))
		_show(fang, StringName("fang_" + id), _fang.bind(side))
		for k in 4:
			var leg := joint(StringName("leg%s%d" % [id, k]), hips, Vector3(side * 0.42, -0.02, -0.55 + k * 0.34))
			_show(leg, StringName("leg%s%d" % [id, k]), _leg.bind(side, k))
	top = 4.4
	return self


func _show(on: Node3D, id: StringName, how: Callable) -> void:
	if not _made.has(id):
		var s := Sculpt.new(hash(id) % 991)
		s.stuff = Sculpt.Stuff.BARK
		s.floor_dark = 0.0
		s.jitter = 0.03
		how.call(s)
		_made[id] = s.mesh()
	var m := MeshInstance3D.new()
	m.mesh = _made[id]
	on.add_child(m)


static func _chest(s: Sculpt) -> void:
	s.ball(Vector3(0.66, 0.46, 0.78), Vector3(0, 0, -0.1), ASH, 0.05, 3)
	# Plates of pale bark, like shingles.
	for row in 4:
		for side: float in [-1.0, 0.0, 1.0]:
			s.ball(Vector3(0.3, 0.1, 0.24), Vector3(side * 0.36, 0.43 - absf(side) * 0.14, -0.62 + row * 0.3), s.vary(PALE, 0.14), 0.16, 2, Vector3(-14, 0, -side * 32))


static func _belly(s: Sculpt) -> void:
	s.ball(Vector3(0.86, 0.82, 1.14), Vector3(0, 0.22, 0.95), ASH.darkened(0.1), 0.05, 3)
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var z := 0.1 + i * 0.27
			var y := 0.24 + 0.84 * sqrt(maxf(0.0, 1.0 - pow((z - 0.95) / 1.25, 2)))
			s.tube([Vector3(0, y, z), Vector3(0.46 * side, y - 0.1, z + 0.1), Vector3(0.82 * side, y - 0.5, z + 0.16), Vector3(0.84 * side, y - 0.9, z + 0.14)], 0.11, 0.03, s.vary(PALE, 0.15), 7)
	# The daughter's cloak: done down to the hem, and then only loose threads.
	s.stuff = Sculpt.Stuff.CLOTH
	for i in 9:
		for j in 7:
			var a := lerpf(-1.0, 1.0, j / 6.0)
			var z := 0.35 + i * 0.2
			var r := 0.93 * sqrt(maxf(0.05, 1.0 - pow((z - 0.95) / 1.45, 2)))
			s.ball(Vector3(0.17, 0.045, 0.14), Vector3(sin(a) * r, 0.28 + cos(a) * r, z), s.vary(RED, 0.16), 0.08, 1, Vector3(0, 0, -rad_to_deg(a)))
	for j in 15:
		var a := lerpf(-1.1, 1.1, j / 14.0)
		var from := Vector3(sin(a) * 0.72, 0.28 + cos(a) * 0.72, 2.05)
		s.tube([from, from + Vector3(0.05 * sin(j * 3.0), -0.3, 0.28), from + Vector3(0.09 * sin(j * 2.0), -0.75 - 0.25 * absf(sin(j * 1.7)), 0.3)], 0.016, 0.006, s.vary(RED, 0.2), 4)
	s.stuff = Sculpt.Stuff.BRONZE
	s.ball(Vector3(0.09, 0.03, 0.13), Vector3(0, 1.08, 0.4), Color("b8693a"), 0.1, 2)


static func _head(s: Sculpt) -> void:
	s.ball(Vector3(0.44, 0.34, 0.42), Vector3(0, 0.02, -0.16), ASH, 0.05, 3)
	s.ball(Vector3(0.36, 0.14, 0.3), Vector3(0, 0.27, -0.16), PALE, 0.14, 2, Vector3(12, 0, 0))
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.16, -0.06, -0.5), Vector3(side * 0.2, -0.12, -0.62)], 0.15, 0.11, ASH.lightened(0.06), 8)
		# Short arms that never stop weaving.
		s.tube([Vector3(side * 0.34, -0.12, -0.3), Vector3(side * 0.5, -0.05, -0.75), Vector3(side * 0.26, -0.3, -1.05)], 0.06, 0.015, PALE, 6)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		for j in 4:
			var at := Vector3(side * (0.07 + j * 0.105), 0.1 + 0.07 * sin(j * 2.0), -0.56 + j * 0.06)
			s.ball(Vector3.ONE * (0.062 - 0.009 * j), at, Color(2.3, 0.95, 0.3), 0.0, 2)


static func _fang(s: Sculpt, side: float) -> void:
	s.tube([Vector3(0, 0.02, -0.08), Vector3(side * 0.05, -0.22, -0.2), Vector3(-side * 0.06, -0.52, -0.16)], 0.09, 0.008, Color("c9b690"), 8)


static func _leg(s: Sculpt, side: float, k: int) -> void:
	var spread: float = [-1.25, -0.45, 0.4, 1.2][k]
	var knee := Vector3(side * (0.95 + 0.2 * (k % 2)), 1.02 + 0.14 * (k % 3), spread * 0.55)
	var ankle := Vector3(side * 1.55, -0.1, spread * 1.05)
	var foot := Vector3(side * (1.72 + 0.14 * (1 - k % 2)), -1.28, spread * 1.3)
	s.tube([Vector3.ZERO, knee * 0.55 + Vector3(0, 0.12, 0), knee], 0.15, 0.1, ASH.lightened(0.04), 9)
	s.ball(Vector3.ONE * 0.13, knee, PALE.darkened(0.15), 0.12, 2)
	s.tube([knee, knee.lerp(ankle, 0.5) + Vector3(side * 0.1, 0.05, 0), ankle], 0.105, 0.06, PALE, 9)
	s.tube([ankle, ankle.lerp(foot, 0.55) + Vector3(side * 0.05, 0, 0), foot], 0.06, 0.008, ASH.darkened(0.2), 7)
	for j in 6:
		var at := knee.lerp(ankle, j / 6.0 + 0.08)
		s.tube([at, at + Vector3(side * 0.16, 0.15, 0.05 * (j % 2))], 0.03, 0.003, ASH, 4)


static func small(s: Sculpt) -> void:
	s.ball(Vector3(0.26, 0.22, 0.34), Vector3(0, 0.42, 0.24), ASH, 0.06, 2)
	s.ball(Vector3(0.18, 0.14, 0.2), Vector3(0, 0.38, -0.18), PALE, 0.08, 2)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var z := (k - 1.5) * 0.26
			s.tube([Vector3(side * 0.1, 0.38, z * 0.3), Vector3(side * 0.42, 0.72, z), Vector3(side * 0.66, 0.0, z * 1.7)], 0.045, 0.008, PALE.darkened(0.1), 5)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3.ONE * 0.035, Vector3(side * 0.07, 0.43, -0.36), Color(2.3, 0.95, 0.3), 0.0, 1)


## A standing loom. On one of them hangs the rest of the red cloth.
static func loom(s: Sculpt, at: Vector3, red: bool) -> void:
	var wood := Color("4a3323")
	s.stuff = Sculpt.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		s.tube([at + Vector3(side * 1.7, 0, 0.5), at + Vector3(side * 1.6, 2.2, 0.1), at + Vector3(side * 1.55, 4.2, -0.3)], 0.15, 0.11, wood, 8)
		s.tube([at + Vector3(side * 1.65, 0, -0.9), at + Vector3(side * 1.6, 2.6, 0.0)], 0.1, 0.08, wood, 7)
	for y: float in [0.9, 4.0]:
		s.tube([at + Vector3(-1.9, y, 0.3 - y * 0.15), at + Vector3(1.9, y, 0.3 - y * 0.15)], 0.12, 0.12, wood.lightened(0.05), 8)
	s.stuff = Sculpt.Stuff.ROPE
	for k in 30:
		var x := -1.4 + k * 0.096
		s.tube([at + Vector3(x, 0.9, 0.16), at + Vector3(x, 4.0, -0.3)], 0.012, 0.012, Color("c7bb9d"), 4)
	s.stuff = Sculpt.Stuff.CLOTH
	s.box(Vector3(2.8, 1.5 if red else 0.5, 0.05), at + Vector3(0, 3.2 if red else 3.7, -0.18 if red else -0.26), RED if red else Color("6d6454"), Vector3(-8.5, 0, 0))


# ---------------------------------------------------------------- what the fight asks for

## Up to the rafters, upside down, or down again.
func climb(on: bool, seconds: float = 0.8) -> void:
	if _up != null and _up.is_valid():
		_up.kill()
	_up = create_tween().set_parallel()
	_up.tween_property(self, "position:y", CEILING if on else 0.0, seconds).set_ease(Tween.EASE_IN if not on else Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_up.tween_property(self, "rotation:z", PI if on else 0.0, seconds * 0.8)


func _process(delta: float) -> void:
	if stopped:
		return
	super._process(delta)
	var speed := _rush
	if host is CharacterBody3D:
		speed = maxf(speed, Vector2((host as CharacterBody3D).velocity.x, (host as CharacterBody3D).velocity.z).length())
	_steps += delta * (2.0 + speed * 2.1)
	var going := minf(1.0, speed * 0.35)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			# Two sets of four legs, always four on the floor.
			var t := _steps + (PI if (k + (1 if side > 0.0 else 0)) % 2 == 0 else 0.0)
			var leg: Node3D = joints[StringName("leg%s%d" % ["r" if side > 0.0 else "l", k])]
			leg.rotation.y += side * sin(t) * 0.24 * going
			leg.rotation.z += side * maxf(0.0, cos(t)) * (0.26 * going + 0.015)
	var idle := sin(_time * 2.1) * 0.03
	(joints[&"hips"] as Node3D).position.y = 1.3 + idle
	(joints[&"belly"] as Node3D).rotation.x += sin(_time * 1.3) * 0.04
	for id: StringName in [&"fang_l", &"fang_r"]:
		(joints[id] as Node3D).rotation.x += sin(_time * 5.0 + (1.0 if id == &"fang_l" else 0.0)) * 0.1


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	var seconds: float = info.get("seconds", 0.5)
	match id:
		&"bite_up":
			pose(&"bite", {&"hips": Vector3(20, 0, 0), &"head": Vector3(14, 0, 0), &"fang_l": Vector3(45, 0, -12), &"fang_r": Vector3(45, 0, 12), &"legl0": Vector3(0, 0, -45), &"legr0": Vector3(0, 0, 45)}, seconds * 0.8)
		&"bite":
			strike(&"bitten", {&"hips": Vector3(-16, 0, 0), &"head": Vector3(-20, 0, 0), &"fang_l": Vector3(-20, 0, 0), &"fang_r": Vector3(-20, 0, 0)}, 0.08, 0.2)
			_sound("widow_bite")
		&"race_up":
			# Low to the floor, one leg on the thread.
			pose(&"low", {&"hips": Vector3(-8, 0, 0), &"belly": Vector3(14, 0, 0), &"head": Vector3(10, 0, 0), &"legr0": Vector3(0, 0, 20), &"legl0": Vector3(0, 0, -20)}, 0.35)
		&"race":
			_rush = 16.0
			pose(&"race", {&"hips": Vector3(-10, 0, 0), &"head": Vector3(18, 0, 0)}, 0.1)
		&"calm", &"up_again":
			_rush = 0.0
			relax(0.35)
		&"stumble":
			_rush = 0.0
			pose(&"down", {&"hips": Vector3(0, 0, 14), &"belly": Vector3(-12, 0, 8), &"head": Vector3(-18, 12, 0), &"legl1": Vector3(0, 0, -30), &"legr2": Vector3(0, 0, 38), &"legl3": Vector3(0, 0, -26)}, 0.2)
			_sound("widow_hiss")
		&"stitching":
			pose(&"stitching", {&"belly": Vector3(-20, 0, 0), &"legl0": Vector3(0, 25, 0), &"legr0": Vector3(0, -25, 0)}, 0.5)
		&"stitch":
			strike(&"stitch", {&"belly": Vector3(-45, 0, 0)}, 0.15, 0.3)
		&"unravel":
			strike(&"unravel", {&"belly": Vector3(30, 0, 0), &"head": Vector3(25, 0, 0), &"legl0": Vector3(0, 0, -50), &"legr0": Vector3(0, 0, 50)}, 0.3, 1.0)
		_:
			return super.play_tell(id, info)
	return true


func cancel_tells() -> void:
	stopped = false
	_rush = 0.0
	relax(0.3)


func fall_down() -> float:
	_sound("widow_hiss")
	climb(false, 0.3)
	var folded := {&"hips": Vector3(0, 0, 0)}
	for k in 4:
		folded[StringName("legl%d" % k)] = Vector3(0, 0, 62)
		folded[StringName("legr%d" % k)] = Vector3(0, 0, -62)
	pose(&"dead", folded, 1.3)
	var tw := create_tween()
	tw.tween_property(self, "position:y", -1.0, 1.2)
	return 5.0


func get_up() -> void:
	position.y = 0.0
	rotation.z = 0.0
	cancel_tells()
