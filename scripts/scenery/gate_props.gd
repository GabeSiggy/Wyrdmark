class_name GateProps
extends RefCounted
## The two dungeon entrances in Hawmoor, and what grows on them as the difficulty rises (hub-town
## H26, H28). Plain stand-ins until the finished models arrive (GateArt).
## Every entrance stands on the ground with its front to +z.

const LANDMARKS := preload("res://assets/sleeper/landmarks.tscn")
const WET_STONE := Color(0.31, 0.34, 0.35)
const WEED := Color(0.2, 0.27, 0.13)
const DROWNED_SKIN := Color(0.36, 0.4, 0.5, 2.0 + Sculpt.Stuff.BONE)
const OLD_BONE := Color(0.5, 0.46, 0.36, 2.0 + Sculpt.Stuff.BONE)
const ANGRY := Color(1.0, 0.24, 0.14)

## The stairwell under the bell, as x,z on the ground. These are the
## stand-in's own sizes. What the town keeps clear is in data/hub/gates (GateSizes).
const STAIRS := Rect2(-1.5, -3.5, 3.0, 6.0)
const STEPS := 10
## The bell hangs from here, so it swings around this point.
const BELL_TOP := Vector3(0, 7.0, -0.6)
const BELL_HEIGHT := 3.82
const BELL_SIZE := 1.04

## The pond around the ferry's boardwalk, as x,z.
const POND := Rect2(-5.0, -7.0, 10.0, 13.5)
const BOARDWALK := 6.6
const BOAT := Vector3(-0.3, -0.42, -3.6)
const BOAT_TURN := 68.0


# ------------------------------------------------------------ Saltgrave: the drowned bell

static func bell_gate(s: Sculpt) -> void:
	# Steps going down, wet and worn.
	s.floor_dark = 0.0
	for i in STEPS:
		var z := STAIRS.end.y - 0.3 - i * 0.6
		var y := -0.05 - i * 0.29
		s.box(Vector3(3.3, 0.5, 0.72), Vector3(0, y - 0.25, z), s.vary(WET_STONE.darkened(i * 0.06), 0.08), Vector3(0, s.rng.randf_range(-1.2, 1.2), s.rng.randf_range(-0.8, 0.8)))
	for side: float in [-1.0, 1.0]:
		# The well's side walls, and a kerb that hides the edge of the ground.
		for k in 5:
			for row in 6:
				s.box(Vector3(0.5, 0.52, 1.24), Vector3(side * 1.78, -0.2 - row * 0.52, STAIRS.end.y - 0.6 - k * 1.2 - (row % 2) * 0.2), s.vary(WET_STONE.darkened(0.1 + row * 0.09), 0.1))
		for k in 5:
			s.box(Vector3(0.75, 0.62, 1.22), Vector3(side * 1.95, 0.24, STAIRS.end.y - 0.65 - k * 1.2), s.vary(WET_STONE, 0.12), Vector3(0, s.rng.randf_range(-3, 3), 0), Vector2(0.86, 0.94))
	# The doorway at the bottom.
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.6, 2.6, 0.7), Vector3(side * 1.25, -1.9, STAIRS.position.y - 0.1), WET_STONE.darkened(0.3))
	s.box(Vector3(4.4, 1.3, 0.8), Vector3(0, -0.05, STAIRS.position.y - 0.25), WET_STONE.darkened(0.1), Vector3.ZERO, Vector2(0.94, 0.9))
	s.box(Vector3(3.2, 3.6, 0.2), Vector3(0, -1.9, STAIRS.position.y - 0.9), Color(0.03, 0.03, 0.035))
	s.floor_dark = 0.3
	# What is left of the bell tower: two piers, one arch and an oak beam.
	for side: float in [-1.0, 1.0]:
		for row in 11:
			var wide := 1.75 - row * 0.035
			s.box(Vector3(wide, 0.64, wide + 0.25), Vector3(side * 3.35 + s.rng.randf_range(-0.05, 0.05), 0.32 + row * 0.63, -0.6), s.vary(WET_STONE.lightened(0.03 + row * 0.008), 0.12), Vector3(0, s.rng.randf_range(-3, 3), 0), Vector2(0.97, 0.97))
		s.box(Vector3(2.3, 0.6, 2.6), Vector3(side * 3.4, 0.2, -0.6), WET_STONE.darkened(0.12), Vector3.ZERO, Vector2(0.9, 0.9))
		Props.rocks(s, Vector3(side * 4.4, -0.1, 0.9), 0.6, 3, WET_STONE)
		Props.rocks(s, Vector3(side * 3.6, -0.1, -3.4), 0.8, 4, WET_STONE)
		for k in 3:
			_strands(s, Vector3(side * (2.6 + k * 0.5), 3.4 + k * 1.3, 0.5), 1.5, 9, 0.28, WEED)
		CourtProps.barnacles(s, Vector3(side * 3.0, 0.9, 0.42), 0.6, 14, Vector3(0, 0, 1))
		CourtProps.coral(s, Vector3(side * 2.75, 0.0, 1.5), 0.75, CourtProps.CORALS[0 if side < 0.0 else 2])
	for i in 9:
		# The arch, broken off on one side.
		if i in [6, 7]:
			continue
		var a := PI * (i + 0.5) / 9.0
		s.box(Vector3(1.35, 1.15, 1.5), Vector3(-cos(a) * 3.3, 6.9 + sin(a) * 2.0, -0.6), s.vary(WET_STONE.lightened(0.1), 0.12), Vector3(0, 0, rad_to_deg(-a) + 90.0), Vector2(0.9, 1.0))
	s.box(Vector3(7.4, 0.5, 0.55), Vector3(0, 7.15, -0.6), Props.DARK_WOOD, Vector3(0, 0, 1.2))
	s.box(Vector3(6.8, 0.3, 0.35), Vector3(0.1, 6.75, -0.95), Props.DARK_WOOD.lightened(0.04), Vector3(0, 0, -1.5))


