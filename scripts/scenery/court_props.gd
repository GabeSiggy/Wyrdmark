class_name CourtProps
extends RefCounted
## Props with the Hollow Courts look (hollow-courts spec HC8, HC9): the Oathtree, round houses
## held by roots, oath posts, round-bellied boats and doors in the hills. They are plain
## stand-ins: finished models replace them one at a time (art request `hawmoor`).
## Like Props, everything stands on y = 0, faces +z and collides with nothing.

const BARK := Color(0.3, 0.26, 0.24, 2.0 + Sculpt.Stuff.BARK)
const ROOT := Color(0.27, 0.22, 0.19, 2.0 + Sculpt.Stuff.BARK)
const LIME := Color(0.74, 0.72, 0.68, 2.0 + Sculpt.Stuff.ROCK)
const THATCH := Color(0.47, 0.42, 0.34, 2.0 + Sculpt.Stuff.HAY)
const WICKER := Color(0.45, 0.34, 0.2, 2.0 + Sculpt.Stuff.BARK)
const BLOSSOM := Color(0.92, 0.82, 0.84)
const BERRY := Color(0.55, 0.06, 0.08)
const MADDER := Color(0.55, 0.16, 0.16)
const WOOL := Color(0.8, 0.74, 0.62)
const MOSS_GREEN := Color(0.3, 0.37, 0.22)
const WEED := Color(0.2, 0.28, 0.14)
const CORALS: Array[Color] = [Color(0.42, 0.1, 0.14), Color(0.48, 0.25, 0.18), Color(0.28, 0.16, 0.34), Color(0.48, 0.44, 0.42)]
const RIBBONS: Array[Color] = [MADDER, WOOL, MOSS_GREEN, WOOL]

## The two round rooms of a house: middle, radius, wall height. runewick.gd collides with these.
const ROOMS: Array = [[Vector3(-1.7, 0, 0), 2.5, 3.0], [Vector3(2.5, 0, 0.35), 1.85, 2.4]]
## How wide the Oathtree's trunk is where players walk (radius in metres).
const TRUNK := 2.0


## A thing that grew out of the wood: a pale antler curling toward `side` along x.
static func antler(s: Sculpt, at: Vector3, side: float, size: float) -> void:
	s.begin(at, 0.0, size)
	var p: Array = [Vector3(0, -0.1, 0), Vector3(side * 0.4, 0.25, 0), Vector3(side * 0.75, 0.85, 0.05), Vector3(side * 0.6, 1.55, 0.1)]
	s.tube(p, 0.08, 0.02, Props.BONE, 5)
	for k in 3:
		var from: Vector3 = (p[1] as Vector3).lerp(p[2], k * 0.45) if k < 2 else (p[2] as Vector3).lerp(p[3], 0.3)
		s.tube([from, from + Vector3(side * 0.28, 0.12, 0.05), from + Vector3(side * 0.38, 0.45, 0.08)], 0.05, 0.012, Props.BONE, 4)
	s.end()


