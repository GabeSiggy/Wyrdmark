class_name WispmireScenery
extends RefCounted
## What the bog looks like: the Bog Yard test room, and Wispmire Hollow's whole route from the
## open mire down to the fairy queen's court (environment-art spec E14, E15). The layout and the
## bog rules are in scripts/levels/bog_yard.gd and wispmire_hollow.gd.
## You must be able to tell the three grounds apart at a glance: peat is dark brown, pools are
## black-green water with reeds, stone is pale flagstones.

const PEAT := Color(0.37, 0.27, 0.18)
const PEAT_WET := Color(0.25, 0.19, 0.14)
const SEDGE := Color(0.42, 0.42, 0.2)
const STONE := Color(0.54, 0.53, 0.5)
const MOSS := Color(0.36, 0.4, 0.21)
const BARK := Color(0.36, 0.31, 0.28)
const WISP := Color(0.62, 1.0, 0.72)
const TRUE_WISP := Color(1.0, 0.86, 0.5)
const FAE := Color(0.72, 0.6, 1.0)
const POOL_DEEP := Color(0.03, 0.05, 0.035)
const POOL_SHALLOW := Color(0.17, 0.2, 0.11)

## The Mirefoot's zig-zag causeway and its pools, as x,z rectangles.
const CAUSEWAY: Array[Rect2] = [Rect2(-2.5, -16, 5, 22), Rect2(-10, -21, 12.5, 5), Rect2(-10, -40, 5, 19), Rect2(-10, -45, 19, 5), Rect2(4, -62, 5, 17), Rect2(-4, -62, 8, 4.5)]
const MIRE_POOLS: Array[Rect2] = [Rect2(-23, -20, 10, 14), Rect2(4.5, -22, 14, 12), Rect2(-3, -38, 14, 12), Rect2(-22, -58, 13, 11), Rect2(12, -50, 10, 16)]

var root: Node3D
var s: Sculpt


static func ring_stones() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 7:
		var a := TAU * i / 7.0 + 0.4
		out.append(Vector3(cos(a) * 13.5, 0, -84 + sin(a) * 13.5))
	return out


func _start(level: Node3D) -> WorldEnvironment:
	root = Node3D.new()
	root.name = "Scenery"
	level.add_child(root)
	return Scenery.stage(root, Scenery.mood("wispmire"))


# ------------------------------------------------------------ shared pieces

static func _inside_any(rects: Array, x: float, z: float, grow: float = 0.0) -> bool:
	for r: Rect2 in rects:
		if r.grow(grow).has_point(Vector2(x, z)):
			return true
	return false


## Peat floor with sedge, except where `bare` rectangles (stone) or `wet` ones (pools) are.
func _peat(area: Rect2, bare: Array, wet: Array, seed_value: int, grassy: float = 1.0) -> void:
	s = Sculpt.new(seed_value)
	s.floor_dark = 0.0
	s.ground(area, 1.6, func(_x: float, _z: float) -> float: return 0.0, func(x: float, z: float) -> Color:
		if _inside_any(wet, x, z, 0.6):
			return PEAT_WET
		var b := Scenery.blotch(x, z, 4.0)
		return PEAT.lerp(PEAT_WET, b).lerp(MOSS.darkened(0.35), smoothstep(0.62, 0.9, Scenery.blotch(z, x, 5.5)) * 0.6))
	s.commit(root, 0.7, 1.8, false)
	Scenery.grass(root, area, 1.1 * grassy, func(x: float, z: float) -> float:
		if _inside_any(bare, x, z, 0.4) or _inside_any(wet, x, z, 0.2):
			return 0.0
		return smoothstep(0.4, 0.85, Scenery.blotch(z, x, 5.5)) * 0.9 + 0.08, SEDGE, seed_value + 1, 0.55)


func _stone_floor(area: Rect2, size: float = 1.4, fill: float = 0.95) -> void:
	# Two layers: earth and moss show where the edge stones have sunk away.
	Props.flagstones(s, area.grow(0.35), 0.055, STONE.lerp(MOSS, 0.1), Callable(), Sculpt.Stuff.FLAGS, 1.0)


## Reeds, lily pads and stones round a pool.
func _pool_rim(r: Rect2) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var n := int((r.size.x + r.size.y) * 0.8)
	for i in n:
		var a := TAU * i / n + s.rng.randf() * 0.2
		var p := c + Vector3(clampf(cos(a) * r.size.x * 0.72, -r.size.x * 0.5, r.size.x * 0.5), 0, clampf(sin(a) * r.size.y * 0.72, -r.size.y * 0.5, r.size.y * 0.5))
		match s.rng.randi_range(0, 4):
			0, 1:
				Props.reeds(s, p, s.rng.randf_range(1.2, 2.0), 11, 0.6, Color(0.42, 0.44, 0.22))
			2:
				Props.rock(s, p, s.rng.randf_range(0.25, 0.55), STONE.lerp(MOSS, 0.4))
			3:
				s.ball(Vector3(0.6, 0.18, 0.5), p, MOSS, 0.2, 1)
	Props.lily_pads(s, c + Vector3(0, 0.23, 0), int(r.get_area() / 14.0), minf(r.size.x, r.size.y) * 0.4)
	# A drowned tree reaching out of the water.
	if r.get_area() > 100.0:
		Props.gnarled_tree(s, c + Vector3(r.size.x * 0.22, -0.3, -r.size.y * 0.18), 4.2, BARK)


