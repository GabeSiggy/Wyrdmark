class_name RunewickScenery
extends RefCounted
## Everything you look at in Hawmoor: ground, streets, houses, harbour and the land around it.
## runewick.gd owns the layout, the collision and everything you can use (environment-art spec E10).

const GRASS := Color(0.36, 0.43, 0.23)
const DIRT := Color(0.42, 0.34, 0.25)
const COBBLE := Color(0.49, 0.47, 0.46)
const QUAY := Color(0.45, 0.45, 0.48)
const SAIL := Color(0.34, 0.24, 0.17)

## Streets as x,z rectangles; the layout matches the boxes in runewick.gd.
const STREETS: Array[Rect2] = [
	Rect2(-11, -11, 22, 22), Rect2(-3, -28, 6, 18), Rect2(9, -2.5, 16, 5), Rect2(-45, -2.5, 36, 5),
	Rect2(-3, 10, 6, 10), Rect2(4, -16, 18, 6)]
## Fairy hills in the woods behind the town: where, how wide, and the light in the door.
const HILLS: Array = [[Vector3(-33, 6, -66), 14.0, Color(0.45, 1.0, 0.62)], [Vector3(35, 7, -70), 15.0, Color(0.72, 0.45, 1.0)], [Vector3(3, 10, -92), 15.0, Color(0.4, 0.8, 1.0)]]
## The Crossings: the paved place in front of the dungeon entrances, and where each one stands.
const CROSSINGS := Rect2(-13, -28.5, 19, 8.5)
const Roads = preload("res://scripts/scenery/hawmoor_roads.gd")
const BELL := Roads.BELL
const FERRY := Vector3(11.2, 0, -29.2)
const MOOR := Vector3(-9.2, 0, -28.6)
const MOOR_STONES: Array[Vector3] = [Vector3(-13.4, 0, -25.6), Vector3(-13.0, 0, -29.6), Vector3(-10.6, 0, -32.6), Vector3(-7.0, 0, -32.8), Vector3(-5.6, 0, -29.8)]
## The wicker giant stands outside the yard's fence (hollow-courts spec, Hawmoor).
const GIANT := Vector3(-37.6, 0, -24.0)
const DUMMY_YARD := Rect2(-35, -25, 18, 14)
const TOWN := Rect2(-45, -38, 90, 58)

var root: Node3D
var s: Sculpt


func build(level: Node3D, houses: Array) -> void:
	root = Node3D.new()
	root.name = "Scenery"
	level.add_child(root)
	Scenery.stage(root, Scenery.mood("runewick"))
	_land()
	Roads.ground(root)
	_streets()
	_square()
	_houses(houses)
	_crossings()
	_market()
	_workshop()
	_dummy_yard()
	_harbour()
	_edges()
	_far_away()
	_lights()


static func near_street(x: float, z: float) -> float:
	var best := 100.0
	if z < -32 and absf(x-FERRY.x)<5:
		return 0.0
	if x > 1 and x < 13 and z < -14 and z > -24:
		var t:=sqrt(clampf((-z-16)/6.6,0,1))
		best = maxf(0,absf(x-2-9.2*sin(t*PI*.5))-1.3)
	for r in STREETS:
		best = minf(best, _outside(r, x, z))
	best = minf(best, _outside(DUMMY_YARD, x, z))
	best = minf(best, _outside(CROSSINGS, x, z))
	best = minf(best, _outside(Rect2(-5, -36, 10, 9), x, z))
	best = minf(best, _pond_edge(x, z) * 0.6)
	return best


static var _pond: Rect2 = GateSizes.of(&"wispmire").way_in

## How far a spot is from the ferry's pond. Below zero is in the water.
static func _pond_edge(x: float, z: float) -> float:
	var middle := _pond.get_center()
	var p := Vector2((x - FERRY.x - middle.x) / (_pond.size.x * 0.5), (z - FERRY.z - middle.y) / (_pond.size.y * 0.5))
	return (p.length() - 1.0) * 5.5


## Hawmoor's ground is flat, except for the pond.
static func town_height(x: float, z: float) -> float:
	if z < -30 and absf(x-FERRY.x)<5:
		return minf(-smoothstep(-30,-34,z)*smoothstep(5,3,absf(x-FERRY.x)), -1.1*smoothstep(0.4,-1.8,_pond_edge(x,z)))
	return -1.1 * smoothstep(0.4, -1.8, _pond_edge(x, z))


static func _outside(r: Rect2, x: float, z: float) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