## A house of two round rooms leaning on each other, 9 by 5 metres like the layout's plots.
static func round_house(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	var lean := 1.0 if s.rng.randf() > 0.5 else -1.0
	for i in ROOMS.size():
		var room: Array = ROOMS[i]
		var r: float = room[1]
		_round_room(s, room[0], r, room[2], r * s.rng.randf_range(1.95, 2.3), lean * (1.0 if i == 0 else -1.0), i == 0)
	s.end()


## One lime-washed room held by living roots, under a tall crooked thatch.
static func _round_room(s: Sculpt, at: Vector3, r: float, wall_h: float, roof_h: float, bend: float, door: bool) -> void:
	s.begin(at)
	s.lathe([Vector2(r * 1.05, 0), Vector2(r * 0.97, wall_h * 0.4), Vector2(r * 0.95, wall_h)], Vector3.ZERO, LIME, 28)
	for i in 24:
		var a := TAU * i / 24.0
		if door and _off_door(a) < 0.4:
			continue
		Props.rock(s, Vector3(cos(a), 0, sin(a)) * r * 1.07 + Vector3(0, 0.05, 0), 0.3, Props.STONE.darkened(0.1))
	_thatch(s, r, wall_h, roof_h, bend, door)
	# Roots grip the wall.
	for i in 7:
		var a := TAU * (i + 0.5) / 7.0 + s.rng.randf_range(-0.15, 0.15)
		if door and _off_door(a) < 0.5:
			continue
		var twist := s.rng.randf_range(-0.35, 0.35)
		var pts: Array = [Vector3(cos(a + twist), 0, sin(a + twist)) * (r + 0.7) + Vector3(0, -0.1, 0)]
		for q: Array in [[0.5, 1.12, 0.35], [0.3, 1.02, 0.45], [-0.1, 1.0, 0.75], [0.1, 1.05, 1.0]]:
			pts.append(Vector3(cos(a + twist * q[0]), 0, sin(a + twist * q[0])) * r * q[1] + Vector3(0, wall_h * (q[2] as float) - 0.35, 0))
		s.tube(pts, 0.17, 0.09, ROOT, 6)
	if door:
		_door(s, r * 0.98)
	for a: float in ([0.62, 2.52, 4.4, 5.5] if door else [1.35, 0.2]):
		s.begin(Vector3(cos(a), 0, sin(a)) * r + Vector3(0, wall_h * 0.56, 0), 90.0 - rad_to_deg(a))
		_round_window(s)
		s.end()
	s.end()


## How far an angle round the wall is from the door, which faces +z.
static func _off_door(a: float) -> float:
	return absf(angle_difference(a, PI * 0.5))


## Rings of straw that hang low at the eaves, draw in fast and lean over at the tip.
static func _thatch(s: Sculpt, r: float, wall_h: float, roof_h: float, bend: float, door: bool) -> void:
	var middle := func(t: float) -> Vector3: return Vector3(bend * pow(t, 3.0) * roof_h * 0.2, wall_h - 0.5 + t * roof_h, 0)
	var wide := func(t: float) -> float: return (r + 0.55) * pow(1.0 - t, 1.55) + 0.1
	var grid: Array[Array] = []
	for iy in 17:
		var t := iy / 16.0
		var ring: Array[Vector3] = []
		for k in 30:
			var a := TAU * k / 30.0
			var brow := 0.55 * exp(-pow(_off_door(a) / 0.36, 2.0)) * maxf(1.0 - t * 4.0, 0.0) if door else 0.0
			var out: float = wide.call(t) + s.rng.randf_range(-0.05, 0.05) * (1.0 - t)
			ring.append((middle.call(t) as Vector3) + Vector3(cos(a) * out, brow, sin(a) * out))
		grid.append(ring)
	Props.rounded(s, grid, THATCH)
	s.lathe([Vector2(r * 0.93, 0.35), Vector2(r + 0.45, 0.02), Vector2(r + 0.65, 0.0)], Vector3(0, wall_h - 0.52, 0), THATCH.darkened(0.45), 30)
	for t: float in [0.3, 0.52]:
		var band: Array = []
		for k in 25:
			var a := TAU * k / 24.0
			var out: float = wide.call(t) + 0.03
			band.append((middle.call(t) as Vector3) + Vector3(cos(a) * out, sin(k * 3.0) * 0.05, sin(a) * out))
		s.tube(band, 0.045, 0.045, Props.ROPE.darkened(0.4), 5)
	# The roof pole curls over and carries a lantern.
	var tip: Vector3 = middle.call(0.97)
	s.tube([tip - Vector3(bend * 0.15, 0.6, 0), tip + Vector3(bend * 0.2, 0.3, 0), tip + Vector3(bend * 0.6, 0.4, 0), tip + Vector3(bend * 0.8, 0.12, 0)], 0.12, 0.04, ROOT, 5)
	Props._lantern_body(s, tip + Vector3(bend * 0.8, -0.3, 0), Props.LANTERN, 0.85)


static func _door(s: Sculpt, z: float) -> void:
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 1.1, -0.1, z + 0.3), Vector3(side * 0.9, 1.0, z + 0.1), Vector3(side * 0.76, 1.8, z + 0.03), Vector3(side * 0.12, 2.36, z + 0.03), Vector3(-side * 0.3, 2.44, z + 0.15)], 0.15, 0.07, ROOT, 6)
	s.box(Vector3(1.7, 0.12, 0.9), Vector3(0, 0.06, z + 0.4), Props.STONE)
	s.begin(Vector3(0, 0.06, z + 0.02))
	s.cutout(PackedVector2Array([Vector2(-0.7, 0), Vector2(0.7, 0), Vector2(0.7, 1.55), Vector2(0.5, 1.98), Vector2(0.0, 2.22), Vector2(-0.5, 1.98), Vector2(-0.7, 1.55)]), 0.12, Color(0.17, 0.27, 0.25, 2.0 + Sculpt.Stuff.WOOD))
	s.end()
	s.layer = Sculpt.Layer.GLOW
	VowMarks.mark(s, s.rng.randi_range(0, 11), Vector3(0, 0.95, z + 0.13), 0.7, Props.LANTERN)
	s.layer = Sculpt.Layer.SOLID


static func _round_window(s: Sculpt) -> void:
	var rim: Array = []
	for k in 17:
		rim.append(Vector3(cos(TAU * k / 16.0) * 0.38, sin(TAU * k / 16.0) * 0.38, 0.04))
	s.tube(rim, 0.07, 0.07, ROOT, 5)
	s.layer = Sculpt.Layer.GLOW
	for k in 16:
		s.tri(Vector3(0, 0, 0.03), (rim[k] as Vector3) * Vector3(1, 1, 0.75), (rim[k + 1] as Vector3) * Vector3(1, 1, 0.75), Color(0.95, 0.56, 0.2))
	s.layer = Sculpt.Layer.SOLID
	s.tube([Vector3(-0.38, 0, 0.05), Vector3(0, 0.05, 0.07), Vector3(0.38, 0, 0.05)], 0.03, 0.03, ROOT, 4)
	s.tube([Vector3(0, -0.38, 0.05), Vector3(-0.05, 0, 0.07), Vector3(0, 0.38, 0.05)], 0.03, 0.03, ROOT, 4)


## The Oathtree: a hollow hawthorn, 17 metres tall, in flower and in berry at once. Vow ribbons
## and lanterns hang from it. Its lowest leaves are 9 metres up, clear of the player's camera.
static func oathtree(s: Sculpt, at: Vector3) -> void:
	s.begin(at, 0.0, 0.85)
	# Many stems grown together, open in front.
	var stems := 13
	for i in stems:
		var a := TAU * (i + 0.5) / stems + PI * 0.5 + (0.12 if i == 0 else -0.12 if i == stems - 1 else 0.0)
		var path: Array = []
		for q: Array in [[-0.3, s.rng.randf_range(3.6, 4.7), -0.25], [-0.12, 2.9, 0.35], [0.0, 2.1, 2.0], [0.25, 1.7, 5.0], [0.7, 1.45, 8.5], [1.1, 1.5, 11.5]]:
			path.append(Vector3(cos(a + q[0]) * q[1], q[2], sin(a + q[0]) * q[1]))
		s.tube(path, 0.55, 0.45, BARK, 7)
	s.lathe([Vector2(1.5, 3.6), Vector2(1.5, 8.0), Vector2(1.4, 11.8), Vector2(0.4, 12.4)], Vector3.ZERO, BARK.darkened(0.3), 14)
	# The hollow, lit from inside, with the oldest vow above it.
	s.layer = Sculpt.Layer.GLOW
	for k in 12:
		var a0 := PI * k / 12.0
		var a1 := PI * (k + 1) / 12.0
		s.tri(Vector3(0, 0.2, 1.35), Vector3(cos(a0) * 1.0, 0.2 + sin(a0) * 3.5, 1.3), Vector3(cos(a1) * 1.0, 0.2 + sin(a1) * 3.5, 1.3), Color(0.62, 0.32, 0.1))
	VowMarks.mark(s, 0, Vector3(0, 4.3, 2.3), 1.7, Color(0.85, 0.5, 0.2), 0.055)
	s.layer = Sculpt.Layer.SOLID
	var limbs := 11
	for i in limbs:
		_limb(s, TAU * i / limbs + s.rng.randf_range(-0.2, 0.2))
	s.end()