## The bell itself, hanging from the origin, so whoever holds it can swing it.
static func bell() -> Node3D:
	var both := LANDMARKS.instantiate() as Node3D
	var b := both.get_node("Bell") as Node3D
	both.remove_child(b)
	b.owner = null
	both.free()
	b.rotation = Vector3(0, 0.35, 0)
	b.scale = Vector3.ONE * BELL_SIZE
	b.position = Vector3(0, -BELL_HEIGHT * BELL_SIZE - 0.2, 0)
	return b


## What the bell's entrance gains at each step up. `look` is 1 to 3.
static func bell_extra(s: Sculpt, look: int) -> void:
	match look:
		1:
			# Thorns of red coral break through the kerb, and skulls line the way down.
			for side: float in [-1.0, 1.0]:
				for k in 4:
					_spike(s, Vector3(side * (2.2 + (k % 2) * 0.25), 0.3, 2.2 - k * 1.25), Vector3(side * 0.35, 1.0, 0.25), s.rng.randf_range(0.9, 1.6), CourtProps.CORALS[0].darkened(0.15))
				Props.skull(s, Vector3(side * 1.95, 0.52, 2.0), side * -20.0, 1.5)
				Props.skull(s, Vector3(side * 1.95, 0.52, 0.8), side * -50.0, 1.3)
		2:
			# Someone chained the bell down. It didn't help.
			for side: float in [-1.0, 1.0]:
				_thick_chain(s, Vector3(side * 4.0, 5.6, 0.45), Vector3(side * -2.35, 0.55, 1.6), 0.25)
				_thick_chain(s, Vector3(side * 2.6, 6.3, 0.35), Vector3(side * 2.4, 0.5, 2.4), 0.12)
				_thick_chain(s, Vector3(side * 4.15, 4.4, 0.5), Vector3(0, 3.0, 1.7), 0.3)
				s.lathe([Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.3, 0.3), Vector2(0.0, 0.34)], Vector3(side * 2.4, 0.5, 2.4), Props.IRON, 8)
		3:
			# The drowned climb out: hands on every edge.
			for side: float in [-1.0, 1.0]:
				for k in 4:
					hand(s, Vector3(side * 1.62, 0.52, 2.0 - k * 1.15), side * -90.0 + s.rng.randf_range(-20, 20), 1.7, DROWNED_SKIN)
				_arm(s, Vector3(side * 0.95, -1.4, 0.9 - side * 0.4), Vector3(side * 0.7, 1.15, 1.5 - side * 0.5), 1.9)
				_arm(s, Vector3(side * 0.4, -1.9, -0.6), Vector3(side * 0.25, 0.75 + side * 0.25, 0.1), 1.9)
				for k in 3:
					_spike(s, Vector3(side * (2.7 + k * 0.55), 0.2, 1.9 - k * 0.2), Vector3(side * 0.5, 1.0, 0.4), 2.4 - k * 0.4, CourtProps.CORALS[0].darkened(0.3))


# ------------------------------------------------------------ Wispmire: the last ferry