static func land_height(x: float, z: float) -> float:
	# The shore: land beside the town runs down into the sea south of z = 26.
	var h := Scenery.hill(x, z, Rect2(-46, -40, 92, 90), 17.0, 70.0, 0.5)
	if absf(x) > 45.0:
		var shore := smoothstep(20.0 + (absf(x) - 45.0) * 0.5, 44.0 + (absf(x) - 45.0) * 0.55, z)
		h = lerpf(h, -3.5, shore)
	if x < -44 and z > -59:
		h = lerpf(h, -.65, smoothstep(-166,-151,x)*smoothstep(-59,-40,z)*smoothstep(40,20,z))
	if z < -35:
		h = lerpf(h,-1.2,smoothstep(-93,-74,z)*smoothstep(8+(-z-38)*.35,3,absf(x-FERRY.x)))
	return h


func _ground_color(x: float, z: float) -> Color:
	var d := near_street(x, z)
	var c := GRASS.lerp(GRASS.darkened(0.25), Scenery.blotch(x, z, 5.0))
	c = c.lerp(DIRT, clampf(1.0 - d / 2.4, 0.0, 1.0) * 0.9)
	return c


func _land() -> void:
	s = Sculpt.new(11)
	s.floor_dark = 0.0
	# The town's floor is flat (it matches the collision); hills start outside the wall.
	s.ground(TOWN, 1.5, town_height, _ground_color)
	s.commit(root)
	s = Sculpt.new(12)
	s.floor_dark = 0.0
	s.ground(Rect2(-165, -148, 330, 220), 5.5, land_height,
		func(x: float, z: float) -> Color:
			var h := land_height(x, z)
			var c := GRASS.darkened(0.12).lerp(Color(0.34, 0.33, 0.28), Scenery.blotch(x, z, 17.0) * 0.7)
			return Color(0.5, 0.45, 0.36) if h < -0.4 else c, Rect2(-45, -38, 90, 110))
	s.commit(root, 0.0, 1.8, false)
	Scenery.grass(root, TOWN, 1.7, func(x: float, z: float) -> float:
		if x > -40.4 and x < -31.6 and z < -29.0 and z > -37.0:
			return 0.0
		return clampf((near_street(x, z) - 0.5) / 2.5, 0.0, 1.0) * (0.35 + 0.65 * Scenery.blotch(x, z, 4.0)), Color(0.42, 0.5, 0.25), 21)
	# Flowers in the thick grass.
	s = Sculpt.new(13)
	s.layer = Sculpt.Layer.SWAY
	for i in 260:
		var x := s.rng.randf_range(-43, 43)
		var z := s.rng.randf_range(-36, 18)
		if near_street(x, z) < 2.0:
			continue
		var c: Color = [Color(0.86, 0.8, 0.9), Color(0.8, 0.62, 0.22), Color(0.55, 0.42, 0.75)][s.rng.randi_range(0, 2)]
		s.sway(0.5, 0.0, 0.5)
		s.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.05), Vector2(0.0, 0.06)], Vector3(x, s.rng.randf_range(0.25, 0.45), z), c, 5)
	Scenery.extra(s.commit(root, 0.0, 1.8, false))


func _streets() -> void:
	s = Sculpt.new(14)
	s.floor_dark = 0.0
	for i in STREETS.size():
		var r := STREETS[i]
		Props.cobbles(s, r, 0.03, COBBLE if i == 0 else COBBLE.lerp(DIRT, 0.12), func(x: float, z: float) -> bool:
			for k in i:
				if STREETS[k].has_point(Vector2(x, z)):
					return false
			if i == 0 and Vector2(x, z).length() < 4.5:
				return false
			var edge := minf(minf(x - r.position.x, r.end.x - x), minf(z - r.position.y, r.end.y - z))
			return edge > 0.75 or s.rng.randf() < 0.55)
	# The quay: big squared slabs, with a kerb along the water.
	s.commit(root, 0.25, 1.8, false)
	s = Sculpt.new(27)
	s.floor_dark = 0.0
	s.box(Vector3(90, 0.4, 5.9), Vector3(0, -0.2, 22.9), QUAY.darkened(0.45))
	Props.flagstones(s, Rect2(-45, 19.9, 90, 5.5), 0.05, QUAY)
	s.floor_dark = 0.35
	s.floor_y = -1.2
	for i in 45:
		s.box(Vector3(1.96, 0.5, 0.75), Vector3(-44 + i * 2.0, -0.13, 25.7), QUAY.lightened(0.04), Vector3(0, s.rng.randf_range(-0.8, 0.8), 0))
	Props.block_wall(s, Vector3(-45, -2.2, 26.0), Vector3(45, -2.2, 26.0), 2.0, Vector3(0, 0, 1), QUAY.darkened(0.3), 0.0)
	s.commit(root, 0.5, 1.8, false)