static func _limb(s: Sculpt, a: float) -> void:
	var d := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-d.z, 0, d.x) * s.rng.randf_range(-2.0, 2.0)
	var reach := s.rng.randf_range(8.0, 12.0)
	var up := s.rng.randf_range(1.5, 7.0)
	var p: Array = [Vector3(0, 9.5, 0) + d * 0.9, Vector3(0, 12.0, 0) + d * reach * 0.33 + side * 0.3, Vector3(0, 12.4 + up * 0.6, 0) + d * reach * 0.68 + side, Vector3(0, 12.0 + up, 0) + d * reach + side * 0.6]
	s.tube(p, 0.55, 0.1, BARK, 7)
	var heart := Vector3(0, 13, 0)
	for k in 6:
		var from: Vector3 = (p[1] as Vector3).lerp(p[2], k / 3.0) if k < 3 else (p[2] as Vector3).lerp(p[3], (k - 3) / 2.0)
		var tip := from + Vector3(s.rng.randf_range(-2.6, 2.6), s.rng.randf_range(0.6, 3.0), s.rng.randf_range(-2.6, 2.6))
		s.tube([from, from.lerp(tip, 0.5) + Vector3(0, 0.4, 0), tip], 0.16, 0.03, BARK, 5)
		s.sway(0.3, 10.0, 12.0)
		Props.leaves(s, tip, s.rng.randf_range(1.5, 2.2), s.vary(BLOSSOM, 0.1), heart, 15)
		Props.leaves(s, from + Vector3(0, 0.9, 0), 1.3, s.vary(BLOSSOM.lerp(MOSS_GREEN, 0.45), 0.1), heart, 9)
		s.sway(0.0)
		for b in 5:
			s.ball(Vector3.ONE * 0.13, tip + Vector3(s.rng.randfn(), s.rng.randfn() - 0.6, s.rng.randfn()) * 0.75, BERRY, 0.0, 1)
	for k in 5:
		var hang: Vector3 = (p[1] as Vector3).lerp(p[3], 0.1 + k * 0.2)
		var long := s.rng.randf_range(1.8, 4.2)
		if k % 2 == 0:
			s.tube([hang, hang - Vector3(0, long, 0)], 0.02, 0.02, Props.ROPE.darkened(0.4), 3)
			Props._lantern_body(s, hang - Vector3(0, long + 0.4, 0), Props.LANTERN, 1.25)
		for q in 3:
			Props.hanging(s, hang + Vector3(s.rng.randf_range(-0.8, 0.8), 0, s.rng.randf_range(-0.8, 0.8)), long * 0.9, 2, 0.15, RIBBONS[s.rng.randi_range(0, 3)])


## A crooked broad tree for the woods far away, cheap enough to plant by the hundred.
static func far_tree(s: Sculpt, height: float, leaf: Color) -> void:
	var fork := Vector3(height * 0.08, height * 0.42, 0)
	s.tube([Vector3(0, -0.3, 0), Vector3(-height * 0.05, height * 0.2, 0), fork], height * 0.07, height * 0.045, BARK, 5)
	for i in 5:
		var a := TAU * i / 5.0 + s.rng.randf()
		var tip := fork + Vector3(cos(a) * height * 0.33, height * s.rng.randf_range(0.14, 0.4), sin(a) * height * 0.33)
		s.tube([fork, fork.lerp(tip, 0.5) + Vector3(0, height * 0.05, 0), tip], height * 0.035, height * 0.01, BARK, 4)
		s.sway(0.3, height * 0.4, height * 0.5)
		Props.leaves(s, tip, height * 0.19, leaf, fork, 6)
		Props.leaves(s, fork.lerp(tip, 0.55) + Vector3(0, height * 0.16, 0), height * 0.15, leaf, fork, 5)
		s.sway(0.0)


## A leaning post where people tie their promises: ribbons, small tokens and one vow mark.
static func oath_post(s: Sculpt, at: Vector3, turn: float, height: float, mark: int, ribbon: Color = MADDER) -> void:
	s.begin(at, turn, 1.0, Vector2(s.rng.randf_range(-4, 4), s.rng.randf_range(-5, 5)))
	Props.rocks(s, Vector3.ZERO, 0.3, 4)
	s.tube([Vector3(0, -0.1, 0), Vector3(0.09, height * 0.35, 0.03), Vector3(-0.07, height * 0.7, 0), Vector3(0.04, height, 0.02)], 0.17, 0.1, ROOT, 7)
	for side: float in [-1.0, 1.0]:
		var end := Vector3(side * height * 0.17, height * (0.9 + side * 0.05), 0.06)
		s.tube([Vector3(0, height * 0.74, 0), Vector3(side * height * 0.09, height * 0.78, 0.05), end], 0.08, 0.03, ROOT, 5)
		for k in 3:
			var from := Vector3(0, height * 0.75, 0).lerp(end, 0.4 + k * 0.3)
			Props.hanging(s, from, height * s.rng.randf_range(0.25, 0.42), 3, 0.09, ribbon if k != 1 else WOOL)
		s.tube([end, end - Vector3(0, 0.45, 0)], 0.012, 0.012, Props.ROPE, 3)
		s.cyl(0.11, 0.11, 0.03, end + Vector3(0, -0.56, -0.015), Props.BRONZE, 9, Vector3(90, 0, 0))
	for y: float in [0.62, 0.68]:
		s.lathe([Vector2(0.13, 0), Vector2(0.17, 0.04), Vector2(0.13, 0.08)], Vector3(-0.05, height * y, 0), ribbon, 8)
	s.layer = Sculpt.Layer.GLOW
	VowMarks.mark(s, mark, Vector3(0.07, height * 0.3, 0.2), 0.6, Props.LANTERN)
	s.layer = Sculpt.Layer.SOLID
	s.end()