## Peat banks, dead trees and leaning stones along one side of the route.
func _bank(x: float, z0: float, z1: float, height: float = 3.0) -> void:
	var side := signf(x)
	Props.cliff(s, Vector3(x, 0, z0), Vector3(x, 0, z1), height, Vector3(-side, 0, 0), PEAT.lightened(0.04), MOSS.darkened(0.25), 1.4)
	var z := z0 - 2.0
	while z > z1 + 1.0:
		match s.rng.randi_range(0, 4):
			0, 1:
				Props.gnarled_tree(s, Vector3(x + side * s.rng.randf_range(0.8, 3.0), height * 0.8, z), s.rng.randf_range(5.0, 8.5), BARK)
			2:
				Props.gnarled_tree(s, Vector3(x - side * 1.4, 0, z), s.rng.randf_range(4.0, 6.0), BARK, Color(0.3, 0.36, 0.18))
			3:
				Props.standing_stone(s, Vector3(x - side * 1.5, -0.2, z), s.rng.randf_range(1.8, 3.2), 1.0, STONE.lerp(MOSS, 0.25), "ogham", WISP.darkened(0.25), -90.0 * side, Vector2(s.rng.randf_range(-10, 10), s.rng.randf_range(-10, 10)))
		if int(-z) % 3 == 0:
			var kinds: Array[StringName] = [&"stump", &"roots", &"log"]
			Props.deadwood(s, kinds[int(-z) % 9 / 3], Vector3(x - side * 1.0, 0, z - 1.4), 90.0 + (int(-z) % 7 - 3) * 9.0, 0.7)
		for i in 2:
			Props.fern(s, Vector3(x - side * (0.9 + 0.4 * i), 0, z - 0.4 - i * 1.1), 1.3)
		s.begin(Vector3(x - side * 0.2, height * 0.95, z - 1.0), 90)
		Props.hanging(s, Vector3.ZERO, height * 0.7, 5, 1.0, MOSS.darkened(0.15))
		s.end()
		z -= s.rng.randf_range(2.6, 4.2)


## A post with a glowing lantern to mark the safe way.
func _wisp_post(at: Vector3, turn: float, color: Color = TRUE_WISP) -> void:
	Props.lantern_post(s, at, turn, color)
	Scenery.post_glow(root, at, turn, color)


## Three joined spirals, as carved at Newgrange. Drawn on a face looking along +z.
func _triskele(at: Vector3, r: float, color: Color, thick: float = 0.07) -> void:
	for arm in 3:
		var c := Vector2.from_angle(TAU * arm / 3.0 + PI * 0.5) * r * 0.52
		var last := Vector2.ZERO
		for i in 27:
			var t := i / 26.0
			var p := c + Vector2.from_angle(TAU * arm / 3.0 - PI * 0.5 + t * TAU * 2.0) * r * 0.5 * (1.0 - t * 0.9)
			if i > 0:
				RuneShapes._stroke(s, at, last, p, thick, color)
			last = p


# ------------------------------------------------------------ the Bog Yard

func build_yard(level: Node3D) -> WorldEnvironment:
	var we := _start(level)
	var stone: Array = [Rect2(-5, 14, 10, 12), Rect2(-2, -15, 4, 30), Rect2(6, -11, 12, 10), Rect2(11, -45, 6, 6)]
	var pool: Array = [Rect2(-17, -10, 10, 8)]
	_peat(Rect2(-45, -70, 90, 110), stone, pool, 101, 0.8)
	s = Sculpt.new(103)
	for r: Rect2 in stone:
		_stone_floor(r)
	s.commit(root, 0.5, 1.8, false)
	s = Sculpt.new(104)
	_pool_rim(pool[0])
	Props.standing_stone(s, Vector3(14, 0, -42), 4.0, 1.6, STONE, "ogham", TRUE_WISP, 0)
	for i in 9:
		var a := TAU * i / 9.0
		Props.mushroom(s, Vector3(14 + cos(a) * 2.6, 0.03, -42 + sin(a) * 2.6), s.rng.randf_range(0.7, 1.2), Color(0.5, 0.34, 0.24), WISP)
	for p: Array in [[Vector3(-3.0, 0, 10), 90], [Vector3(3.0, 0, 2), -90], [Vector3(-3.0, 0, -6), 90], [Vector3(3.0, 0, -14), -90]]:
		_wisp_post(p[0], p[1])
	# The yard's edge: banks and dead trees on every side.
	_bank(-34, 40, -70, 3.4)
	_bank(34, 40, -70, 3.4)
	for x in range(-30, 31, 6):
		Props.gnarled_tree(s, Vector3(x + s.rng.randf_range(-1, 1), 0, -67), s.rng.randf_range(5, 8), BARK)
		Props.gnarled_tree(s, Vector3(x + s.rng.randf_range(-1, 1), 0, 37), s.rng.randf_range(5, 8), BARK)
	for i in 18:
		var p := Vector3(s.rng.randf_range(-31, 31), 0, s.rng.randf_range(-64, 34))
		if _inside_any(stone, p.x, p.z, 3.0) or _inside_any(pool, p.x, p.z, 3.0) or absf(p.x) < 5.0:
			continue
		if i % 2 == 0:
			Props.gnarled_tree(s, p, s.rng.randf_range(3.5, 5.5), BARK, Color(0.3, 0.36, 0.18, float(i % 4 == 0)))
		else:
			Props.reeds(s, p, 1.6, 16, 0.9, Color(0.45, 0.45, 0.24))
	s.commit(root, 0.3)
	Scenery.lamp(root, Vector3(14, 3.0, -39.5), TRUE_WISP, 2.0, 9.0, 0.0)
	Scenery.lamp(root, Vector3(0, 2.8, 8), TRUE_WISP, 1.6, 9.0, 0.0)
	Scenery.fireflies(root, Vector3(0, 1.4, -14), Vector3(60, 2.4, 100), 60, WISP, Vector2(0.08, 0.2), true)
	Scenery.mist(root, Vector3(0, 0.6, -15), Vector3(70, 0.6, 100), 30, Color(0.62, 0.7, 0.6, 0.1), Vector2(4, 8))
	return we


# ------------------------------------------------------------ Wispmire Hollow

func build_hollow(level: Node3D) -> WorldEnvironment:
	var we := _start(level)
	var path := MoodPath.new()
	path.name = "MoodPath"
	path.environment = we.environment
	path.sun = root.get_node("Sun")
	# How thick the fog is belongs to the bog's rules (BogController), not to the mood.
	path.owns_fog_thickness = false
	path.stops = [[10.0, Scenery.mood("wispmire")], [-160.0, Scenery.mood("wispmire_ring")], [-198.0, Scenery.mood("wispmire_pool")], [-246.0, Scenery.mood("wispmire_court")]]
	root.add_child(path)
	_mirefoot()
	_lanthorns_ring()
	_trench()
	_fairy_ring()
	_burial_pool()
	_halls()
	_court()
	return we


