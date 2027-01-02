class_name SwampKit
extends RefCounted
## What grows in the swamp: trees on spread roots with moss hanging from them, tangles of roots you
## can't pass, root knees, sunken logs, lily pads and reeds (specs/wispmire-hollow/layout.md, OM3).
## Every mesh is made once and copied. 0 is the surface of the water; the bed is about 0.45 below.

const BARK := Color(0.42, 0.37, 0.29)
const LEAF := Color(0.3, 0.38, 0.17)
const HANGING_MOSS := Color(0.4, 0.44, 0.31)
const SLIME := Color(0.2, 0.27, 0.12)


## A swamp tree: a trunk that spreads at its foot, a flat crown, and moss down to above your head.
static func tree(seed_value: int, height: float) -> ArrayMesh:
	var s := _new(seed_value)
	var lean := Vector3(s.rng.randf_range(-1, 1), 0, s.rng.randf_range(-1, 1)) * height * 0.07
	var crown := lean + Vector3(0, height, 0)
	s.stuff = Sculpt.Stuff.BARK
	s.tube([Vector3(0, -1.0, 0), Vector3(0, 1.8, 0), lean * 0.5 + Vector3(0, height * 0.55, 0), crown], 0.62, 0.16, BARK, 10)
	var feet := s.rng.randi_range(6, 8)
	for i in feet:
		var a := TAU * (i + s.rng.randf_range(-0.3, 0.3)) / feet
		var d := Vector3(cos(a), 0, sin(a))
		var reach := s.rng.randf_range(1.3, 2.2)
		s.tube([d * 0.28 + Vector3(0, s.rng.randf_range(2.4, 3.8), 0), d * 0.62 + Vector3(0, 0.95, 0), d * reach * 0.75 + Vector3(0, 0.12, 0), d * reach + Vector3(0, -0.9, 0)], 0.13, 0.25, s.vary(BARK.lerp(SLIME, 0.25), 0.1), 7)
	var arms := 6
	for i in arms:
		var a := TAU * (i + s.rng.randf_range(-0.25, 0.25)) / arms
		var d := Vector3(cos(a), 0, sin(a))
		var from := lean * 0.8 + Vector3(0, height * s.rng.randf_range(0.6, 0.9), 0)
		var far := s.rng.randf_range(2.4, 4.4)
		var tip := from + d * far + Vector3(0, s.rng.randf_range(0.3, 1.6), 0)
		s.tube([from, from + d * far * 0.5 + Vector3(0, 0.1, 0), tip], 0.17, 0.05, BARK, 5)
		for k in 2:
			Props.leaves(s, from.lerp(tip, 0.55 + k * 0.45) + Vector3(0, 0.3, 0), s.rng.randf_range(1.2, 1.9), LEAF, crown - Vector3(0, 2, 0), 5)
		for k in 3:
			_beard(s, from.lerp(tip, 0.35 + k * 0.3) - Vector3(0, 0.1, 0), d, s.rng.randf_range(1.6, height * 0.42))
	Props.leaves(s, crown, 1.9, LEAF, crown - Vector3(0, 2, 0), 7)
	return s.mesh(0.5)


## A curtain of hanging moss, thin at its foot.
static func _beard(s: Sculpt, at: Vector3, along: Vector3, long: float) -> void:
	for i in 4:
		var p := at + along * (i - 1.5) * 0.22
		s.sway(0.3, p.y, -long)
		var l := long * s.rng.randf_range(0.55, 1.0)
		s.card(Sculpt.Leaf.CLUMP, p, Vector3(0, -l, 0), along.rotated(Vector3.UP, s.rng.randf_range(-0.9, 0.9)) * 0.26, HANGING_MOSS, Vector3.UP)
	s.sway(0.0)