## A round-bellied hide boat with one plain sail. Its keel sits a little under y = 0.
## A wreck has lost its mast, and half the hide on its ribs.
static func round_boat(s: Sculpt, at: Vector3, turn: float, length: float, sail: Color, wreck: bool = false, tilt: Vector2 = Vector2.ZERO) -> void:
	s.begin(at, turn, 1.0, tilt)
	var beam := length * 0.19
	var hide := Color(0.24, 0.18, 0.14, 2.0 + Sculpt.Stuff.CLOTH)
	var outside: Array[Array] = []
	var inside: Array[Array] = []
	var ribs: Array[Array] = []
	var rails: Array[Array] = [[], []]
	for i in 15:
		var t := -1.0 + i / 7.0
		var w := beam * sqrt(maxf(1.0 - pow(absf(t), 2.6), 0.0)) + 0.05
		var lift := pow(absf(t), 2.4) * length * 0.1
		var ring: Array[Vector3] = []
		var inner: Array[Vector3] = []
		for k in 13:
			var a := PI * k / 12.0
			var p := Vector3(-cos(a) * w, 0.75 + lift - sin(a) * 1.15 * (1.0 - absf(t) * 0.5), t * length * 0.5)
			ring.append(p)
			inner.append(p * Vector3(0.96, 1, 0.98) + Vector3(0, 0.05, 0))
		outside.append(ring)
		ribs.append(ring)
		inner.reverse()
		inside.append(inner)
		rails[0].append(ring[0])
		rails[1].append(ring[12])
	if wreck:
		outside = outside.slice(0, 8)
		inside = inside.slice(0, 8)
	Props.rounded(s, outside, hide, false)
	Props.rounded(s, inside, hide.lightened(0.12), false)
	for rail in rails:
		s.tube(rail, 0.08, 0.08, WICKER, 6)
	for i in range(2, 13, 1 if wreck else 2):
		var rib: Array = []
		for p: Vector3 in ribs[i]:
			rib.append(p * Vector3(0.94, 1, 1) + Vector3(0, 0.07, 0))
		s.tube(rib, 0.04, 0.04, WICKER, 4)
	# Floor boards, each as wide as the hull is there.
	for i in 9:
		var t := (i - 4) * 0.165
		var w := beam * sqrt(1.0 - pow(absf(t), 2.6)) * 0.8
		s.box(Vector3(w * 2.0, 0.07, length * 0.08), Vector3(0, 0.12 + pow(absf(t), 2.4) * length * 0.1, t * length * 0.5), s.vary(Props.WOOD.darkened(0.25), 0.1))
	for z: float in [-0.24, 0.02, 0.27]:
		s.box(Vector3(beam * 1.7, 0.07, 0.34), Vector3(0, 0.55, z * length), Props.PALE_WOOD.darkened(0.2))
	if wreck:
		s.tube([Vector3(beam * 0.6, 0.9, -length * 0.1), Vector3(beam * 1.9, 0.5, length * 0.35)], 0.11, 0.06, Props.PALE_WOOD.darkened(0.3), 6)
		s.end()
		return
	# A slanted yard and a patched brown sail.
	var mast := length * 0.62
	s.cyl(0.11, 0.07, mast, Vector3(0, -0.2, length * 0.1), Props.PALE_WOOD.darkened(0.2), 7)
	var low := Vector3(-length * 0.2, mast * 0.66, length * 0.1 + 0.12)
	var high := Vector3(length * 0.2, mast * 1.02, length * 0.1 + 0.12)
	s.tube([low, high], 0.06, 0.05, Props.PALE_WOOD.darkened(0.2), 5)
	for z: float in [-0.46, 0.46]:
		s.tube([Vector3(0, mast * 0.86, length * 0.1), Vector3(0, 0.75 + length * 0.08, z * length)], 0.018, 0.018, Props.ROPE, 3)
	s.layer = Sculpt.Layer.SWAY
	s.sway(0.4, mast * 0.8, -mast * 0.6)
	var at_sail := func(u: float, v: float) -> Vector3:
		var top := low.lerp(high, u)
		var foot := Vector3(lerpf(low.x * 0.9, high.x * 0.9, u), mast * 0.24, low.z)
		return top.lerp(foot, v) + Vector3(0, 0, sin(u * PI) * sin(v * PI) * length * 0.07)
	for i in 8:
		for j in 6:
			var patch := sail.lightened(0.14) if [i, j] in [[2, 3], [5, 1], [6, 4]] else s.vary(sail, 0.04)
			s.quad(at_sail.call(i / 8.0, (j + 1) / 6.0), at_sail.call((i + 1) / 8.0, (j + 1) / 6.0), at_sail.call((i + 1) / 8.0, j / 6.0), at_sail.call(i / 8.0, j / 6.0), patch)
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID
	s.end()