static func ferry_gate(s: Sculpt) -> void:
	s.floor_dark = 0.0
	CourtProps.ferry_landing(s, Vector3(0, -0.16, POND.end.y + 0.3), 180.0, BOARDWALK, Color(1.0, 0.72, 0.36))
	for i in 11:
		var a := TAU * i / 11.0 + 0.2
		var p := Vector3(cos(a) * 4.9, -0.1, -0.3 + sin(a) * 6.5)
		if p.z > 4.6 and absf(p.x) < 2.6:
			continue
		Props.reeds(s, p, s.rng.randf_range(1.1, 1.8), 9, 0.6)
		if i % 3 == 0:
			Props.rocks(s, p + Vector3(0.4, 0, 0.3), 0.4, 2, WET_STONE)
	Props.lily_pads(s, Vector3(3.0, -0.08, 2.2), 7, 1.3)
	Props.lily_pads(s, Vector3(-3.1, -0.08, 1.0), 5, 1.1)
	willow(s, Vector3(-5.0, 0, 0.8), 7.4)


## The boat with nobody in it, at the origin, so it can rock.
static func ferry_boat(s: Sculpt) -> void:
	s.floor_dark = 0.0
	CourtProps.ferry(s, Vector3.ZERO, 0, Vector2.ZERO, Color(1.0, 0.72, 0.36))


## What lies on the boat at each step up. `look` is 1 to 3.
static func ferry_extra(s: Sculpt, look: int) -> void:
	s.floor_dark = 0.0
	match look:
		1:
			for side: float in [-1.0, 1.0]:
				for z: float in [-3.4, -2.4, 2.2, 3.2]:
					Props.skull(s, Vector3(side * 1.27, 0.86 + pow(maxf(absf(z) - 3.0, 0.0), 1.6) * 0.32, z), side * 90.0, 1.7)
			Props.bones(s, Vector3(0.1, 0.38, 3.2), 9, 0.8)
		2:
			# Ribs too large for any animal of the bog stand over the shelter.
			for i in 5:
				var z := -2.0 + i * 1.0
				for side: float in [-1.0, 1.0]:
					s.tube([Vector3(side * 1.25, 0.5, z), Vector3(side * 2.1, 1.7, z + 0.05), Vector3(side * 1.75, 3.1, z + 0.15), Vector3(side * 0.7, 3.9 - absf(i - 2) * 0.18, z + 0.3)], 0.17, 0.05, s.vary(OLD_BONE, 0.08), 6)
			Props.bones(s, Vector3(0, 0.38, -3.4), 16, 1.0)
			for k in 4:
				Props.skull(s, Vector3(-0.5 + k * 0.36, 0.5 + (k % 2) * 0.2, 2.6), k * 40.0 - 60.0, 1.6)
		3:
			# The prow carries the skull of a great stag, and names nobody will read again.
			s.begin(Vector3(0, 1.75, -5.2), 180.0)
			Props.skull(s, Vector3.ZERO, 0, 4.6)
			s.end()
			for side: float in [-1.0, 1.0]:
				CourtProps.antler(s, Vector3(side * 0.35, 2.75, -5.15), side, 2.6)
				for k in 5:
					var z := -1.8 + k * 0.95
					s.tube([Vector3(side * 1.75, 3.0, z), Vector3(side * 1.75, 2.1, z)], 0.012, 0.012, Props.ROPE, 3)
					Props.skull(s, Vector3(side * 1.75, 1.75, z), side * 90.0, 1.4)
				hand(s, Vector3(side * 1.3, 0.8, 0.7), side * -90.0, 1.6, DROWNED_SKIN.darkened(0.2))
				hand(s, Vector3(side * 1.3, 0.8, -0.5), side * -90.0, 1.6, DROWNED_SKIN.darkened(0.2))


# ------------------------------------------------------------ parts

## A hand gripping an edge at `at`, with the fingers over it toward its own +z.
static func hand(s: Sculpt, at: Vector3, turn: float, size: float, skin: Color) -> void:
	s.begin(at, turn, size)
	s.ball(Vector3(0.07, 0.035, 0.08), Vector3(0, 0.03, -0.02), skin, 0.05, 1)
	for i in 4:
		var x := -0.055 + i * 0.037
		var long := 0.13 - absf(i - 1.4) * 0.014
		s.tube([Vector3(x, 0.035, 0.03), Vector3(x * 1.15, 0.065, 0.03 + long * 0.55), Vector3(x * 1.2, -0.02, 0.04 + long)], 0.017, 0.009, skin.darkened(0.06), 5)
	s.tube([Vector3(0.06, 0.03, -0.02), Vector3(0.12, 0.045, 0.03), Vector3(0.12, 0.0, 0.075)], 0.019, 0.01, skin.darkened(0.06), 5)
	s.tube([Vector3(0, 0.02, -0.06), Vector3(0, -0.06, -0.16), Vector3(0.01, -0.3, -0.2)], 0.045, 0.06, skin.darkened(0.12), 6)
	s.end()