## A gap between two leaning stones, for the way from one area to the next.
func _way_through(z: float, width: float, gap: float, glow: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var x0 := side * gap * 0.5
		var x1 := side * width * 0.5
		Props.cliff(s, Vector3(minf(x0, x1), 0, z + 0.6), Vector3(maxf(x0, x1), 0, z + 0.6), 3.4, Vector3(0, 0, 1), PEAT.lightened(0.04), MOSS.darkened(0.25), 0.7, 1.0)
		Props.standing_stone(s, Vector3(side * (gap * 0.5 + 0.2), -0.2, z + 1.2), 4.4, 1.5, STONE.lerp(MOSS, 0.2), "ogham", glow, -side * 12.0, Vector2(0, side * 7.0))


func _mirefoot() -> void:
	_peat(Rect2(-24, -62, 48, 69), CAUSEWAY, MIRE_POOLS, 111)
	s = Sculpt.new(113)
	for r in CAUSEWAY:
		_stone_floor(r, 1.3, 0.93)
	s.commit(root, 0.5, 1.8, false)
	s = Sculpt.new(114)
	for r in MIRE_POOLS:
		_pool_rim(r)
	_bank(-24, 7, -62)
	_bank(24, 7, -62)
	Props.cliff(s, Vector3(-24, 0, 7), Vector3(24, 0, 7), 4.0, Vector3(0, 0, -1), PEAT.lightened(0.04), MOSS.darkened(0.25), 1.2)
	for p: Array in [[Vector3(-3.2, 0, -5), 90], [Vector3(3.2, 0, -14), -90], [Vector3(-10.6, 0, -28), 90], [Vector3(-4.4, 0, -37), -90], [Vector3(3.4, 0, -52), 90], [Vector3(9.6, 0, -58), -90]]:
		_wisp_post(p[0], p[1])
	# The one Norse touch: a drowned crew's longship, half swallowed by the biggest pool.
	Props.longship(s, Vector3(15.5, -0.2, -42), 14, 12.0, Color(0.32, 0.34, 0.24), Props.BONE, true, Vector2(12, -20))
	Scenery.block(root, Vector3(2.6, 2.4, 10.0), Vector3(15.5, 0.8, -42), 14)
	Props.shield(s, Vector3(10.6, 0.3, -36.4), 0.45, Color(0.4, 0.42, 0.26), Props.BONE, Vector3(-50, 20, 0))
	# An old wooden sign nobody should trust.
	Props.signpost(s, Vector3(3.6, 0, -2), [85.0, 200.0, -30.0])
	Props.skull(s, Vector3(3.6, 0, -1.4), 10, 1.2)
	_way_through(-62, 48, 10, TRUE_WISP)
	s.commit(root, 0.3)
	Scenery.lamp(root, Vector3(-2.4, 2.8, -5), TRUE_WISP, 1.8, 9.0, 0.0)
	Scenery.lamp(root, Vector3(-9.8, 2.8, -28), TRUE_WISP, 1.8, 9.0, 0.0)
	Scenery.lamp(root, Vector3(4.2, 2.8, -52), TRUE_WISP, 1.8, 9.0, 0.0)
	Scenery.fireflies(root, Vector3(0, 1.4, -28), Vector3(44, 2.0, 62), 34, WISP, Vector2(0.1, 0.24), true)
	Scenery.mist(root, Vector3(0, 0.6, -28), Vector3(44, 0.5, 64), 20, Color(0.6, 0.7, 0.6, 0.1), Vector2(4, 8))


func _lanthorns_ring() -> void:
	var half := Rect2(0, -101, 18, 34)
	_peat(Rect2(-24, -106, 48, 44), [half, Rect2(-14, -98, 28, 28)], [], 121, 0.7)
	s = Sculpt.new(123)
	_stone_floor(half, 1.7, 0.96)
	s.commit(root, 0.5, 1.8, false)
	s = Sculpt.new(124)
	_bank(-24, -62, -106, 3.6)
	_bank(24, -62, -106, 3.6)
	var stones := ring_stones()
	for i in stones.size():
		var p := stones[i]
		var turn := rad_to_deg(atan2(-p.x, -84.0 - p.z))
		Props.standing_stone(s, p + Vector3(0, -0.4, 0), 5.2 + s.rng.randf_range(-0.8, 1.0), 1.9, STONE.lerp(MOSS, 0.15), "ogham", TRUE_WISP if i % 2 == 0 else WISP.darkened(0.3), turn, Vector2(s.rng.randf_range(-9, 9), s.rng.randf_range(-9, 9)))
	# The herder's crooks, hung with lanterns, stand outside the ring.
	for i in 7:
		var a := TAU * (i + 0.5) / 7.0 + 0.4
		var p := Vector3(cos(a) * 18.5, 0, -84 + sin(a) * 18.5)
		s.tube([p, p + Vector3(0.1, 3.4, 0), p + Vector3(0.4, 4.3, 0), p + Vector3(1.0, 4.4, 0), p + Vector3(1.2, 3.9, 0)], 0.09, 0.06, Props.PALE_WOOD.darkened(0.2), 5)
		Props._lantern_body(s, p + Vector3(1.2, 3.4, 0), WISP, 1.5)
	_way_through(-106, 48, 8, WISP)
	s.commit(root, 0.3)
	Scenery.lamp(root, Vector3(-9, 3.2, -78), WISP, 1.8, 13.0, 0.0)
	Scenery.lamp(root, Vector3(9, 3.2, -91), TRUE_WISP, 1.8, 13.0, 0.0)
	Scenery.fireflies(root, Vector3(0, 1.8, -84), Vector3(38, 2.6, 38), 26, WISP, Vector2(0.12, 0.28), true)
	Scenery.mist(root, Vector3(0, 0.6, -84), Vector3(40, 0.5, 40), 13, Color(0.6, 0.72, 0.62, 0.1), Vector2(4, 8))


## A deep cut through the peat: spade-cut steps, stacked turf, and the dead still in the walls.
func _trench() -> void:
	_peat(Rect2(-8, -160, 16, 54), [Rect2(-1.8, -160, 3.6, 54)], [], 131, 0.35)
	s = Sculpt.new(133)
	# A plank walk down the middle.
	var z := -106.5
	while z > -159.5:
		if s.rng.randf() < 0.94:
			s.box(Vector3(3.0 + s.rng.randf_range(-0.3, 0.3), 0.07, 0.42), Vector3(s.rng.randf_range(-0.08, 0.08), 0.02, z), s.vary(Props.WOOD.darkened(0.25), 0.18), Vector3(0, s.rng.randf_range(-3, 3), 0))
		z -= 0.5
	for side: float in [-1.0, 1.0]:
		var x := side * 7.0
		# Three spade-cut terraces, each a run of blocks of turf.
		for level in 3:
			var y0 := level * 1.7
			var bx := x + side * level * 0.75
			Props.block_wall(s, Vector3(bx, y0, -106), Vector3(bx, y0, -160), 1.7, Vector3(-side, 0, 0), PEAT.lightened(0.03 + level * 0.03), 0.0)
			s.box(Vector3(0.8, 0.12, 54), Vector3(bx + side * 0.35, y0 + 1.7, -133), PEAT.lerp(MOSS, 0.25 + level * 0.25))
			s.quad(Vector3(bx + side * 0.1, y0, -106 if side < 0 else -160), Vector3(bx + side * 0.1, y0, -160 if side < 0 else -106), Vector3(bx + side * 0.1, y0 + 1.7, -160 if side < 0 else -106), Vector3(bx + side * 0.1, y0 + 1.7, -106 if side < 0 else -160), PEAT_WET)
		Props.cliff(s, Vector3(x + side * 2.2, 0, -106), Vector3(x + side * 2.2, 0, -160), 6.0, Vector3(-side, 0, 0), PEAT, MOSS.darkened(0.25), 0.6)
		for i in 9:
			var tz := -110.0 - i * 5.7
			if i % 2 == 0:
				Props.gnarled_tree(s, Vector3(x + side * 3.6, 5.6, tz), s.rng.randf_range(4.5, 7.0), BARK)
			s.begin(Vector3(x + side * 1.6, 5.4, tz - 2.0), 90)
			Props.hanging(s, Vector3.ZERO, 2.6, 7, 1.0, MOSS.darkened(0.1))
			s.end()
			# Roots poking out of the cut.
			s.tube([Vector3(x + side * 1.0, 3.6, tz + 1.0), Vector3(x - side * 0.5, 3.1, tz + 0.7), Vector3(x - side * 0.7, 2.2, tz + 1.0)], 0.13, 0.03, BARK, 5)
	# Bog bodies: half-dug figures in the wall, a gold torc at the neck.
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		s.begin(Vector3(side * 6.75, 1.0 + (i % 3) * 0.35, -112 - i * 8.2), -90.0 * side)
		var hide := Color(0.32, 0.2, 0.13)
		s.ball(Vector3(0.95, 0.75, 0.2), Vector3(0, 0, -0.02), PEAT_WET, 0.1, 1)
		s.ball(Vector3(0.38, 0.24, 0.18), Vector3(0.05, 0, 0.12), hide, 0.1, 1)
		s.ball(Vector3(0.15, 0.17, 0.15), Vector3(-0.5, 0.14, 0.16), hide.lightened(0.05), 0.05, 1)
		s.tube([Vector3(-0.2, 0.05, 0.2), Vector3(-0.35, -0.25, 0.32), Vector3(-0.1, -0.4, 0.42)], 0.07, 0.04, hide, 5)
		s.tube([Vector3(0.35, -0.05, 0.15), Vector3(0.75, 0.15, 0.3), Vector3(0.95, -0.25, 0.2)], 0.09, 0.05, hide, 5)
		var torc: Array = []
		for k in 9:
			var a := lerpf(-2.4, 2.4, k / 8.0)
			torc.append(Vector3(-0.33 + sin(a) * 0.05, 0.1 + sin(a) * 0.17, 0.2 + cos(a) * 0.13))
		s.tube(torc, 0.035, 0.035, Color(0.9, 0.68, 0.26), 4)
		s.end()
	# Turf stacks, spades, a barrow-load left behind, and lit braziers for the clear patches.
	for i in 7:
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := Vector3(side * 4.9, 0, -110.5 - i * 7.2)
		for y in 4:
			for k in 4 - y:
				s.box(Vector3(0.55, 0.26, 0.3), p + Vector3((k - (3 - y) * 0.5) * 0.58, 0.14 + y * 0.27, s.rng.randf_range(-0.05, 0.05)), s.vary(PEAT.lightened(0.1), 0.15), Vector3(0, s.rng.randf_range(-8, 8), 0))
		s.cyl(0.04, 0.04, 1.4, p + Vector3(1.0 * -side, 0, 0.6), Props.PALE_WOOD, 5, Vector3(0, 0, 12))
		s.box(Vector3(0.24, 0.4, 0.05), p + Vector3(1.0 * -side, 0.2, 0.6), Props.IRON, Vector3(0, 0, 12))
	for bz: float in [-120.0, -136.0, -152.0]:
		Props.brazier(s, Vector3(-5.4, 0, bz), 1.1, WISP, Color(0.9, 1.0, 0.85))
		Scenery.lamp(root, Vector3(-4.8, 2.2, bz), WISP, 2.2, 10.0)
		Scenery.embers(root, Vector3(-5.4, 1.6, bz), WISP)
	_way_through(-160, 48, 8, FAE)
	s.commit(root, 0.35)
	Scenery.mist(root, Vector3(0, 0.6, -133), Vector3(10, 0.5, 50), 12, Color(0.55, 0.65, 0.56, 0.12), Vector2(3, 6))
	Scenery.drips(root, Vector3(0, 6.0, -133), Vector3(12, 0.5, 50), 26)


## A clearing where the fog parts: a hawthorn in flower inside a ring of glowing mushrooms.
func _fairy_ring() -> void:
	var c := Vector3(0, 0, -179)
	s = Sculpt.new(143)
	s.floor_dark = 0.0
	s.ground(Rect2(-22, -198, 44, 38), 1.6, func(_x: float, _z: float) -> float: return 0.0, func(x: float, z: float) -> Color:
		var d := Vector2(x, z + 179.0).length()
		return Color(0.27, 0.34, 0.18).lerp(PEAT, smoothstep(12.0, 19.0, d + Scenery.blotch(x, z, 4.0) * 3.0)))
	s.commit(root, 0.0, 1.8, false)
	Scenery.grass(root, Rect2(-20, -198, 40, 38), 3.0, func(x: float, z: float) -> float: return 1.0 - smoothstep(12.0, 18.0, Vector2(x, z + 179.0).length()), Color(0.38, 0.46, 0.25), 145, 0.34)
	s = Sculpt.new(146)
	Props.gnarled_tree(s, c, 7.6, Color(0.36, 0.3, 0.27), Color(0.93, 0.86, 0.9), 1.25)
	# Ribbons and little lanterns tied on by travellers.
	for i in 9:
		var a := TAU * i / 9.0
		var p := c + Vector3(cos(a) * 1.9, 4.2 + (i % 3) * 0.5, sin(a) * 1.9)
		if i % 2 == 0:
			Props._lantern_body(s, p - Vector3(0, 0.5, 0), TRUE_WISP, 0.8)
		else:
			Props.hanging(s, p, 1.1, 2, 0.1, [Color(0.7, 0.25, 0.3), Color(0.25, 0.4, 0.65), Color(0.85, 0.7, 0.3)][i % 3])
	for i in 30:
		var a := TAU * i / 30.0 + s.rng.randf_range(-0.05, 0.05)
		var r := 9.0 + s.rng.randf_range(-0.35, 0.35)
		Props.mushroom(s, c + Vector3(cos(a) * r, 0, sin(a) * r), s.rng.randf_range(0.9, 2.1), [Color(0.72, 0.28, 0.24), Color(0.62, 0.42, 0.66), Color(0.75, 0.6, 0.4)][i % 3], FAE.lightened(0.3))
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var p := c + Vector3(cos(a) * 16.5, 0, sin(a) * 15.0)
		if absf(p.x) > 6.0:
			Scenery.block_round(root, 0.35, 3.0, p)
			Props.gnarled_tree(s, p, s.rng.randf_range(4.5, 6.0), Color(0.33, 0.28, 0.25), Color(0.82, 0.8, 0.86) if i % 2 == 0 else Color(0.42, 0.5, 0.28))
	for i in 5:
		var a := TAU * i / 5.0
		Props.rock(s, c + Vector3(cos(a) * 3.4, 0, sin(a) * 3.4), 0.5, STONE.lerp(MOSS, 0.3), 0.55)
	_bank(-22, -160, -198, 3.2)
	_bank(22, -160, -198, 3.2)
	_way_through(-198, 44, 9, TRUE_WISP)
	s.commit(root)
	Scenery.lamp(root, c + Vector3(0, 3.4, 2.6), Color(1.0, 0.85, 0.75), 2.2, 13.0, 0.0)
	# The fog parts here, and the sun finds the hawthorn.
	Scenery.shaft(root, c + Vector3(9, 17, -5), c + Vector3(-0.5, 0, 0.5), Color(1.0, 0.92, 0.68), 0.26, 4.6)
	Scenery.shaft(root, c + Vector3(3, 17, -12), c + Vector3(-7, 0, -6), Color(1.0, 0.92, 0.68), 0.18, 2.6)
	Scenery.lamp(root, c + Vector3(-7, 1.6, 6), FAE, 1.8, 9.0, 0.0)
	Scenery.lamp(root, c + Vector3(7, 1.6, -6), FAE, 1.8, 9.0, 0.0)
	Scenery.motes(root, c + Vector3(0, 6.2, 0), Vector3(13, 1.5, 13), 50, {"color": Color(0.96, 0.88, 0.92, 0.95), "end": Color(0.96, 0.88, 0.92, 0.9), "travel": Vector3(2.0, -6.2, 1.0), "wander": 0.7, "life": 9.0, "size": Vector2(0.07, 0.12), "hard": 0.6})
	Scenery.fireflies(root, c + Vector3(0, 1.5, 0), Vector3(26, 2.5, 26), 40, TRUE_WISP, Vector2(0.07, 0.14))


## The Peat King's burial pool, with offerings on its shore and a stone stair to the east.
func _burial_pool() -> void:
	var pool := Rect2(-15, -229, 24, 20)
	var stones: Array = [Rect2(10, -236, 12, 30), Rect2(-10, -244, 20, 10)]
	_peat(Rect2(-22, -244, 44, 46), stones, [pool], 151, 0.7)
	s = Sculpt.new(153)
	for r: Rect2 in stones:
		_stone_floor(r, 1.6, 0.96)
	s.commit(root, 0.5, 1.8, false)
	s = Sculpt.new(154)
	_pool_rim(pool)
	# The stair climbs east out of the bog, toward nothing.
	for i in 7:
		s.box(Vector3(1.0, 0.42 + i * 0.4, 9.0 - i * 0.5), Vector3(19.0 + i * 0.95, 0.2 + i * 0.2, -221), s.vary(STONE.lerp(MOSS, 0.12), 0.07))
	for z: float in [-207.0, -235.0]:
		Props.standing_stone(s, Vector3(18, 0, z), 5.2, 1.8, STONE, "ogham", TRUE_WISP, -90)
	# Offerings: gold, cauldrons, swords bent and driven into the peat.
	for i in 9:
		var a := deg_to_rad(110.0 + i * 20.0)
		var p := Vector3(-3 + cos(a) * 13.4, 0, -219 + sin(a) * 11.6)
		match i % 3:
			0:
				Props.sword(s, p + Vector3(0, 1.45, 0), 1.6, Vector3(180, i * 40.0, 8))
			1:
				s.lathe([Vector2(0.2, 0), Vector2(0.5, 0.2), Vector2(0.55, 0.5), Vector2(0.42, 0.62), Vector2(0.48, 0.7), Vector2(0.38, 0.66)], p, Props.BRONZE.darkened(0.2), 9)
				s.ball(Vector3(0.36, 0.16, 0.36), p + Vector3(0, 0.6, 0), Color(0.88, 0.66, 0.26), 0.15, 1)
			2:
				Props.shield(s, p + Vector3(0, 0.35, 0), 0.6, Props.BRONZE, Props.BRONZE.darkened(0.3), Vector3(-40, rad_to_deg(-a) + 90.0, 0))
	# The three ways he died: a noose, an axe, and the pool.
	var post := Vector3(-13.5, 0, -207)
	s.tube([post, post + Vector3(0, 4.6, 0), post + Vector3(1.8, 5.0, 0)], 0.2, 0.13, BARK, 6)
	s.tube([post + Vector3(1.6, 4.9, 0), post + Vector3(1.6, 3.6, 0)], 0.035, 0.035, Props.ROPE, 4)
	var loop: Array = []
	for i in 11:
		var a := TAU * i / 10.0 + PI * 0.5
		loop.append(post + Vector3(1.6 + cos(a) * 0.24, 3.3 + sin(a) * 0.3, 0))
	s.tube(loop, 0.035, 0.035, Props.ROPE, 4)
	s.cyl(0.5, 0.45, 0.6, Vector3(-15.5, 0, -205), Props.WOOD.darkened(0.2), 9)
	Props.axe(s, Vector3(-15.2, 0.55, -205), 1.3, Vector3(0, 30, 50))
	# Wicker figures watch from the bank.
	for i in 4:
		var p := Vector3(-19.4, 0, -210 - i * 8.0)
		for k in 6:
			var a := TAU * k / 6.0
			s.tube([p + Vector3(cos(a) * 0.6, 0, sin(a) * 0.6), p + Vector3(cos(a) * 0.45, 1.5, sin(a) * 0.45), p + Vector3(cos(a) * 0.12, 2.9, sin(a) * 0.12)], 0.05, 0.03, Props.ROPE.darkened(0.25), 4)
		s.ball(Vector3(0.36, 0.42, 0.36), p + Vector3(0, 3.1, 0), Props.ROPE.darkened(0.15), 0.12, 1)
		s.tube([p + Vector3(0, 2.0, -1.3), p + Vector3(0, 2.3, 0), p + Vector3(0, 2.0, 1.3)], 0.06, 0.06, Props.ROPE.darkened(0.25), 4)
		for side: float in [-1.0, 1.0]:
			s.tube([p + Vector3(0, 3.4, side * 0.2), p + Vector3(0, 4.0, side * 0.5), p + Vector3(0, 4.4, side * 0.35)], 0.05, 0.02, Props.BONE, 4)
	_bank(-22, -198, -244, 3.4)
	_bank(22.6, -198, -214, 3.4)
	_bank(22.6, -228, -244, 3.4)
	# The mound: a kerb of carved stones and a low doorway under a turf hill.
	_mound_front(-244, 44, 7)
	s.commit(root, 0.35)
	Scenery.lamp(root, Vector3(16, 3.4, -207), TRUE_WISP, 2.0, 11.0, 0.0)
	Scenery.lamp(root, Vector3(16, 3.4, -235), TRUE_WISP, 2.0, 11.0, 0.0)
	Scenery.lamp(root, Vector3(-3, 1.2, -219), WISP, 1.6, 12.0, 0.0)
	Scenery.fireflies(root, Vector3(-3, 1.2, -219), Vector3(26, 1.6, 22), 22, WISP, Vector2(0.1, 0.24), true)
	Scenery.mist(root, Vector3(-3, 0.5, -219), Vector3(28, 0.4, 24), 12, Color(0.55, 0.7, 0.55, 0.12), Vector2(3, 7))


func _mound_front(z: float, width: float, gap: float) -> void:
	for side: float in [-1.0, 1.0]:
		var n := 6
		for i in n:
			var x := side * (gap * 0.5 + 1.5 + i * (width - gap) * 0.5 / n)
			s.box(Vector3(2.8, 1.7, 0.9), Vector3(x, 0.85, z + 1.2), s.vary(STONE, 0.08), Vector3(-5, s.rng.randf_range(-4, 4), 0), Vector2(0.93, 0.85))
			if i % 2 == 0:
				s.layer = Sculpt.Layer.GLOW
				s.begin(Vector3(x, 0.9, z + 1.72), 0.0, 1.0, Vector2(-5, 0))
				_triskele(Vector3.ZERO, 0.58, WISP.darkened(0.2))
				s.end()
				s.layer = Sculpt.Layer.SOLID
		s.begin(Vector3(0, 1.5, z + 0.7))
		# Thin over the doorway, so it doesn't hang into the hall; a deep hill further out.
		for span: Vector3 in [Vector3(gap * 0.5, 8.5, 1.0), Vector3(8.0, width * 0.5, 5.5)]:
			Props.cliff(s, Vector3(minf(side * span.x, side * span.y), 0, 0), Vector3(maxf(side * span.x, side * span.y), 0, 0), 4.2, Vector3(0, 0, 1), MOSS.darkened(0.36), MOSS.darkened(0.28), 1.0 if span.z < 2.0 else 3.0, span.z)
		s.end()
	s.begin(Vector3(0, 0, z))
	Props.gateway(s, Vector3.ZERO, gap - 0.4, 3.9, STONE, FAE, 2.2)
	s.end()


## Inside the hill: a passage whose arches shrink, so it looks longer than it is.
func _halls() -> void:
	s = Sculpt.new(163)
	s.floor_dark = 0.0
	s.box(Vector3(13, 0.02, 50), Vector3(0, 0.0, -269), PEAT_WET)
	Props.flagstones(s, Rect2(-6.5, -294, 13, 50), 0.05, STONE.lerp(FAE, 0.12))
	s.commit(root, 0.7, 1.8, false)
	s = Sculpt.new(164)
	var wall := Color(0.4, 0.41, 0.44)
	for side: float in [-1.0, 1.0]:
		Props.block_wall(s, Vector3(side * 6.6, 0, -244), Vector3(side * 6.6, 0, -294), 5.6, Vector3(-side, 0, 0), wall, 0.2)
		s.quad(Vector3(side * 6.7, 0, -244 if side < 0 else -294), Vector3(side * 6.7, 0, -294 if side < 0 else -244), Vector3(side * 6.7, 5.6, -294 if side < 0 else -244), Vector3(side * 6.7, 5.6, -244 if side < 0 else -294), wall.darkened(0.55))
		s.begin(Vector3(0, 5.2, 0))
		Props.cliff(s, Vector3(side * 6.9, 0, -249), Vector3(side * 6.9, 0, -294), 3.0, Vector3(-side, 0, 0), PEAT, MOSS.darkened(0.2), -1.4)
		s.end()
	# Arches: wide at the door, narrow at the far end.
	for i in 9:
		var z := -248.0 - i * 5.2
		var k := 1.0 - i * 0.045
		for side: float in [-1.0, 1.0]:
			s.box(Vector3(0.8, 5.0 * k, 0.9), Vector3(side * 6.1 * k, 2.5 * k, z), s.vary(wall.lightened(0.1), 0.06), Vector3(0, 0, side * 5.0), Vector2(0.85, 0.9))
		for j in 7:
			var a0 := PI * j / 7.0
			var a1 := PI * (j + 1) / 7.0
			var p0 := Vector3(cos(a0) * 5.8 * k, 4.8 * k + sin(a0) * 2.2 * k, z)
			var p1 := Vector3(cos(a1) * 5.8 * k, 4.8 * k + sin(a1) * 2.2 * k, z)
			var d := p1 - p0
			s.box(Vector3(d.length() + 0.1, 0.6, 0.8), (p0 + p1) * 0.5, s.vary(wall.lightened(0.1), 0.08), Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))))
		# Roots and pale lanterns hang between them.
		var swing := -1.0 if i % 2 == 0 else 1.0
		s.tube([Vector3(swing * 3.0, 7.6, z - 2.0), Vector3(swing * 2.6, 5.8, z - 2.2), Vector3(swing * 3.2, 4.4, z - 2.0)], 0.2, 0.04, BARK, 5)
		s.tube([Vector3(-swing * 2.6, 7.4, z - 2.4), Vector3(-swing * 2.6, 4.5, z - 2.4)], 0.015, 0.015, Props.ROPE, 3)
		Props._lantern_body(s, Vector3(-swing * 2.6, 4.1, z - 2.4), FAE, 1.3)
	# Carved spirals on the walls, and tall mirrors that show nothing.
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		s.begin(Vector3(side * 6.36, 2.3, -250.6 - i * 5.2), -90.0 * side)
		s.layer = Sculpt.Layer.GLOW
		if i % 4 < 2:
			_triskele(Vector3(0, 0, 0.02), 1.25, FAE, 0.1)
		else:
			s.cutout(PackedVector2Array([Vector2(-0.7, -1.9), Vector2(0.7, -1.9), Vector2(0.75, 0.7), Vector2(0.4, 1.4), Vector2(0, 1.65), Vector2(-0.4, 1.4), Vector2(-0.75, 0.7)]), 0.06, Color(0.36, 0.4, 0.56))
			s.layer = Sculpt.Layer.SOLID
			for k: float in [-0.85, 0.85]:
				s.box(Vector3(0.18, 2.9, 0.26), Vector3(k, -0.5, 0.02), Props.BRONZE)
			s.box(Vector3(1.2, 0.2, 0.28), Vector3(-0.42, 1.35, 0.02), Props.BRONZE, Vector3(0, 0, 42))
			s.box(Vector3(1.2, 0.2, 0.28), Vector3(0.42, 1.35, 0.02), Props.BRONZE, Vector3(0, 0, -42))
		s.layer = Sculpt.Layer.SOLID
		s.end()
	s.commit(root, 0.3, 1.3)
	for z: float in [-252.6, -268.2, -283.8]:
		Scenery.lamp(root, Vector3(0, 3.8, z), FAE, 2.4, 11.0, 0.0)
	Scenery.fireflies(root, Vector3(0, 1.8, -269), Vector3(10, 3, 46), 30, FAE, Vector2(0.06, 0.14))
	Scenery.mist(root, Vector3(0, 0.5, -269), Vector3(9, 0.4, 46), 9, Color(0.62, 0.58, 0.8, 0.1), Vector2(3, 6))