## The Oathtree, its paved ring, benches, the well and the oath posts.
func _square() -> void:
	s = Sculpt.new(15)
	# A ring of carved flagstones around the tree.
	for ring in 2:
		var r0 := 2.3 + ring * 1.15
		var n := 16 + ring * 6
		for i in n:
			var a0 := TAU * i / n + 0.02
			var a1 := TAU * (i + 1) / n - 0.02
			var c := s.vary(Props.STONE.darkened(0.12 * ring), 0.08)
			var p := [Vector3(cos(a0), 0, sin(a0)), Vector3(cos(a1), 0, sin(a1))]
			var up := Vector3(0, 0.11 - ring * 0.03, 0)
			s.quad(p[0] * (r0 + 1.1) + up, p[0] * r0 + up, p[1] * r0 + up, p[1] * (r0 + 1.1) + up, c)
			s.quad(p[1] * (r0 + 1.1), p[0] * (r0 + 1.1), p[0] * (r0 + 1.1) + up, p[1] * (r0 + 1.1) + up, c.darkened(0.2))
	s.layer = Sculpt.Layer.GLOW
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var pen := s.pen
		s.pen = Transform3D(Basis(Vector3.UP, -a - PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(cos(a) * 4.45, 0.1, sin(a) * 4.45))
		VowMarks.mark(s, i, Vector3.ZERO, 0.6, Props.LANTERN)
		s.pen = pen
	s.layer = Sculpt.Layer.SOLID
	CourtProps.oathtree(s, Vector3.ZERO)
	for p: Vector3 in [Vector3(-6, 0, 6), Vector3(6, 0, -6), Vector3(-6, 0, -6)]:
		Props.bench(s, p, 0)
	Props.signpost(s, Vector3(4, 0, 7), [90.0, 0.0, 180.0, 140.0, 48.0])
	Props.well(s, Vector3(8.4, 0, 8.4))
	Scenery.block_round(root, 1.3, 1.0, Vector3(8.4, 0, 8.4))
	# Offerings left at the tree.
	Props.candles(s, Vector3(1.5, 0.1, 2.7), 5)
	Props.candles(s, Vector3(-1.7, 0.1, 2.6), 4)
	Props.basket(s, Vector3(2.3, 0.08, 2.5), Color(0.7, 0.25, 0.18), 0.7)
	for p: Array in [[Vector3(-10, 0, 10.6), 0, 20.0], [Vector3(10, 0, 10.6), 6, -20.0], [Vector3(-10, 0, -10.6), 1, 20.0], [Vector3(10, 0, -10.6), 11, -20.0]]:
		CourtProps.oath_post(s, p[0], p[2], 4.2, p[1])
	s.commit(root)
	# Petals drift down from the tree, and its hollow glows.
	Scenery.motes(root, Vector3(0, 8.0, 0), Vector3(16, 5.0, 16), 40, {"color": CourtProps.BLOSSOM, "end": CourtProps.BLOSSOM, "travel": Vector3(2.0, -7.5, 1.4), "wander": 0.8, "life": 9.0, "size": Vector2(0.05, 0.1), "hard": 0.75, "far": 60.0})
	Scenery.lamp(root, Vector3(0, 2.2, 3.4), Props.LANTERN, 3.4, 12.0)


func _houses(houses: Array) -> void:
	s = Sculpt.new(16)
	for i in houses.size():
		var at: Vector3 = houses[i][0]
		var turn: float = houses[i][1]
		CourtProps.round_house(s, at, turn)
		# Each house gets its own clutter by the door and smoke from the roof.
		s.begin(at, turn)
		Props.woodpile(s, Vector3(-3.6, 0, 3.2), 0, 4, 3)
		Props.barrel(s, Vector3(3.6, 0, 3.1))
		if i % 2 == 0:
			Props.sack(s, Vector3(2.8, 0, 3.0))
			Props.crate(s, Vector3(4.3, 0, 3.4), 0.7, 20)
		else:
			Props.basket(s, Vector3(2.8, 0, 3.1), Color(0.55, 0.6, 0.62))
			Props.bench(s, Vector3(0.9, 0, 3.2), 0, 1.5)
		s.end()
		Scenery.smoke(root, at + (CourtProps.ROOMS[0][0] as Vector3).rotated(Vector3.UP, deg_to_rad(turn)) + Vector3(0, 7.4, 0))
	s.commit(root)


## The paved place in front of the entrances. DungeonGate draws the bell and the ferry themselves.
func _crossings() -> void:
	s = Sculpt.new(17)
	s.floor_dark = 0.2
	Props.flagstones(s, CROSSINGS, 0.1, Color(0.42, 0.44, 0.42), func(x: float, z: float) -> bool:
		if _pond_edge(x, z) < 0.8:
			return false
		return _outside(CROSSINGS.grow(-1.2), x, z) < 0.1 or s.rng.randf() < 0.5)
	for i in MOOR_STONES.size():
		var at := MOOR_STONES[i]
		var turn := rad_to_deg(atan2(MOOR.x - at.x, MOOR.z + 6.0 - at.z))
		Props.standing_stone(s, at, 3.4 + (i % 2) * 0.9, 1.2, Props.STONE, "ogham" if i % 2 == 0 else "vows", Color(0.45, 0.95, 0.75), turn, Vector2(s.rng.randf_range(-3, 3), s.rng.randf_range(-3, 3)))
	for x: float in [-3.9, 4.4]:
		Props.brazier(s, Vector3(x, 0, -21.6))
		Scenery.block_round(root, 0.45, 1.6, Vector3(x, 0, -21.6))
	s.commit(root)
	for x: float in [-3.9, 4.4]:
		Scenery.embers(root, Vector3(x, 1.5, -21.6))
		Scenery.lamp(root, Vector3(x, 2.0, -21.6), Props.FIRE, 1.9, 7.8)


func _market() -> void:
	s = Sculpt.new(18)
	Props.crate(s, Vector3(24.5, 0, -5), 1.0, 8)
	Props.crate(s, Vector3(24.6, 1.0, -5.05), 0.7, 30)
	Props.crate(s, Vector3(12, 0, -5.5), 1.0, -12)
	Props.crate(s, Vector3(25, 0, 4), 1.0, 25)
	Props.barrel(s, Vector3(11, 0, 4))
	Props.barrel(s, Vector3(12.2, 0, 4.4))
	for p: Array in [[Vector3(13.2, 0, 4.3), Color(0.72, 0.28, 0.18)], [Vector3(23.8, 0, 4.4), Color(0.56, 0.62, 0.3)], [Vector3(18, 0, -5.3), Color(0.6, 0.63, 0.66)], [Vector3(17.1, 0, -5.5), Color(0.8, 0.66, 0.3)]]:
		Props.basket(s, p[0], p[1], 1.1)
	for i in 4:
		Props.sack(s, Vector3(19.0 + i * 0.6, 0, 4.4 + (i % 2) * 0.4), 1.0)
	Props.cart(s, Vector3(27.5, 0, 1.4), 100)
	Scenery.block(root, Vector3(3.0, 1.4, 2.0), Vector3(27.5, 0.7, 1.4))
	# Lantern lines across the row, hung on tall posts.
	var posts: Array[Vector3] = [Vector3(10.6, 0, 3.4), Vector3(13.4, 0, -6.6), Vector3(18, 0, 4.0), Vector3(22.6, 0, -6.4), Vector3(26, 0, 3.6)]
	for p in posts:
		s.cyl(0.11, 0.07, 4.6, p, Props.DARK_WOOD, 6)
	for i in posts.size() - 1:
		Props.lantern_string(s, posts[i] + Vector3(0, 4.5, 0), posts[i + 1] + Vector3(0, 4.5, 0), 5, 0.55, [Props.LANTERN, Color(1.0, 0.5, 0.25), Props.LANTERN])
	s.commit(root)
	Scenery.lamp(root, Vector3(18, 3.6, -1.2), Props.LANTERN, 2.4, 13.0)


## The Enchanter's Workshop: an open shed with a forge, tools and half-carved stones.
func _workshop() -> void:
	s = Sculpt.new(19)
	var c := Vector3(-18, 0, -5)
	s.begin(c)
	for i in 18:
		s.box(Vector3(0.42, 3.7, 0.16), Vector3(-3.8 + i * 0.447, 1.85, -1.8), s.vary(Props.WOOD, 0.16))
	for x: float in [-3.8, 3.8]:
		for i in 7:
			s.box(Vector3(0.16, 3.2, 0.42), Vector3(x, 1.6, -1.6 + i * 0.5), s.vary(Props.WOOD, 0.16))
		s.cyl(0.2, 0.17, 3.9, Vector3(x, 0, 1.9), Props.DARK_WOOD, 7)
		s.tube([Vector3(x * 1.12, -0.1, 2.5), Vector3(x * 0.98, 1.2, 2.0), Vector3(x * 1.03, 2.6, 2.05), Vector3(x * 0.8, 3.8, 2.1)], 0.18, 0.08, CourtProps.ROOT, 6)
		CourtProps.antler(s, Vector3(x, 3.95, 2.1), signf(x), 0.8)
	s.box(Vector3(8.4, 0.3, 0.3), Vector3(0, 3.75, 1.9), Props.DARK_WOOD)
	Props.gable_roof(s, Vector3(0, 3.7, 0.05), Vector3(9.4, 2.9, 5.6), CourtProps.THATCH, false)
	Props.flagstones(s, Rect2(-3.7, -1.7, 7.4, 4.2), 0.06, Props.STONE.darkened(0.15))
	# Forge in the corner.
	s.box(Vector3(1.5, 0.95, 1.2), Vector3(-2.8, 0.47, -0.95), Props.STONE.darkened(0.25))
	s.box(Vector3(1.2, 2.4, 0.7), Vector3(-2.8, 2.1, -1.35), Props.STONE.darkened(0.3), Vector3.ZERO, Vector2(0.55, 0.7))
	Props.flame(s, Vector3(-2.8, 0.95, -0.7), 0.7)
	# Tools on the back wall.
	for i in 6:
		var x := -1.2 + i * 0.55
		s.cyl(0.03, 0.03, 0.7, Vector3(x, 1.7, -1.66), Props.PALE_WOOD, 4)
		s.box(Vector3(0.24, 0.14, 0.1), Vector3(x, 2.42, -1.64), Props.IRON.lightened(0.15), Vector3(0, 0, i * 12.0 - 30.0))
	s.box(Vector3(3.6, 0.1, 0.12), Vector3(0.2, 2.3, -1.7), Props.DARK_WOOD)
	for k in 3:
		Props.hanging(s, Vector3(2.2 + k * 0.5, 3.0, -1.6), 1.3, 4, 0.18, CourtProps.RIBBONS[k])
	Props.urn(s, Vector3(3.2, 0, -1.2), 1.0)
	Props.urn(s, Vector3(2.7, 0, -1.35), 0.7, Color(0.36, 0.38, 0.42))
	s.end()
	# Stones waiting to be carved, outside.
	Props.standing_stone(s, c + Vector3(-9.4, 0, 1.2), 2.2, 0.95, Props.STONE.lightened(0.08), "vows", Props.RUNE_BLUE, 25)
	Props.standing_stone(s, c + Vector3(-10.6, 0, 0.0), 1.7, 0.9, Props.STONE.lightened(0.12), "", Props.RUNE_BLUE, -10, Vector2(-14, 0))
	Props.rubble(s, c + Vector3(-9.6, 0, 2.5), 1.0, 7)
	Props.woodpile(s, c + Vector3(5.2, 0, -0.6), 90, 5, 4)
	Props.banner(s, c + Vector3(0, 3.5, 2.12), 0, 1.0, 1.1, CourtProps.MADDER, CourtProps.WOOL, 5)
	s.commit(root)
	Scenery.block(root, Vector3(1.2, 1.5, 2.6), c + Vector3(5.2, 0.75, -0.6))
	Scenery.block_round(root, 0.5, 2.2, c + Vector3(-9.4, 0, 1.2))
	Scenery.block_round(root, 0.5, 1.7, c + Vector3(-10.6, 0, 0.0))
	Scenery.lamp(root, c + Vector3(-1.2, 2.0, 0.6), Props.FIRE, 2.4, 8.0)
	Scenery.smoke(root, c + Vector3(-2.8, 5.0, -1.2), Color(0.3, 0.29, 0.31, 0.4))
	Scenery.embers(root, c + Vector3(-2.8, 1.4, -0.6))


func _dummy_yard() -> void:
	Scenery.block_round(root, 1.2, 4.0, GIANT)
	s = Sculpt.new(20)
	s.floor_dark = 0.0
	s.ground(DUMMY_YARD, 1.0, func(_x: float, _z: float) -> float: return 0.05,
		func(x: float, z: float) -> Color: return Color(0.55, 0.46, 0.32).lerp(Color(0.44, 0.36, 0.26), Scenery.blotch(x, z, 2.5)))
	s.floor_dark = 0.35
	var c := Vector3(-26, 0, -18)
	var last := Vector3.ZERO
	for i in 13:
		var a := TAU * i / 12.0
		var p := c + Vector3(cos(a) * 9.5, 0, sin(a) * 7.5)
		# Leave the south-east side open, toward the square.
		if i > 0 and not i in [1, 2, 3]:
			Props.fence(s, last, p, 1.1)
		last = p
	Props.weapon_rack(s, c + Vector3(-7.6, 0, 1.6), 75)
	Props.weapon_rack(s, c + Vector3(-6.2, 0, 4.2), 40)
	Props.hay_bale(s, c + Vector3(7.4, 0, -4.4), 30)
	Props.hay_bale(s, c + Vector3(6.4, 0, -5.4), 10)
	Props.hay_bale(s, c + Vector3(6.9, 0.75, -4.9), 60)
	Props.barrel(s, c + Vector3(-8.2, 0, -1.2))
	Scenery.block(root, Vector3(2.4, 1.4, 1.6), c + Vector3(6.9, 0.7, -4.9), 25)
	Props.archery_target(s, c + Vector3(-7.4, 0, -4.0), 50)
	CourtProps.oath_post(s, c + Vector3(-4.6, 0, -6.9), 0, 4.0, 2, CourtProps.MOSS_GREEN)
	CourtProps.oath_post(s, c + Vector3(4.6, 0, -6.9), 0, 4.0, 7)
	CourtProps.wicker_giant(s, GIANT, 62)
	s.commit(root)


func _harbour() -> void:
	Scenery.sea(root, Vector3(0, -0.85, 26 + 62), Vector2(340, 124), Color(0.06, 0.13, 0.22), Color(0.3, 0.3, 0.4))
	s = Sculpt.new(22)
	s.floor_y = -1.5
	# Bollards with rope.
	for i in 15:
		var p := Vector3(-42 + i * 6, 0, 25.6)
		s.cyl(0.24, 0.2, 0.75, p, Props.DARK_WOOD, 7)
		s.cyl(0.27, 0.27, 0.08, p + Vector3(0, 0.7, 0), Props.IRON, 7)
		if i > 0 and absf(p.x - 3.0) != 15.0:
			s.tube([p + Vector3(-6, 0.55, 0), p + Vector3(-4.5, 0.25, 0), p + Vector3(-3, 0.16, 0), p + Vector3(-1.5, 0.25, 0), p + Vector3(0, 0.55, 0)], 0.045, 0.045, Props.ROPE, 4)
	for x: float in [-14.0, 14.0]:
		var side := signf(x)
		# Jetty planks on piles.
		for i in 28:
			s.box(Vector3(3.0 + s.rng.randf_range(-0.12, 0.12), 0.12, 0.46), Vector3(x, -0.06, 26.25 + i * 0.5), s.vary(Props.WOOD.lightened(0.08), 0.14))
		for z: float in [27.5, 31.5, 35.5, 39.5]:
			for dx: float in [-1.55, 1.55]:
				s.cyl(0.2, 0.18, 2.9 + s.rng.randf() * 0.5, Vector3(x + dx, -2.2, z), Props.DARK_WOOD, 6)
		CourtProps.round_boat(s, Vector3(x + 3.7 * side, -0.45, 34.5), 180.0 if x > 0 else 0.0, 9.0, SAIL if x > 0 else SAIL.lerp(CourtProps.WOOL, 0.35))
		s.tube([Vector3(x + 1.5 * side, 0.5, 31.5), Vector3(x + 2.4 * side, 0.2, 32), Vector3(x + 3.0 * side, 0.7, 32.4)], 0.04, 0.04, Props.ROPE, 4)
		Props.lantern_post(s, Vector3(x - 1.3 * side, 0, 39.6), 180)
		Scenery.post_glow(root, Vector3(x - 1.3 * side, 0, 39.6), 180, Props.LANTERN)
		Props.rope_coil(s, Vector3(x + 0.8, 0.0, 38.4))
		Props.crate(s, Vector3(x - 0.7, 0.0, 37.0), 0.8, 15)
		Props.barrel(s, Vector3(x - 0.9, 0.0, 35.8), 0.9)
	# Working clutter on the quay, kept clear of the arrival spot.
	Props.fish_rack(s, Vector3(-22, 0, 23.4), 0)
	Props.fish_rack(s, Vector3(-27, 0, 23.8), 8)
	Props.rowboat(s, Vector3(-34, 0.0, 23.0), 74, CourtProps.MOSS_GREEN.lerp(Props.WOOD, 0.4))
	Props.rowboat(s, Vector3(34, -0.75, 29.5), 30)
	Props.rowboat(s, Vector3(-5, -0.75, 31), 100, CourtProps.MADDER.lerp(Props.WOOD, 0.5))
	Props.anchor(s, Vector3(8.6, 0, 24.6), 20, 1.0, Vector2(-14, 0))
	Props.crate(s, Vector3(20.5, 0, 24.3), 1.0, 10)
	Props.crate(s, Vector3(21.7, 0, 24.2), 1.0, -6)
	Props.crate(s, Vector3(21.1, 1.0, 24.2), 0.9, 20)
	Props.barrel(s, Vector3(23.1, 0, 24.4))
	Props.barrel(s, Vector3(24.0, 0, 23.9))
	Props.barrel(s, Vector3(23.6, 0, 22.7), 1.0, 40)
	Props.rope_coil(s, Vector3(10.4, 0, 24.7), 0.5)
	Props.basket(s, Vector3(-19.6, 0, 23.6), Color(0.6, 0.64, 0.68), 1.2)
	Props.basket(s, Vector3(-18.8, 0, 24.2), Color(0.6, 0.64, 0.68), 1.1)
	for p: Vector3 in [Vector3(-6.0, 0, 21.0), Vector3(6.0, 0, 21.0), Vector3(-30, 0, 21.0), Vector3(30, 0, 21.0)]:
		Props.lantern_post(s, p, 0)
		Scenery.post_glow(root, p, 0, Props.LANTERN)
	# Rocks where the town meets the sea.
	for x: float in [-46.5, 46.5]:
		for i in 7:
			Props.rocks(s, Vector3(x + s.rng.randf_range(-2, 2), -1.2, 20 + i * 2.2), 1.2, 3, Color(0.36, 0.36, 0.4))
	s.commit(root)


## The town wall, the north gate, trees and bushes.
func _edges() -> void:
	s = Sculpt.new(23)
	var wall := Color(0.46, 0.46, 0.47)
	for w: Array in [[Vector3(-45, 0, -37.45), Vector3(6, 0, -37.45), Vector3(0, 0, 1)], [Vector3(16, 0, -37.45), Vector3(45, 0, -37.45), Vector3(0, 0, 1)], [Vector3(44.45, 0, -38), Vector3(44.45, 0, 20), Vector3(-1, 0, 0)], [Vector3(-44.45, 0, -38), Vector3(-44.45, 0, -4), Vector3(1, 0, 0)], [Vector3(-44.45, 0, 4), Vector3(-44.45, 0, 20), Vector3(1, 0, 0)]]:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var n: Vector3 = w[2]
		Props.block_wall(s, a, b, 1.35, n, wall, 0.1)
		var length := a.distance_to(b)
		var turn := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x))
		for i in int(length / 1.5):
			var p := a.lerp(b, (i + 0.5) * 1.5 / length) - n * 0.5
			s.box(Vector3(1.46, 0.3, 1.25), p + Vector3(0, 1.42 + s.rng.randf_range(-0.05, 0.05), 0), s.vary(wall.lerp(Props.MOSS, s.rng.randf() * 0.7), 0.1), Vector3(s.rng.randf_range(-3, 3), turn, s.rng.randf_range(-3, 3)))
		for i in int(length / 9.0):
			Props.bush(s, a.lerp(b, (i + s.rng.randf()) * 9.0 / length) + n * 1.1, s.rng.randf_range(0.6, 1.0), Color(0.27, 0.38, 0.2))
	# Birches and rowans inside the wall, out of the way of streets and houses.
	for p: Vector3 in [Vector3(-40, 0, 3), Vector3(-38, 0, -6), Vector3(40, 0, 4), Vector3(37, 0, -26), Vector3(-20, 0, -34), Vector3(17, 0, -34.5), Vector3(41, 0, -33), Vector3(-41, 0, 17), Vector3(20.5, 0, 14.5), Vector3(-20.5, 0, 14.5), Vector3(-24, 0, 6), Vector3(33, 0, 2.5), Vector3(-13, 0, -31.5), Vector3(28, 0, -21)]:
		Props.birch(s, p, s.rng.randf_range(6.0, 8.5), [Color(0.78, 0.56, 0.2), Color(0.62, 0.6, 0.24), Color(0.8, 0.42, 0.18)][s.rng.randi_range(0, 2)])
		Scenery.block_round(root, 0.35, 3.0, p)
		Props.rocks(s, p + Vector3(0.7, 0, 0.4), 0.35, 2)
	s.commit(root)
	# Crooked old woods on the hills.
	var forest := Sculpt.new(24)
	CourtProps.far_tree(forest, 9.0, Color(0.2, 0.3, 0.2))
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 1700:
		var x := rng.randf_range(-125, 125)
		var z := rng.randf_range(-125, 26)
		if x < -44 and z > -49:
			continue
		if (absf(x) < 49.0 and z > -43.0) or Scenery.blotch(x, z, 15.0) < 0.42:
			continue
		var h := land_height(x, z)
		if h < 0.1 or _hides_a_hill(x, z):
			continue
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.35)), Vector3(x, h - 0.3, z)))
		var v := rng.randf_range(0.8, 1.2)
		tints.append(Color(v, v * rng.randf_range(0.92, 1.05), v))
	Scenery.scatter(root, forest.mesh(), places, tints, 60.0, 0.0, false, false)