## A flat ferry, ten metres long, with a wicker shelter over its middle. It takes whoever leaves a name.
static func ferry(s: Sculpt, at: Vector3, turn: float, tilt: Vector2, glow: Color) -> void:
	s.begin(at, turn, 1.0, tilt)
	var wood := Props.DARK_WOOD.lightened(0.04)
	for i in 21:
		var z := -5.0 + i * 0.5
		var lift := pow(maxf(absf(z) - 3.0, 0.0), 1.6) * 0.32
		s.box(Vector3(2.5, 0.12, 0.47), Vector3(0, 0.3 + lift, z), s.vary(wood, 0.14), Vector3(0, s.rng.randf_range(-1.5, 1.5), 0))
	for side: float in [-1.0, 1.0]:
		var rail: Array = []
		var keel: Array = []
		for i in 11:
			var z := -5.1 + i * 1.02
			var lift := pow(maxf(absf(z) - 3.0, 0.0), 1.6) * 0.32
			rail.append(Vector3(side * 1.27, 0.75 + lift, z))
			keel.append(Vector3(side * 1.2, 0.2 + lift, z))
			s.box(Vector3(0.1, 0.6, 1.0), Vector3(side * 1.24, 0.42 + lift, z), s.vary(wood, 0.12))
		s.tube(rail, 0.09, 0.09, Props.PALE_WOOD.darkened(0.25), 6)
		s.tube(keel, 0.12, 0.12, wood, 6)
	# The shelter: willow hoops, with moss for a roof.
	var last: Array[Vector3] = []
	for i in 6:
		var hoop: Array = []
		var line: Array[Vector3] = []
		for k in 9:
			var a := PI * k / 8.0
			var p := Vector3(-cos(a) * 1.2, 0.75 + sin(a) * 1.65, -1.6 + i * 0.64)
			hoop.append(p)
			line.append(p)
		s.tube(hoop, 0.05, 0.05, WICKER, 5)
		if i > 0 and i != 3:
			for k in 8:
				var tint := s.vary(MOSS_GREEN, 0.12)
				s.quad(last[k], last[k + 1], line[k + 1], line[k], tint)
				s.quad(line[k], line[k + 1], last[k + 1], last[k], tint.darkened(0.45))
		last = line
	# The ferryman's lantern on a bent pole at the stern, and his long oar.
	s.tube([Vector3(0.9, 0.5, 4.2), Vector3(0.95, 2.6, 4.3), Vector3(0.8, 3.3, 4.6), Vector3(0.4, 3.4, 5.0)], 0.06, 0.04, WICKER, 5)
	Props._lantern_body(s, Vector3(0.4, 2.9, 5.0), glow, 1.2)
	s.tube([Vector3(-0.9, 1.0, 2.6), Vector3(-1.7, 0.2, 6.4)], 0.05, 0.05, Props.PALE_WOOD.darkened(0.2), 5)
	s.box(Vector3(0.34, 0.06, 1.1), Vector3(-1.8, 0.1, 6.9), Props.PALE_WOOD.darkened(0.2), Vector3(12, 12, 0))
	s.end()


## A plank jetty along +z from `at`, on crooked posts. A rope hung with name tags runs beside it: the
## fare for the ferry is a name.
static func ferry_landing(s: Sculpt, at: Vector3, turn: float, length: float, glow: Color) -> void:
	s.begin(at, turn)
	var n := roundi(length / 0.42)
	for i in n:
		if i > n / 2 and s.rng.randf() < 0.12:
			continue
		s.box(Vector3(s.rng.randf_range(1.9, 2.3), 0.09, 0.36), Vector3(s.rng.randf_range(-0.1, 0.1), 0.2, 0.2 + i * 0.42), s.vary(Props.DARK_WOOD.lightened(0.08), 0.16), Vector3(0, s.rng.randf_range(-4, 4), 0))
	var tops: Array[Vector3] = []
	var steps := maxi(roundi(length / 2.4), 2)
	for i in steps + 1:
		var z := length * i / steps
		for side: float in [-1.0, 1.0]:
			var h := s.rng.randf_range(1.5, 1.9) if side > 0.0 else s.rng.randf_range(0.45, 0.8)
			var top := Vector3(side * 1.2 + s.rng.randf_range(-0.12, 0.12), h, z)
			s.tube([Vector3(side * 1.15, -0.6, z), top], 0.12, 0.09, BARK, 6)
			if side > 0.0:
				tops.append(top - Vector3(0, 0.12, 0))
	for i in steps:
		var rope: Array = []
		for k in 7:
			var u := k / 6.0
			rope.append(tops[i].lerp(tops[i + 1], u) - Vector3(0, sin(u * PI) * 0.22, 0))
		s.tube(rope, 0.022, 0.022, Props.ROPE, 4)
		for k in range(1, 6):
			var p: Vector3 = rope[k]
			s.tube([p, p - Vector3(0, 0.14, 0)], 0.008, 0.008, Props.ROPE, 3)
			s.box(Vector3(0.03, 0.26, 0.13), p - Vector3(0, 0.26, 0), s.vary(Props.PALE_WOOD, 0.2), Vector3(s.rng.randf_range(-14, 14), 0, 0))
	# A tall post with a small bronze bell, to call the ferryman, and a lantern.
	s.tube([Vector3(-1.3, -0.5, 0.2), Vector3(-1.45, 2.4, 0.2), Vector3(-1.2, 3.4, 0.2), Vector3(-0.5, 3.7, 0.2)], 0.15, 0.08, BARK, 7)
	s.lathe([Vector2(0.0, 0.42), Vector2(0.12, 0.4), Vector2(0.16, 0.15), Vector2(0.25, 0.0), Vector2(0.2, 0.02)], Vector3(-0.5, 3.1, 0.2), Props.BRONZE.darkened(0.2), 14)
	s.tube([Vector3(-0.5, 3.7, 0.2), Vector3(-0.5, 3.48, 0.2)], 0.02, 0.02, Props.ROPE, 4)
	Props._lantern_body(s, Vector3(-1.05, 2.5, 0.2), glow, 1.1)
	s.end()


