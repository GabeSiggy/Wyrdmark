class_name HawthornGate
extends RefCounted
## The island where your hero stands on the select and creation screens (character-select CH10 to
## CH12): a damp stone threshold, a hawthorn with a lantern, and behind them the gate, two leaning
## stones. VowLake is the world around it. ChatGPT's model takes over by itself once its file is in
## the project.

const MODEL := "res://assets/models/stage/hawthorn_gate.glb"

const STONE := Color(0.42, 0.43, 0.42)
const EARTH := Color(0.20, 0.18, 0.14)
const GRASS := Color(0.20, 0.26, 0.16)
const BARK := Color(0.2, 0.16, 0.13)
const LEAF := Color(0.24, 0.32, 0.15)
const BLOSSOM := Color(0.5, 0.43, 0.42)
const LANTERN_AT := Vector3(-1.5, 1.95, -0.75)
const LANTERN_LIGHT := Color(1.0, 0.68, 0.36)
## Cool light from behind on the other side, so dark hair and dark cloth stand out (CH11).
const RIM_LIGHT := Color(0.62, 0.76, 1.0)
## Soft light from beside the camera, so a face under a hood or hat can be seen.
const FACE_LIGHT := Color(1.0, 0.9, 0.8)
const RIBBON := Color(0.42, 0.05, 0.06)
const GATE_Z := -9.0


## `marks` is the material of the vow marks on the two gate stones.
static func build(parent: Node3D, marks: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "HawthornGate"
	parent.add_child(root)
	_ground(root)
	if ResourceLoader.exists(MODEL):
		root.add_child((load(MODEL) as PackedScene).instantiate())
	else:
		_threshold(root)
		_gate(root, marks)
		_tree(root)
	_lights(root)
	return root


## Flat in the middle, and under the lake a dozen metres out.
static func _land_height(x: float, z: float) -> float:
	var d := Vector2(x * 0.88, (z + 2.6) * 0.95).length()
	return -0.14 - smoothstep(5.0, 11.5, d) * 2.2 + 0.10 * sin(x * 1.3) * sin(z * 0.9) + 0.05 * sin(x * 3.1 + z * 2.3)


static func _ground(root: Node3D) -> void:
	var s := Sculpt.new(61)
	s.floor_dark = 0.0
	s.ground(Rect2(-15, -17, 30, 28), 0.6, _land_height,
		func(x: float, z: float) -> Color: return EARTH.lerp(GRASS, smoothstep(1.4, 3.2, Vector2(x, z).length() + Scenery.blotch(x, z, 1.5))).darkened(0.45 * smoothstep(-0.35, -0.85, _land_height(x, z))))
	for i in 26:
		var a := TAU * i / 26.0 + s.rng.randf() * 0.2
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.24:
			continue
		var at := Vector3(cos(a) * s.rng.randf_range(8.4, 9.6), 0, -2.6 + sin(a) * s.rng.randf_range(7.8, 9.0))
		at.y = _land_height(at.x, at.z) - 0.1
		Props.rocks(s, at, s.rng.randf_range(0.25, 0.75), 3, STONE.darkened(0.3))
		if i % 3 == 0:
			Props.reeds(s, at + Vector3(0.4, 0.1, 0.3), s.rng.randf_range(1.0, 1.7), 12, 0.7)
	s.commit(root, 0.6, 1.8)
	Scenery.grass(root, Rect2(-9, -11, 18, 17), 24.0,
		func(x: float, z: float) -> float: return smoothstep(1.9, 3.1, Vector2(x, z).length()) * smoothstep(-0.8, -0.45, _land_height(x, z)) * (0.25 if absf(x) < 1.5 and z < 0.0 else 1.0),
		GRASS.lightened(0.05), 62, 0.32, _land_height)


## The slabs you stand on, and the worn ones that lead on to the gate.
static func _threshold(root: Node3D) -> void:
	var s := Sculpt.new(63)
	s.floor_dark = 0.0
	s.box(Vector3(3.0, 0.34, 1.5), Vector3(0, -0.17, -0.25), STONE, Vector3.ZERO, Vector2(0.97, 0.95))
	s.box(Vector3(3.5, 0.3, 0.8), Vector3(0.05, -0.27, 0.8), STONE.darkened(0.12), Vector3(0, 1.5, 0), Vector2(0.97, 0.93))
	s.box(Vector3(2.7, 0.3, 0.9), Vector3(-0.05, -0.23, -1.35), STONE.darkened(0.08), Vector3(0, -2.0, 0), Vector2(0.97, 0.93))
	for i in 5:
		s.box(Vector3(s.rng.randf_range(1.5, 2.1), 0.3, 0.85), Vector3(s.rng.randf_range(-0.25, 0.25), -0.24, -2.6 - i * 1.15), s.vary(STONE.darkened(0.15), 0.12), Vector3(0, s.rng.randf_range(-9, 9), s.rng.randf_range(-2, 2)), Vector2(0.95, 0.93))
	for side: float in [-1.0, 1.0]:
		Props.rocks(s, Vector3(side * 2.5, -0.15, 0.6), 0.3, 5, STONE.darkened(0.1))
		Props.fern(s, Vector3(side * 2.3, -0.12, -0.2), 0.5)
		Props.fern(s, Vector3(side * 3.2, -0.12, -1.3), 0.7)
	# Candles that others left at the edge of the slabs.
	for at: Vector3 in [Vector3(-1.95, -0.14, -0.5), Vector3(1.9, -0.14, -1.0)]:
		Props.candles(s, at, 3)
	s.commit(root, 0.45)
	for at: Vector3 in [Vector3(-1.95, 0.15, -0.5), Vector3(1.9, 0.15, -1.0)]:
		Scenery.lamp(root, at, LANTERN_LIGHT, 0.35, 2.4, 0.3)


## Two tall stones that lean toward each other. Their marks wake when a hero steps forward.
static func _gate(root: Node3D, marks: Material) -> void:
	var s := Sculpt.new(64)
	s.floor_dark = 0.0
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 3.5, -0.6, GATE_Z)
		var height := 6.3 if side < 0.0 else 5.7
		var lean := Vector2(-2.0, side * 9.0)
		var turn := side * -7.0
		Props.standing_stone(s, at, height, 1.65, STONE.darkened(0.15), "", Color(0, 0, 0, 0), turn, lean)
		VowLake.marks_on(root, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.RIGHT, deg_to_rad(lean.x)) * Basis(Vector3.BACK, deg_to_rad(lean.y)), at), height, 1.65, marks, 2 if side < 0.0 else 7)
		Props.boulder(s, at + Vector3(side * 1.5, 0.1, 0.4), Vector3(1.9, 1.2, 1.3), side * 20.0, STONE.darkened(0.25))
		Props.rocks(s, at + Vector3(side * 0.4, 0.2, 1.2), 0.4, 6, STONE.darkened(0.2))
		# Ribbons tied round the stones.
		for k in 4:
			_ribbon(s, at + Vector3(side * (-0.75 + 0.12 * k), height * (0.66 - 0.02 * k), 0.66), s.rng.randf_range(1.5, 2.8), 0.045)
	s.commit(root, 0.6)