## The queen's court: a round hall held up by roots, under a tree that grows downward.
func _court() -> void:
	var c := Vector3(0, 0, -321)
	s = Sculpt.new(173)
	s.floor_dark = 0.0
	s.box(Vector3(52, 0.02, 54), Vector3(0, 0.0, -321), PEAT_WET)
	var floor_color := Color(0.42, 0.42, 0.48)
	Props.flagstones(s, Rect2(-26, -348, 52, 54), 0.03, floor_color.darkened(0.12), func(x: float, z: float) -> bool: return Vector2(x, z + 321.0).length() > 20.6)
	var ring := 0
	var r := 1.0
	while r < 20.0:
		var n := maxi(9, roundi(r * TAU / 2.2))
		for i in n:
			var a0 := TAU * (i + 0.5 * (ring % 2)) / n + 0.03 / r
			var a1 := TAU * (i + 1 + 0.5 * (ring % 2)) / n - 0.03 / r
			var y := s.rng.randf_range(0.03, 0.045)
			var up := Vector3(0, y, 0)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			s.quad(c + d0 * (r + 1.86) + up, c + d0 * (r + 0.04) + up, c + d1 * (r + 0.04) + up, c + d1 * (r + 1.86) + up, s.vary(floor_color.lightened(0.08) if ring % 3 == 0 else floor_color, 0.08))
		r += 1.9
		ring += 1
	s.commit(root, 0.6, 1.8, false)
	s = Sculpt.new(174)
	var wall := Color(0.37, 0.38, 0.43)
	for side: float in [-1.0, 1.0]:
		Props.block_wall(s, Vector3(side * 25.8, 0, -294), Vector3(side * 25.8, 0, -348), 8.0, Vector3(-side, 0, 0), wall, 0.5)
		s.quad(Vector3(side * 25.95, 0, -294 if side < 0 else -348), Vector3(side * 25.95, 0, -348 if side < 0 else -294), Vector3(side * 25.95, 8, -348 if side < 0 else -294), Vector3(side * 25.95, 8, -294 if side < 0 else -348), wall.darkened(0.55))
		s.begin(Vector3(0, 7.5, 0))
		Props.cliff(s, Vector3(side * 26, 0, -294), Vector3(side * 26, 0, -348), 6.0, Vector3(-side, 0, 0), PEAT, MOSS.darkened(0.2), 1.0)
		s.end()
	s.box(Vector3(52, 8, 0.6), Vector3(0, 4, -348.4), wall.darkened(0.55))
	Props.block_wall(s, Vector3(-26, 0, -348), Vector3(26, 0, -348), 8.0, Vector3(0, 0, 1), wall, 0.5)
	s.begin(Vector3(0, 7.5, 0))
	Props.cliff(s, Vector3(-26, 0, -348.2), Vector3(26, 0, -348.2), 6.0, Vector3(0, 0, 1), PEAT, MOSS.darkened(0.2), 1.0)
	s.end()
	for f: float in [-1.0, 1.0]:
		Props.block_wall(s, Vector3(minf(f * 3.5, f * 26), 0, -294.6), Vector3(maxf(f * 3.5, f * 26), 0, -294.6), 8.0, Vector3(0, 0, -1), wall, 0.5)
		s.box(Vector3(22.5, 8, 0.6), Vector3(f * 14.75, 4, -294), wall.darkened(0.55))
	Props.gateway(s, Vector3(0, 0, -294), 6.6, 4.4, STONE, FAE, 1.8)
	# Root pillars twist up the walls and lean in over the hall.
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		if d.z > 0.9:
			continue
		var side := Vector3(-d.z, 0, d.x)
		Scenery.block_round(root, 1.3, 6.0, c + d * 23.2)
		for k in 3:
			var o := side * (k - 1) * 0.7
			s.tube([c + d * 23.6 + o * 1.7, c + d * 23.0 + o + Vector3(0, 2.5, 0), c + d * 23.4 - o * 0.7 + Vector3(0, 5.5, 0), c + d * 21.6 - o * 1.5 + Vector3(0, 9.0, 0), c + d * 17.0 + o * 2.5 + Vector3(0, 12.0, 0)], 0.5, 0.12, BARK.lightened(0.06), 6)
		s.tube([c + d * 21.0 + Vector3(0, 9.4, 0), c + d * 21.0 + Vector3(0, 6.2 + (i % 3) * 0.6, 0)], 0.02, 0.02, Props.ROPE, 3)
		Props._lantern_body(s, c + d * 21.0 + Vector3(0, 5.6 + (i % 3) * 0.6, 0), Props.LANTERN, 1.9)
	# The throne: antlers and hawthorn on a mossy step, stolen names glowing behind it.
	var t := Vector3(0, 0, -343.5)
	s.box(Vector3(9, 0.35, 5.6), t + Vector3(0, 0.17, 0.4), STONE.lerp(MOSS, 0.2), Vector3.ZERO, Vector2(0.94, 0.9))
	s.box(Vector3(6, 0.35, 4), t + Vector3(0, 0.5, 0), STONE, Vector3.ZERO, Vector2(0.94, 0.9))
	s.box(Vector3(2.0, 0.9, 1.6), t + Vector3(0, 1.1, 0), BARK.lightened(0.08), Vector3.ZERO, Vector2(1.05, 1.0))
	s.box(Vector3(2.2, 3.4, 0.4), t + Vector3(0, 2.8, -0.9), BARK.lightened(0.05), Vector3(-6, 0, 0), Vector2(0.6, 0.8))
	for side: float in [-1.0, 1.0]:
		s.tube([t + Vector3(side * 0.9, 1.0, 0.8), t + Vector3(side * 1.25, 1.9, 0.5), t + Vector3(side * 1.1, 2.2, -0.7)], 0.16, 0.12, BARK.lightened(0.08), 5)
		var antler: Array = [t + Vector3(side * 0.5, 4.2, -1.0), t + Vector3(side * 1.6, 5.0, -1.0), t + Vector3(side * 2.4, 6.4, -0.9), t + Vector3(side * 2.2, 7.8, -0.9)]
		s.tube(antler, 0.17, 0.05, Props.BONE, 6)
		for k in 4:
			var from: Vector3 = (antler[1] as Vector3).lerp(antler[3], k / 3.5)
			s.tube([from, from + Vector3(side * (0.7 - k * 0.12), 0.45, 0.15), from + Vector3(side * (0.9 - k * 0.15), 1.1, 0.2)], 0.09, 0.02, Props.BONE, 5)
		Scenery.block_round(root, 0.4, 3.0, t + Vector3(side * 7.0, 0, -1.2))
		Props.gnarled_tree(s, t + Vector3(side * 7.0, 0, -1.2), 7.0, Color(0.34, 0.29, 0.28), Color(0.9, 0.82, 0.9), 1.1)
		Props.candles(s, t + Vector3(side * 3.4, 0.35, 2.0), 7, FAE.lightened(0.3))
		for k in 4:
			Props.standing_stone(s, Vector3(side * (11.5 + k * 3.2), 0, -345.6 + k * 0.6), 4.8 - k * 0.5, 1.5, STONE, "ogham", TRUE_WISP, -side * (10.0 + k * 8.0))
	s.layer = Sculpt.Layer.GLOW
	_triskele(t + Vector3(0, 5.2, -4.0), 2.0, FAE, 0.13)
	s.layer = Sculpt.Layer.SOLID
	# Mushrooms and flowers have taken over the edges.
	for i in 46:
		var a := s.rng.randf() * TAU
		var p := c + Vector3(cos(a) * s.rng.randf_range(21.4, 24.6), 0, sin(a) * s.rng.randf_range(21.4, 25.0))
		if absf(p.x) < 5.0:
			continue
		Props.mushroom(s, p, s.rng.randf_range(0.7, 2.4), [Color(0.5, 0.36, 0.62), Color(0.32, 0.44, 0.58), Color(0.62, 0.5, 0.66)][i % 3], FAE.lightened(0.35))
	s.commit(root, 0.3)
	Scenery.lamp(root, t + Vector3(0, 4.0, 3.2), FAE, 3.0, 13.0, 0.0)
	Scenery.shaft(root, t + Vector3(0, 17, 3), t + Vector3(0, 0.4, 0.6), Color(0.86, 0.78, 1.0), 0.34, 3.0)
	for x: float in [-13.0, 13.0]:
		Scenery.shaft(root, c + Vector3(x * 1.2, 16, -4), c + Vector3(x, 0, 2), FAE, 0.16, 3.0)
	for p: Array in [[Vector3(-17, 4.6, -308), Props.LANTERN], [Vector3(17, 4.6, -308), Props.LANTERN], [Vector3(-17, 4.6, -334), Props.LANTERN], [Vector3(17, 4.6, -334), Props.LANTERN]]:
		Scenery.lamp(root, p[0], p[1], 9.0, 19.0, 0.0)
	Scenery.motes(root, c + Vector3(0, 11, 0), Vector3(36, 1.5, 40), 70, {"color": Color(0.93, 0.86, 0.96, 0.9), "end": Color(0.93, 0.86, 0.96, 0.8), "travel": Vector3(1.5, -11.0, 1.0), "wander": 0.9, "life": 13.0, "size": Vector2(0.07, 0.13), "hard": 0.6})
	Scenery.fireflies(root, c + Vector3(0, 2.4, 0), Vector3(40, 4, 42), 50, TRUE_WISP, Vector2(0.06, 0.13))