## The Vow Stone: a leaning slab with a hole you could drive a cart through. Two people who swore a
## vow joined hands through it. Faces +z, `height` metres tall.
static func vow_stone(s: Sculpt, at: Vector3, turn: float, height: float, glow: Color) -> void:
	s.begin(at, turn, 1.0, Vector2(4, -3))
	var eye := height * 0.62
	var hole := height * 0.17
	var half := height * 0.36
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.22
	# Go once round the hole. Each step is a slice through the stone, from the hole to its edge and back.
	var grid: Array[Array] = []
	for i in 73:
		var a := TAU * i / 72.0
		var up := maxf(sin(a), 0.0) / (height - eye) + maxf(-sin(a), 0.0) / (eye + 1.0)
		var edge := pow(pow(absf(cos(a)) / half, 4.0) + pow(up, 4.0), -0.25)
		var out := Vector3(cos(a), sin(a), 0)
		var ring: Array[Vector3] = []
		for q: Array in [[0.0, 0.5], [0.12, 0.85], [0.4, 1.0], [0.7, 0.95], [0.93, 0.7], [1.0, 0.25], [1.0, -0.25], [0.93, -0.7], [0.7, -0.95], [0.4, -1.0], [0.12, -0.85], [0.0, -0.5]]:
			var p := out * lerpf(hole, edge, q[0]) + Vector3(0, eye, height * 0.065 * (q[1] as float))
			ring.append(p + (out * 0.8 + Vector3(0, 0, signf(q[1] as float) * 0.5)) * noise.get_noise_3dv(p * 2.0))
		grid.append(ring)
	Props.rounded(s, grid, Color(0.42, 0.43, 0.42, 2.0 + Sculpt.Stuff.ROCK))
	s.layer = Sculpt.Layer.GLOW
	for i in 12:
		var a := TAU * i / 12.0
		s.begin(Vector3(cos(a) * hole * 1.42, eye + sin(a) * hole * 1.42, height * 0.068 + 0.28), 0.0, 1.0, Vector2(0, rad_to_deg(a) - 90.0))
		VowMarks.mark(s, i, Vector3(0, -0.4, 0), 0.85, glow)
		s.end()
	s.layer = Sculpt.Layer.SOLID
	s.end()


## A waystone cairn, three metres of stacked field stones with a marked slab on top. The steps match
## the round boxes players bump into: 1.3, 0.9 and 0.5 metres wide.
static func cairn(s: Sculpt, at: Vector3, turn: float, mark: int, glow: Color) -> void:
	s.begin(at, turn)
	for row: Array in [[0.0, 1.25, 11, 0.42], [0.45, 1.1, 10, 0.4], [0.88, 0.92, 8, 0.38], [1.28, 0.72, 7, 0.34], [1.65, 0.5, 5, 0.32]]:
		for i in int(row[2]):
			var a := TAU * (i + s.rng.randf_range(-0.2, 0.2)) / (row[2] as int) + (row[0] as float) * 2.0
			var tint := Props.STONE.darkened(0.12).lerp(Props.MOSS, s.rng.randf() * 0.3)
			Props.rock(s, Vector3(cos(a), 0, sin(a)) * (row[1] as float) * 0.8 + Vector3(0, row[0], 0), row[3], Color(s.vary(tint, 0.12), 1.0), 0.8)
	s.cyl(1.0, 0.4, 1.9, Vector3.ZERO, Props.STONE.darkened(0.45), 9)
	Props.standing_stone(s, Vector3(0, 1.75, 0), 1.7, 0.85, Props.STONE.lightened(0.06))
	s.layer = Sculpt.Layer.GLOW
	for face: float in [0.0, 180.0]:
		s.begin(Vector3.ZERO, face)
		VowMarks.mark(s, mark, Vector3(0, 2.1, 0.31), 0.9, glow)
		s.end()
	s.layer = Sculpt.Layer.SOLID
	for side: float in [-1.0, 1.0]:
		Props.hanging(s, Vector3(side * 0.42, 2.75, 0.1), 0.8, 2, 0.08, MADDER if side > 0.0 else WOOL)
	s.end()


## A torc, the twisted neck ring of a king, open at one side with a knob on each end.
static func torc(s: Sculpt, at: Vector3, r: float, turn: Vector3, color: Color) -> void:
	var basis := Basis.from_euler(turn * PI / 180.0)
	var ring: Array = []
	for i in 19:
		var a := deg_to_rad(110.0 + 320.0 * i / 18.0)
		ring.append(at + basis * (Vector3(cos(a), sin(a), 0) * r))
	s.tube(ring, r * 0.11, r * 0.11, color, 7)
	for tip: Vector3 in [ring[0], ring[18]]:
		s.ball(Vector3.ONE * r * 0.2, tip, color.lightened(0.1), 0.0, 1)