## An arm reaching up out of the dark, fingers spread.
static func _arm(s: Sculpt, from: Vector3, to: Vector3, size: float) -> void:
	var elbow := from.lerp(to, 0.5) + Vector3(0.12, 0, -0.16)
	s.tube([from, elbow, to], 0.075 * size, 0.042 * size, DROWNED_SKIN.darkened(0.1), 7)
	s.ball(Vector3(0.065, 0.075, 0.035) * size, to + Vector3(0, 0.05 * size, 0), DROWNED_SKIN, 0.05, 1)
	for i in 5:
		var a := deg_to_rad(-48.0 + i * 24.0)
		var way := Vector3(sin(a), cos(a), 0.0)
		var root := to + Vector3(0, 0.05 * size, 0) + way * 0.06 * size
		s.tube([root, root + way * 0.07 * size, root + way * 0.12 * size + Vector3(0, 0, 0.05 * size)], 0.017 * size, 0.008 * size, DROWNED_SKIN.darkened(0.05), 5)


static func _spike(s: Sculpt, at: Vector3, lean: Vector3, length: float, color: Color) -> void:
	var up := lean.normalized() * length
	s.tube([at, at + up * 0.55 + Vector3(0.05, 0, 0.04), at + up], 0.11, 0.012, s.vary(color, 0.12), 6)


static func _thick_chain(s: Sculpt, from: Vector3, to: Vector3, sag: float) -> void:
	var path: Array = []
	var links := maxi(roundi(from.distance_to(to) / 0.42), 4)
	for i in links + 1:
		var t := i / float(links)
		path.append(from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	for i in links:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var side := (b - a).normalized().cross(Vector3.UP if i % 2 == 0 else Vector3.FORWARD).normalized() * 0.13
		s.tube([a, a.lerp(b, 0.2) + side, a.lerp(b, 0.85) + side, b, a.lerp(b, 0.85) - side, a.lerp(b, 0.2) - side, a], 0.045, 0.045, Props.IRON, 5)


## Thin strands hanging down with small leaves on them. They move in the wind.
static func _strands(s: Sculpt, at: Vector3, length: float, count: int, spread: float, color: Color) -> void:
	s.layer = Sculpt.Layer.SWAY
	s.sway(0.35, 0.0, length)
	for i in count:
		var a := s.rng.randf() * TAU
		var top := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf() * spread
		var long := length * s.rng.randf_range(0.55, 1.0)
		var tint := s.vary(color, 0.2)
		s.tube([top, top + Vector3(0.03, -long * 0.5, 0.02), top - Vector3(0, long, 0)], 0.012, 0.006, tint.darkened(0.3), 3)
		var leaves := int(long / 0.16)
		for k in leaves:
			var p := top - Vector3(0, long * (k + 0.5) / leaves, 0)
			var b := s.rng.randf() * TAU
			var out := Vector3(cos(b) * 0.07, -0.13, sin(b) * 0.07)
			var side := Vector3(-sin(b), 0, cos(b)) * 0.018
			s.quad(p, p + out * 0.5 + side, p + out, p + out * 0.5 - side, tint)
			s.quad(p, p + out * 0.5 - side, p + out, p + out * 0.5 + side, tint.darkened(0.12))
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID


## A weeping willow that leans over the water.
static func willow(s: Sculpt, at: Vector3, height: float) -> void:
	var lean := Vector3(1.3, 0, -1.6)
	s.tube([at + Vector3(0, -0.2, 0), at + Vector3(0.1, height * 0.3, 0.1), at + lean * 0.5 + Vector3(0, height * 0.62, 0), at + lean + Vector3(0, height * 0.85, 0)], 0.42, 0.16, CourtProps.BARK, 8)
	var crown := at + lean + Vector3(0, height * 0.85, 0)
	for i in 11:
		var a := TAU * i / 11.0
		var reach := s.rng.randf_range(1.5, 2.9)
		var tip := crown + Vector3(cos(a) * reach, s.rng.randf_range(-0.2, 0.7), sin(a) * reach)
		s.tube([crown - lean * 0.2 - Vector3(0, 0.6, 0), crown.lerp(tip, 0.5) + Vector3(0, 0.55, 0), tip], 0.1, 0.03, CourtProps.BARK, 5)
		for k in 3:
			var p := crown.lerp(tip, 0.45 + k * 0.27) + Vector3(0, 0.3 - k * 0.12, 0)
			_strands(s, p, minf(p.y - 1.9, s.rng.randf_range(2.2, 3.8)), 13, 0.55, Color(0.33, 0.4, 0.2))