## The hawthorn on the left. Its bough reaches over the threshold and carries the lantern.
static func _tree(root: Node3D) -> void:
	var s := Sculpt.new(66)
	var foot := Vector3(-4.7, -0.35, -2.3)
	Props.gnarled_tree(s, foot, 7.0, BARK, LEAF.darkened(0.2), 1.2)
	s.tube([foot + Vector3(0.3, 2.3, 0.1), Vector3(-3.2, 3.5, -1.7), Vector3(-2.2, 3.35, -1.1), LANTERN_AT + Vector3(0, 1.15, 0), LANTERN_AT + Vector3(0.9, 1.5, 0.1), LANTERN_AT + Vector3(1.5, 1.35, 0.1)], 0.13, 0.025, Color(BARK, 2.0 + Sculpt.Stuff.BARK), 7)
	s.sway(0.25, 2.0, 3.0)
	for i in 10:
		var t := i / 9.0
		var at := Vector3(-3.6, 3.7, -1.9).lerp(LANTERN_AT + Vector3(1.3, 1.55, 0.1), t) + Vector3(0, 0.12 * sin(i * 2.1), 0.2 * cos(i * 1.7))
		Props.leaves(s, at, 0.30, BLOSSOM if i % 3 == 0 else LEAF, at - Vector3(0, 1, 0), 4)
	s.sway(0.0)
	for k in 7:
		_ribbon(s, LANTERN_AT + Vector3(-1.9 + 0.5 * k + s.rng.randf() * 0.2, 1.42 + 0.07 * sin(k * 2.0), -0.4 + 0.07 * k), s.rng.randf_range(0.5, 1.2), 0.022)
	# The cord that carries the lantern.
	s.tube([LANTERN_AT + Vector3(0, 1.15, 0), LANTERN_AT + Vector3(0, 0.45, 0)], 0.012, 0.012, BARK, 3)
	Props._lantern_body(s, LANTERN_AT, LANTERN_LIGHT, 1.0)
	s.commit(root)


## A narrow red ribbon that hangs from `at` and moves in the wind.
static func _ribbon(s: Sculpt, at: Vector3, length: float, wide: float) -> void:
	s.layer = Sculpt.Layer.SWAY
	s.sway(0.16, at.y, -length)
	var turn := s.rng.randf() * TAU
	var before := at
	var side := Vector3(cos(turn), 0, sin(turn)) * wide
	for i in range(1, 9):
		var t := i / 8.0
		var here := at + Vector3(0.05 * sin(t * 6.0 + turn), -length * t, 0.05 * cos(t * 5.0 + turn))
		var next := Vector3(cos(turn + t * 2.2), 0, sin(turn + t * 2.2)) * wide
		s.quad(before - side, before + side, here + next, here - next, RIBBON)
		before = here
		side = next
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID


static func _lights(root: Node3D) -> void:
	Scenery.lamp(root, LANTERN_AT + Vector3(0, 0.15, 0.1), LANTERN_LIGHT, 2.6, 8.0, 0.7)
	_spot(root, "RimLight", RIM_LIGHT, 4.5, Vector3(2.6, 3.4, -3.2))
	_spot(root, "FaceLight", FACE_LIGHT, 5.0, Vector3(-1.9, 2.3, 4.6))
	# Moonlight thrown back by the lake, so those who wait behind are more than outlines.
	var fill := SpotLight3D.new()
	fill.name = "FillLight"
	fill.light_color = RIM_LIGHT
	fill.light_energy = 3.0
	fill.light_specular = 0.4
	fill.spot_range = 24.0
	fill.spot_angle = 38.0
	fill.spot_attenuation = 0.7
	root.add_child(fill)
	fill.look_at_from_position(Vector3(-3.4, 3.2, 6.0), Vector3(0.6, 1.4, -5.0))


## A light without shadows, aimed at the character's chest.
static func _spot(root: Node3D, light_name: String, color: Color, energy: float, from: Vector3) -> void:
	var l := SpotLight3D.new()
	l.name = light_name
	l.light_color = color
	l.light_energy = energy
	l.spot_range = 9.0
	l.spot_angle = 22.0
	root.add_child(l)
	l.look_at_from_position(from, Vector3(0, 1.2, 0))