## A hollow hill: a grassy mound with a lit stone doorway and a crown of stones. Each is a court.
static func hollow_hill(s: Sculpt, at: Vector3, turn: float, r: float, glow: Color) -> void:
	s.begin(at, turn)
	var turf := Color(0.36, 0.44, 0.27, 2.0 + Sculpt.Stuff.LAND)
	s.lathe([Vector2(r * 1.25, -2.0), Vector2(r, r * 0.12), Vector2(r * 0.86, r * 0.32), Vector2(r * 0.6, r * 0.5), Vector2(r * 0.3, r * 0.6), Vector2(0.0, r * 0.63)], Vector3.ZERO, turf, 36)
	for x: float in [-1.0, 1.0]:
		Props.standing_stone(s, Vector3(x * r * 0.15, 0, r), r * 0.36, r * 0.12, Props.STONE.darkened(0.1))
	s.box(Vector3(r * 0.48, r * 0.07, r * 0.12), Vector3(0, r * 0.37, r), Props.STONE, Vector3(0, 0, 2))
	s.layer = Sculpt.Layer.GLOW
	s.quad(Vector3(-r * 0.12, 0, r * 0.99), Vector3(r * 0.12, 0, r * 0.99), Vector3(r * 0.12, r * 0.34, r * 0.99), Vector3(-r * 0.12, r * 0.34, r * 0.99), glow.darkened(0.45))
	s.layer = Sculpt.Layer.SOLID
	for i in 7:
		var a := TAU * i / 7.0
		Props.standing_stone(s, Vector3(cos(a) * r * 0.3, r * 0.56, sin(a) * r * 0.3), r * 0.2, r * 0.07, Props.STONE)
	s.end()


## An Irish round tower: tall, thin, slightly tapered, with a stone cap and slit windows.
## A broken one has lost its top. A dead one shows no light.
static func round_tower(s: Sculpt, at: Vector3, height: float, r: float, glow: Color, tilt: Vector2 = Vector2.ZERO, broken: bool = false) -> void:
	s.begin(at, 0.0, 1.0, tilt)
	var stone := Color(0.42, 0.45, 0.46, 2.0 + Sculpt.Stuff.ROCK)
	s.lathe([Vector2(r * 1.12, -4.0), Vector2(r, height * 0.3), Vector2(r * 0.8, height)], Vector3.ZERO, stone, 20)
	if broken:
		_jagged_rim(s, height, r * 0.72, stone)
	else:
		s.lathe([Vector2(r * 0.7, 0), Vector2(r * 0.98, 0), Vector2(r * 0.95, 0.3), Vector2(r * 0.45, r * 1.5), Vector2(0.0, r * 2.7)], Vector3(0, height, 0), stone.darkened(0.2), 20)
	s.layer = Sculpt.Layer.GLOW if glow.a > 0.0 else Sculpt.Layer.SOLID
	for q in 8:
		var a := TAU * q / 8.0
		var y := height * (0.85 if q % 2 == 0 else 0.5)
		s.begin(Vector3(cos(a), 0, sin(a)) * r * (0.92 if q % 2 == 0 else 1.0) + Vector3(0, y, 0), 90.0 - rad_to_deg(a))
		s.quad(Vector3(-0.25, 0, 0), Vector3(0.25, 0, 0), Vector3(0.25, 1.5, 0), Vector3(-0.25, 1.5, 0), glow if glow.a > 0.0 else Color(0.05, 0.06, 0.08))
		s.end()
	s.layer = Sculpt.Layer.SOLID
	s.end()


static func _jagged_rim(s: Sculpt, y: float, r: float, stone: Color) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		s.box(Vector3(r * 0.6, s.rng.randf_range(0.2, 1.3) * r, r * 0.3), Vector3(cos(a) * r, y, sin(a) * r), s.vary(stone, 0.1), Vector3(0, 90.0 - rad_to_deg(a), s.rng.randf_range(-7, 7)))


## A length of round tower lying on its side along z, half sunk: 9 by 3 metres, 1.6 high.
static func fallen_tower(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	var stone := Color(0.42, 0.45, 0.46, 2.0 + Sculpt.Stuff.ROCK)
	for i in 3:
		var length := 2.7 - i * 0.2
		s.begin(Vector3(s.rng.randf_range(-0.12, 0.12), 0.18 - i * 0.05, -4.4 + i * 3.0), s.rng.randf_range(-5, 5))
		s.lathe([Vector2(1.05, 0.0), Vector2(1.42, 0.02), Vector2(1.4, length), Vector2(1.05, length)], Vector3.ZERO, s.vary(stone, 0.08), 22, Vector3(90, 0, 0))
		s.lathe([Vector2(0.0, 0.25), Vector2(1.06, 0.25)], Vector3.ZERO, Color(0.07, 0.08, 0.1), 16, Vector3(90, 0, 0))
		s.lathe([Vector2(1.06, 0.0), Vector2(0.0, 0.0)], Vector3(0, 0, length - 0.2), Color(0.07, 0.08, 0.1), 16, Vector3(90, 0, 0))
		s.end()
	Props.rubble(s, Vector3(0.6, 0, 4.6), 0.9, 7, stone)
	for k in 6:
		coral(s, Vector3(1.3 if k % 2 == 0 else -1.3, 0.0, s.rng.randf_range(-4, 4)), s.rng.randf_range(0.5, 0.9), CORALS[k % 4])
	barnacles(s, Vector3(0, 1.5, 0), 2.6, 40)
	s.end()


## Two leaning piers of a drowned court's arcade, with what is left of the arch between them.
static func court_arch(s: Sculpt, at: Vector3, turn: float, height: float, whole: bool) -> void:
	var stone := Color(0.4, 0.44, 0.47, 2.0 + Sculpt.Stuff.ROCK)
	var half := height * 0.36
	s.begin(at, turn, 1.0, Vector2(s.rng.randf_range(-3, 3), s.rng.randf_range(-4, 4)))
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(height * 0.17, height * 0.74, height * 0.17), Vector3(side * half, height * 0.3, 0), stone, Vector3.ZERO, Vector2(0.86, 0.86))
		s.box(Vector3(height * 0.22, height * 0.06, height * 0.22), Vector3(side * half, height * 0.67, 0), stone.lightened(0.08))
		barnacles(s, Vector3(side * half, 0.6, height * 0.08), 0.8, 24, Vector3(0, 0, 1))
	var blocks := 9
	for i in blocks:
		if not whole and i > 3 and i < 7:
			continue
		var a := PI * (i + 0.5) / blocks
		s.box(Vector3(height * 0.13, height * 0.125, height * 0.15), Vector3(-cos(a) * half, height * 0.7 + sin(a) * half, 0), s.vary(stone, 0.1), Vector3(0, 0, 90.0 - rad_to_deg(a)))
	for i in range(1, 8):
		if whole or i < 3 or i > 7:
			var a := PI * (i + 0.5) / blocks
			Props.hanging(s, Vector3(-cos(a) * half * 0.85, height * 0.7 + sin(a) * half * 0.85, 0.1), height * 0.22, 3, 0.2, WEED)
	s.end()