## Roots as thick as your leg, arching over and through each other. About 2 m round: it is scaled.
static func tangle(seed_value: int) -> ArrayMesh:
	var s := _new(seed_value)
	s.stuff = Sculpt.Stuff.BARK
	for i in 15:
		var a := s.rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var b := a + s.rng.randf_range(1.9, 4.2)
		var e := Vector3(cos(b), 0, sin(b))
		var top := s.rng.randf_range(0.9, 2.7)
		var far := s.rng.randf_range(1.1, 2.1)
		s.tube([d * far + Vector3(0, -0.9, 0), d * far * 0.8 + Vector3(0, top * 0.55, 0), (d + e) * 0.25 + Vector3(0, top, 0), e * 1.4 + Vector3(0, top * 0.5, 0), e * 2.0 + Vector3(0, -0.9, 0)], s.rng.randf_range(0.14, 0.27), 0.1, s.vary(BARK.lerp(SLIME, 0.3), 0.14), 6)
	for i in 5:
		var a := s.rng.randf() * TAU
		_beard(s, Vector3(cos(a), 0, sin(a)) * s.rng.randf_range(0.3, 1.1) + Vector3(0, 2.0, 0), Vector3(-sin(a), 0, cos(a)), 1.2)
	for i in 3:
		var a := s.rng.randf() * TAU
		Props.leaves(s, Vector3(cos(a) * 0.9, s.rng.randf_range(1.2, 2.5), sin(a) * 0.9), 0.8, LEAF.darkened(0.15), Vector3.ZERO, 4)
	s.ball(Vector3(1.4, 0.42, 1.3), Vector3(0, -0.15, 0), Color(WispmireScenery.PEAT_WET.lerp(WispmireScenery.MOSS, 0.5), 2.0 + Sculpt.Stuff.LAND), 0.3, 2)
	return s.mesh(0.5)


## Root knees: blunt pegs that stand out of the water in a family.
static func knees(seed_value: int) -> ArrayMesh:
	var s := _new(seed_value)
	s.stuff = Sculpt.Stuff.BARK
	for i in 7:
		var at := Vector3(s.rng.randf_range(-1, 1), -0.7, s.rng.randf_range(-1, 1))
		var tall := s.rng.randf_range(0.8, 1.6)
		s.tube([at, at + Vector3(s.rng.randf_range(-0.1, 0.1), tall * 0.7, 0), at + Vector3(s.rng.randf_range(-0.15, 0.15), tall, 0.05)], 0.19, 0.035, s.vary(BARK.lerp(SLIME, 0.3), 0.1), 6)
	return s.mesh(0.6)


## A log that lies low in the water. From a few steps away it could be something else.
static func log_(seed_value: int) -> ArrayMesh:
	var s := _new(seed_value)
	s.stuff = Sculpt.Stuff.BARK
	s.tube([Vector3(0, -0.14, -2.2), Vector3(0.1, -0.02, -0.8), Vector3(0, 0.02, 0.7), Vector3(-0.15, -0.16, 2.3)], 0.2, 0.3, BARK.darkened(0.25).lerp(SLIME, 0.2), 9)
	for i in 8:
		s.box(Vector3(0.1, 0.13, 0.2), Vector3(s.rng.randf_range(-0.12, 0.12), 0.22, -1.4 + i * 0.4), s.vary(BARK.darkened(0.3), 0.1), Vector3(s.rng.randf_range(-15, 15), 0, 0), Vector2(0.3, 0.4))
	s.tube([Vector3(0.1, 0.05, 0.6), Vector3(0.5, 0.45, 0.9), Vector3(0.6, 0.9, 0.8)], 0.08, 0.03, BARK.darkened(0.2), 5)
	return s.mesh(0.8)


static func pads(seed_value: int) -> ArrayMesh:
	var s := _new(seed_value)
	for i in 13:
		var a := s.rng.randf() * TAU
		var r := s.rng.randf_range(0.16, 0.42)
		s.cyl(r, r * 0.96, 0.02, Vector3(cos(a), 0, sin(a)) * s.rng.randf() * 1.7 + Vector3(0, 0.012, 0), Color(s.vary(Color(0.2, 0.27, 0.12), 0.2), 2.0 + Sculpt.Stuff.WAX), 11)
	return s.mesh(0.5)


static func reeds(seed_value: int, tall: float) -> ArrayMesh:
	var s := _new(seed_value)
	Props.reeds(s, Vector3(0, -0.5, 0), tall, 14, 0.8, Color(0.4, 0.42, 0.22))
	return s.mesh(0.2)


static func ferns(seed_value: int) -> ArrayMesh:
	var s := _new(seed_value)
	s.ball(Vector3(0.9, 0.5, 0.8), Vector3(0, -0.05, 0), Color(WispmireScenery.PEAT_WET.lerp(WispmireScenery.MOSS, 0.6), 2.0 + Sculpt.Stuff.LAND), 0.25, 2)
	Props.grass_tuft(s, Vector3(0.1, 0.36, 0), 0.9, WispmireScenery.SEDGE, 16)
	for i in 9:
		var a := TAU * i / 9.0
		s.blade(Vector3(cos(a) * 0.2, 0.35, sin(a) * 0.2), 0.8, 0.16, Vector3(cos(a), 0, sin(a)) * 0.75, LEAF.lightened(0.05), 3)
	return s.mesh(0.3)


static func _new(seed_value: int) -> Sculpt:
	var s := Sculpt.new(seed_value)
	s.floor_dark = 0.0
	return s