## True on a fairy hill, or on the line from the town to its door.
static func _hides_a_hill(x: float, z: float) -> bool:
	for hill: Array in HILLS:
		var at: Vector3 = hill[0]
		if Vector2(x - at.x, z - at.z).length() < 16.0 or (absf(x - at.x) < 7.0 and z > at.z):
			return true
	return false


func _far_away() -> void:
	s = Sculpt.new(25)
	s.floor_dark = 0.0
	Scenery.mountains(s, Vector3(0, 0, -20), 230.0, 95.0, 17, Color(0.3, 0.3, 0.42), Color(0.78, 0.72, 0.8), 214.0, 380.0, Color(0.2, 0.25, 0.24))
	for hill: Array in HILLS:
		var at: Vector3 = hill[0]
		CourtProps.hollow_hill(s, at, -at.x * 0.35, hill[1], hill[2])
		Scenery.halo(root, at + Vector3(0, 3, (hill[1] as float) + 1.0), hill[2], 13.0, 0.5)
	# Headlands and sea-stacks across the bay, one with a lit tower.
	Scenery.mountains(s, Vector3(0, 0, 40), 210.0, 34.0, 5, Color(0.27, 0.28, 0.38), Color(0.36, 0.38, 0.42), 28.0, 62.0)
	Scenery.mountains(s, Vector3(0, 0, 40), 210.0, 30.0, 4, Color(0.27, 0.28, 0.38), Color(0.36, 0.38, 0.42), 118.0, 150.0)
	var stack := Vector3(-34, -2, 92)
	Props.standing_stone(s, stack, 17.0, 11.0, Color(0.34, 0.35, 0.42))
	Props.standing_stone(s, stack + Vector3(12, 0, 8), 11.0, 7.0, Color(0.32, 0.33, 0.4))
	CourtProps.round_tower(s, stack + Vector3(0, 15, 0), 20.0, 2.4, Props.LANTERN)
	s.commit(root, 0.0, 1.8, false)
	Scenery.aurora(root, Vector3(0, 62, -230), 0.55)
	Scenery.birds(root, Vector3(-6, 13, 36), 13.0, 7, Color(0.92, 0.9, 0.88), 26.0)
	Scenery.birds(root, Vector3(24, 19, 30), 9.0, 4, Color(0.92, 0.9, 0.88), 19.0)
	Scenery.mist(root, Vector3(0, -0.3, 56), Vector3(120, 1.0, 30), 16, Color(0.9, 0.72, 0.68, 0.1), Vector2(9, 16))