## A branching coral. `size` is about its height in metres.
static func coral(s: Sculpt, at: Vector3, size: float, color: Color) -> void:
	s.begin(at, s.rng.randf() * 360.0, size)
	var c := Color(color, 2.0 + Sculpt.Stuff.BONE)
	for i in 5:
		var a := TAU * i / 5.0 + s.rng.randf()
		var d := Vector3(cos(a), 0, sin(a))
		var mid := d * 0.22 + Vector3(0, s.rng.randf_range(0.35, 0.6), 0)
		s.tube([Vector3(0, -0.1, 0), d * 0.12 + Vector3(0, 0.2, 0), mid], 0.075, 0.05, c, 5)
		for k in 3:
			var e := d.rotated(Vector3.UP, s.rng.randf_range(-1.1, 1.1))
			var tip := mid + e * s.rng.randf_range(0.12, 0.3) + Vector3(0, s.rng.randf_range(0.2, 0.55), 0)
			s.tube([mid, mid.lerp(tip, 0.5) + e * 0.06, tip], 0.045, 0.02, s.vary(c, 0.12), 4)
	s.end()


static func barnacles(s: Sculpt, at: Vector3, spread: float, count: int, way: Vector3 = Vector3.UP) -> void:
	for i in count:
		var p := at + Vector3(s.rng.randfn(), s.rng.randfn() * 0.25, s.rng.randfn()) * spread * 0.45
		var k := s.rng.randf_range(0.04, 0.1)
		s.ball(Vector3(k, k * 0.8, k), p, s.vary(Color(0.46, 0.46, 0.44, 2.0 + Sculpt.Stuff.BONE), 0.15), 0.25, 0)
		s.ball(Vector3.ONE * k * 0.4, p + way * k * 0.75, Color(0.1, 0.1, 0.14), 0.0, 0)


## A giant woven from willow, six metres tall, watching the people who train.
static func wicker_giant(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	for side: float in [-1.0, 1.0]:
		_weave(s, [[Vector3(side * 0.75, 0, 0), 0.42], [Vector3(side * 0.65, 1.3, 0), 0.36], [Vector3(side * 0.45, 2.5, 0), 0.48]])
		_weave(s, [[Vector3(side * 1.0, 4.3, 0), 0.36], [Vector3(side * 1.75, 3.6, 0.1), 0.3], [Vector3(side * 2.0, 2.5, 0.4), 0.26]])
		antler(s, Vector3(side * 0.2, 5.9, 0), side, 0.8)
	_weave(s, [[Vector3(0, 2.3, 0), 0.75], [Vector3(0, 3.1, 0), 0.85], [Vector3(0, 4.1, 0), 1.05], [Vector3(0, 4.7, 0), 0.6]])
	_weave(s, [[Vector3(0, 4.75, 0.05), 0.3], [Vector3(0, 5.3, 0.08), 0.52], [Vector3(0, 5.95, 0.05), 0.3]])
	for k in 3:
		Props.hanging(s, Vector3(-0.8 + k * 0.8, 4.3, 0.95), 1.6, 3, 0.2, RIBBONS[k])
	s.end()


## Open basketwork through a line of [middle, radius] rings: hoops, and withies between them.
static func _weave(s: Sculpt, rings: Array) -> void:
	var rods := 9
	for i in rods:
		var a := TAU * i / rods
		var path: Array = []
		for ring: Array in rings:
			path.append((ring[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * (ring[1] as float))
		s.tube(path, 0.045, 0.04, WICKER, 4)
	var hoops := (rings.size() - 1) * 4
	for h in hoops + 1:
		var f := h / 4.0
		var n := mini(int(f), rings.size() - 2)
		var c: Vector3 = (rings[n][0] as Vector3).lerp(rings[n + 1][0], f - n)
		var r := lerpf(rings[n][1], rings[n + 1][1], f - n)
		var hoop: Array = []
		for k in 13:
			var a := TAU * k / 12.0
			hoop.append(c + Vector3(cos(a) * r, sin(k * 2.0 + h) * 0.03, sin(a) * r))
		s.tube(hoop, 0.035, 0.035, s.vary(WICKER, 0.15), 4)


## A woven cloth between four corners (front left, front right, back right, back left), crossed
## by bands of a second colour.
static func woven_cloth(s: Sculpt, corners: Array[Vector3], base: Color, band: Color) -> void:
	var cols := 14
	var rows := 8
	var spot := func(u: float, v: float) -> Vector3:
		return corners[0].lerp(corners[1], u).lerp(corners[3].lerp(corners[2], u), v) - Vector3(0, sin(u * PI) * 0.07, 0)
	for i in cols:
		for j in rows:
			var bands := int(i in [2, 3, 10, 11]) + int(j in [1, 2, 6])
			var c := base.lerp(band, [0.0, 0.55, 1.0][bands])
			s.quad(spot.call(float(i) / cols, float(j) / rows), spot.call(float(i + 1) / cols, float(j) / rows), spot.call(float(i + 1) / cols, float(j + 1) / rows), spot.call(float(i) / cols, float(j + 1) / rows), c)