func _lights() -> void:
	s = Sculpt.new(26)
	# Lantern posts along the streets.
	for p: Array in [[Vector3(-3.7, 0, 12), 90], [Vector3(3.7, 0, 16.5), -90], [Vector3(-3.7, 0, -14), 90], [Vector3(3.7, 0, -18.5), -90], [Vector3(-13, 0, 3.2), 180], [Vector3(-22, 0, 3.2), 180], [Vector3(5, 0, -16.8), 0], [Vector3(21, 0, -16.8), 0], [Vector3(-29, 0, -10.2), 180]]:
		Props.lantern_post(s, p[0], p[1])
		Scenery.post_glow(root, p[0], p[1], Props.LANTERN)
	s.commit(root)
	# A handful of real lights where people gather; the rest only glow.
	Scenery.lamp(root, Vector3(-9, 2.4, 15.8), Props.LANTERN, 2.2, 10.0, 0.0)
	Scenery.lamp(root, Vector3(9, 2.4, 15.8), Props.LANTERN, 2.2, 10.0, 0.0)
	Scenery.lamp(root, Vector3(0, 2.8, 20.8), Props.LANTERN, 1.8, 11.0, 0.0)
	Scenery.lamp(root, Vector3(-27, 4.2, -12.5), Props.LANTERN, 3.0, 15.0, 0.0)
	Scenery.lamp(root, Vector3(13, 3.0, -15.6), Props.LANTERN, 1.8, 11.0, 0.0)
	# Leaves blow off the autumn birches and across the square.
	for tint: Color in [Color(0.95, 0.5, 0.14), Color(0.92, 0.72, 0.2)]:
		Scenery.motes(root, Vector3(-4, 4.5, 2), Vector3(60, 4.0, 44), 34, {"color": tint, "end": tint, "travel": Vector3(7.0, -4.4, 4.6), "wander": 1.0, "life": 9.0, "size": Vector2(0.09, 0.17), "hard": 0.75, "far": 60.0})
