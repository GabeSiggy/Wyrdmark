class_name YardScenery
extends RefCounted
## What the Training Yard looks like: a ring fort on a sunny hill, with a trampled drill ground,
## a tide pool, a sparring corner and a camp. training_yard.gd owns layout and collision (E11).

const GRASS := Color(0.42, 0.52, 0.25)
const EARTH := Color(0.57, 0.47, 0.32)
const RED := Color(0.65, 0.23, 0.18)
const BLUE := Color(0.22, 0.4, 0.58)
const CREAM := Color(0.88, 0.82, 0.68)
const GOLD := Color(0.92, 0.72, 0.32)
const RING := 35.5

var root: Node3D
var s: Sculpt


func build(level: Node3D) -> void:
	root = Node3D.new()
	root.name = "Scenery"
	level.add_child(root)
	Scenery.stage(root, Scenery.mood("training_yard"))
	_land()
	_ring_fort()
	_drill_ground()
	_pool()
	_sparring_corner()
	_camp()
	_portal_green()
	_far_away()


## 0 on trampled earth, rising to 1 in deep grass.
static func grassiness(x: float, z: float) -> float:
	var d := Vector2(x, (z + 8.5) * 1.1).length() - 8.5  # drill ground
	d = minf(d, maxf(absf(x + 0.4 * sin(z * 0.3)) - 2.6, z - 31.0) if z > -6.0 else 99.0)  # the path
	d = minf(d, Vector2(x + 24.0, z - 6.5).length() - 6.0)  # sparring corner
	d = minf(d, Vector2(x + 22.0, z + 10.0).length() - 2.4)
	d = minf(d, Vector2(x, z - 26.5).length() - 6.5)  # portals
	d = minf(d, Vector2((x - 16.0) * 0.8, z + 2.0).length() - 4.9)  # pool shore
	d = minf(d, Vector2(x + 20.5, z + 22.5).length() - 4.0)  # camp
	return clampf(d / 2.6, 0.0, 1.0)


static func land_height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	if r < 38.0:
		return 0.0
	# The fort stands on a hill: the land falls away, then rises to far ridges.
	var t := smoothstep(38.0, 70.0, r)
	var far := smoothstep(80.0, 170.0, r)
	return -9.0 * t + far * 26.0 * (0.7 + 0.3 * sin(atan2(z, x) * 5.0)) + t * 1.2 * (sin(x * 0.13) + sin(z * 0.17))


func _land() -> void:
	s = Sculpt.new(31)
	s.floor_dark = 0.0
	s.ground(Rect2(-40, -40, 80, 80), 1.6, func(_x: float, _z: float) -> float: return 0.0,
		func(x: float, z: float) -> Color:
			var g := grassiness(x, z)
			var c := EARTH.lerp(EARTH.darkened(0.18), Scenery.blotch(x, z, 3.0))
			return c.lerp(GRASS.lerp(GRASS.darkened(0.2), Scenery.blotch(x, z, 6.0)), smoothstep(0.2, 0.8, g)))
	s.commit(root, 0.0, 1.8, false)
	s = Sculpt.new(32)
	s.floor_dark = 0.0
	s.ground(Rect2(-190, -190, 380, 380), 7.6, land_height,
		func(x: float, z: float) -> Color: return GRASS.darkened(0.1).lerp(Color(0.3, 0.42, 0.24), Scenery.blotch(x, z, 21.0)), Rect2(-38, -38, 76, 76))
	s.commit(root, 0.0, 1.8, false)
	Scenery.grass(root, Rect2(-35, -35, 70, 70), 1.35, func(x: float, z: float) -> float:
		return 0.0 if Vector2(x, z).length() > 34.5 else grassiness(x, z) * (0.4 + 0.6 * Scenery.blotch(x, z, 4.5)), Color(0.5, 0.6, 0.27), 41, 0.4)
	s = Sculpt.new(33)
	s.layer = Sculpt.Layer.SWAY
	for i in 380:
		var x := s.rng.randf_range(-34, 34)
		var z := s.rng.randf_range(-34, 34)
		if grassiness(x, z) < 0.9 or Vector2(x, z).length() > 34.0:
			continue
		var c: Color = [Color(0.95, 0.92, 0.95), Color(0.95, 0.78, 0.25), Color(0.6, 0.45, 0.85), Color(0.85, 0.35, 0.3)][s.rng.randi_range(0, 3)]
		s.lathe([Vector2(0.0, 0.0), Vector2(0.08, 0.05), Vector2(0.0, 0.06)], Vector3(x, s.rng.randf_range(0.22, 0.42), z), c, 5)
	Scenery.extra(s.commit(root, 0.0, 1.8, false))


## A palisade on an earth bank, with a north gate, two watch towers and banners.
func _ring_fort() -> void:
	s = Sculpt.new(34)
	var parts := 40
	for i in parts:
		var a0 := TAU * i / parts
		var a1 := TAU * (i + 1) / parts
		var m := (a0 + a1) * 0.5
		var p0 := Vector3(cos(a0) * RING, 0, sin(a0) * RING)
		var p1 := Vector3(cos(a1) * RING, 0, sin(a1) * RING)
		# The gate faces north (-Z), behind the drill ground.
		if absf(angle_difference(m, -PI * 0.5)) < 0.13:
			continue
		Props.palisade(s, p0, p1, 3.4, Props.WOOD.lightened(0.06))
		var inward := Vector3(-cos(m), 0, -sin(m))
		s.quad(p0 + inward * 1.6, p1 + inward * 1.6, p1 + Vector3(0, 0.7, 0), p0 + Vector3(0, 0.7, 0), GRASS.darkened(0.12))
		if i % 5 == 2:
			Props.banner(s, Vector3(cos(m), 0, sin(m)) * (RING - 0.4) + Vector3(0, 3.1, 0), rad_to_deg(atan2(-cos(m), -sin(m))), 1.2, 2.0, [RED, BLUE][(i / 5) % 2], GOLD, i % 12)
	# Gate towers with a walkway over the gate.
	for x: float in [-6.2, 6.2]:
		_tower(Vector3(x, 0, -RING - 0.4))
	s.box(Vector3(10.0, 0.25, 1.8), Vector3(0, 4.6, -RING - 0.4), Props.WOOD)
	for z: float in [-0.8, 0.8]:
		s.box(Vector3(10.0, 0.12, 0.1), Vector3(0, 5.4, -RING - 0.4 + z), Props.DARK_WOOD)
	for x: float in [-3.3, 3.3]:
		s.box(Vector3(0.45, 4.5, 0.45), Vector3(x, 2.25, -RING), Props.DARK_WOOD)
	for side: float in [-1.0, 1.0]:
		for k in 6:
			s.box(Vector3(0.48, 3.7, 0.14), Vector3(side * (3.0 - k * 0.5), 1.9, -RING), s.vary(Props.WOOD, 0.14))
		s.box(Vector3(2.9, 0.22, 0.2), Vector3(side * 1.6, 2.9, -RING + 0.1), Props.IRON)
		s.box(Vector3(2.9, 0.22, 0.2), Vector3(side * 1.6, 0.9, -RING + 0.1), Props.IRON)
	Props.shield(s, Vector3(0, 5.0, -RING + 0.6), 0.9, RED, CREAM)
	s.commit(root)


func _tower(at: Vector3) -> void:
	s.begin(at)
	for x: float in [-1.3, 1.3]:
		for z: float in [-1.3, 1.3]:
			s.tube([Vector3(x * 1.2, 0, z * 1.2), Vector3(x, 7.4, z)], 0.17, 0.13, Props.DARK_WOOD, 6)
	s.box(Vector3(3.3, 0.22, 3.3), Vector3(0, 4.9, 0), Props.WOOD)
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(3.2, 0.9, 0.1), Vector3(0, 5.45, side * 1.45), Props.WOOD.darkened(0.1))
		s.box(Vector3(0.1, 0.9, 3.2), Vector3(side * 1.45, 5.45, 0), Props.WOOD.darkened(0.1))
		s.box(Vector3(0.1, 0.1, 5.2), Vector3(side * 1.45, 2.5, 0), Props.WOOD, Vector3(58, 0, 0))
	Props.gable_roof(s, Vector3(0, 7.2, 0), Vector3(4.2, 1.6, 4.4), Color(0.6, 0.48, 0.28), false)
	s.end()


func _drill_ground() -> void:
	s = Sculpt.new(35)
	# A ring of sunken logs marks the drill ground, open toward the path.
	for i in 40:
		var a := TAU * i / 40.0
		if absf(angle_difference(a, PI * 0.5)) < 0.34:
			continue
		var p := Vector3(cos(a) * 9.4, 0, -8.5 + sin(a) * 8.6)
		s.cyl(0.24, 0.23, 0.32 + s.rng.randf() * 0.12, p, s.vary(Props.WOOD, 0.12), 7)
	# Rune-stones at the corners (they line up with the collision in training_yard.gd).
	for p: Vector3 in [Vector3(-14, 0, -14), Vector3(14, 0, -14), Vector3(-18, 0, 6), Vector3(18, 0, 6)]:
		Props.standing_stone(s, p, 4.0, 1.6, Props.STONE.lightened(0.05), "runes", Props.RUNE_BLUE, rad_to_deg(atan2(-p.x, 10.0 - p.z)))
		Props.rocks(s, p + Vector3(1.1, 0, -0.5), 0.35, 3)
	for p: Array in [[Vector3(-11, 0, 0.4), 55], [Vector3(11.4, 0, -10.5), -80], [Vector3(-11.5, 0, -9.0), 80]]:
		Props.weapon_rack(s, p[0], p[1])
	for p: Array in [[Vector3(-7.6, 0, -19.4), 12], [Vector3(-3.0, 0, -20.4), 5], [Vector3(3.0, 0, -20.4), -5], [Vector3(7.6, 0, -19.4), -12]]:
		Props.archery_target(s, p[0], p[1])
	for p: Array in [[Vector3(-10.5, 0, -18.6), 20], [Vector3(-11.6, 0, -18.0), 30], [Vector3(-11.0, 0.75, -18.3), 60], [Vector3(10.8, 0, -18.4), -20], [Vector3(12, 0, -17.6), -35]]:
		Props.hay_bale(s, p[0], p[1])
	Props.banner_pole(s, Vector3(-5.2, 0, 1.2), 0, RED, GOLD, 1, 5.6)
	Props.banner_pole(s, Vector3(5.2, 0, 1.2), 0, BLUE, GOLD, 7, 5.6)
	# Flat stones along the path.
	for i in 34:
		var z := 0.5 + i * 0.86
		var x := s.rng.randf_range(-1.7, 1.7)
		var pts := PackedVector2Array()
		for k in 6:
			var a := TAU * k / 6.0
			pts.push_back(Vector2(cos(a), sin(a)) * s.rng.randf_range(0.32, 0.62))
		s.paver(Vector3(x, 0, z), pts, 0.06, Props.STONE.lerp(EARTH, 0.3))
	# Spectator benches.
	for p: Array in [[Vector3(-8.2, 0, 3.4), 24], [Vector3(8.0, 0, 9.6), -20]]:
		Props.bench(s, p[0], p[1], 3.0)
	s.commit(root)


## The tide pool at (16, -2), 10 by 8 metres: rocks, reeds and driftwood round the rim.
func _pool() -> void:
	s = Sculpt.new(36)
	var c := Vector3(16, 0, -2)
	var n := 34
	for i in n:
		var a := TAU * i / n
		# Leave the west side open so you can walk in from the path.
		var p := c + Vector3(clampf(cos(a) * 7.2, -5.1, 5.1), 0, clampf(sin(a) * 6.0, -4.1, 4.1))
		if absf(angle_difference(a, PI)) < 0.42:
			continue
		Props.rock(s, p, s.rng.randf_range(0.3, 0.75), Color(0.46, 0.48, 0.48), 0.6)
		if i % 5 == 0:
			Props.reeds(s, p * 1.0 + (p - c).normalized() * 0.4, 1.6, 12, 0.6, Color(0.5, 0.55, 0.28))
	Props.lily_pads(s, c + Vector3(3.2, 0.31, 2.2), 6, 1.2)
	Props.lily_pads(s, c + Vector3(-1.0, 0.31, -2.9), 4, 0.8)
	s.tube([c + Vector3(3.6, 0.2, -4.6), c + Vector3(1.6, 0.42, -3.4), c + Vector3(-0.2, 0.3, -2.6)], 0.24, 0.12, Props.PALE_WOOD.darkened(0.1), 6)
	# A stone spout keeps it full.
	Props.standing_stone(s, c + Vector3(5.6, 0, -0.6), 2.4, 1.3, Color(0.46, 0.48, 0.48), "ogham", Color(0.4, 0.9, 1.0), -90)
	s.commit(root, 0.6)


func _sparring_corner() -> void:
	s = Sculpt.new(37)
	var c := Vector3(-24, 0, 6.5)
	for i in 14:
		var a := deg_to_rad(70.0 + 200.0 * i / 13.0)
		var b := deg_to_rad(70.0 + 200.0 * (i + 1) / 13.0)
		if i < 13:
			Props.fence(s, c + Vector3(cos(a) * 6.6, 0, sin(a) * 6.6), c + Vector3(cos(b) * 6.6, 0, sin(b) * 6.6), 1.0)
	Props.weapon_rack(s, c + Vector3(-0.8, 0, -7.4), 0)
	for i in 3:
		Props.shield(s, c + Vector3(-4.3 + i * 0.95, 0.5, 5.3 + i * 0.36), 0.44, [RED, BLUE, GOLD][i], CREAM, Vector3(-18, 200, 0))
	# The lone dummy's stand is a ring of stones.
	for i in 12:
		var a := TAU * i / 12.0
		Props.rock(s, Vector3(-22 + cos(a) * 2.6, 0, -10 + sin(a) * 2.6), 0.22, Props.STONE)
	Props.birch(s, Vector3(-30, 0, 13.5), 7.5, Color(0.55, 0.65, 0.25))
	Props.birch(s, Vector3(-28.5, 0, -4), 6.6, Color(0.6, 0.66, 0.28))
	s.commit(root)


## A trainers' camp in the north-west: tents, a fire, a table.
func _camp() -> void:
	s = Sculpt.new(38)
	Props.tent(s, Vector3(-24.5, 0, -22.5), 70, RED, CREAM)
	Props.tent(s, Vector3(-19.5, 0, -27.0), 15, BLUE, CREAM)
	Props.campfire(s, Vector3(-19.6, 0, -21.6))
	Props.bench(s, Vector3(-17.4, 0, -21.0), 80, 1.8)
	Props.woodpile(s, Vector3(-15.8, 0, -24.4), -20, 5, 3)
	Props.table(s, Vector3(-22.5, 0, -17.6), 10)
	Props.basket(s, Vector3(-22.9, 0.9, -17.6), Color(0.7, 0.3, 0.2), 0.7)
	Props.barrel(s, Vector3(-25.0, 0, -18.6))
	Props.barrel(s, Vector3(-26.0, 0, -18.0))
	Props.cart(s, Vector3(21, 0, -20), 60)
	Props.hay_bale(s, Vector3(23.8, 0, -18), 15)
	Props.crate(s, Vector3(18.6, 0, -22.4), 1.0, 14)
	Props.crate(s, Vector3(19.7, 0, -22.8), 0.8, 40)
	for p: Vector3 in [Vector3(26.5, 0, -9), Vector3(28, 0, 5.5), Vector3(13, 0, -27.5), Vector3(-9.5, 0, 31.0)]:
		Props.birch(s, p, s.rng.randf_range(6.5, 8.5), Color(0.55, 0.65, 0.25))
		Props.rocks(s, p + Vector3(0.8, 0, 0.5), 0.4, 2)
	s.commit(root)
	for p: Vector3 in [Vector3(26.5, 0, -9), Vector3(28, 0, 5.5), Vector3(13, 0, -27.5), Vector3(-9.5, 0, 31.0), Vector3(-30, 0, 13.5), Vector3(-28.5, 0, -4)]:
		Scenery.block_round(root, 0.35, 3.0, p)
	# Big things you shouldn't walk through: tents, the fire, the cart, crates and hay.
	Scenery.block(root, Vector3(3.0, 2.0, 3.4), Vector3(-24.5, 1.0, -22.5), 70)
	Scenery.block(root, Vector3(3.0, 2.0, 3.4), Vector3(-19.5, 1.0, -27.0), 15)
	Scenery.block_round(root, 0.7, 0.8, Vector3(-19.6, 0, -21.6))
	Scenery.block(root, Vector3(2.4, 1.4, 1.2), Vector3(-15.8, 0.7, -24.4), -20)
	Scenery.block(root, Vector3(3.0, 1.4, 2.0), Vector3(21, 0.7, -20), 60)
	Scenery.block(root, Vector3(2.0, 1.0, 1.0), Vector3(19.1, 0.5, -22.6), 14)
	Scenery.block(root, Vector3(2.6, 1.4, 1.4), Vector3(-11.0, 0.7, -18.3), 28)
	Scenery.block(root, Vector3(2.4, 0.8, 1.2), Vector3(11.4, 0.4, -18.0), -30)
	Scenery.block_round(root, 0.7, 2.4, Vector3(21.6, 0, -2.6))
	Scenery.smoke(root, Vector3(-19.6, 1.2, -21.6), Color(0.6, 0.6, 0.62, 0.3), 6.0)
	Scenery.embers(root, Vector3(-19.6, 0.6, -21.6))
	Scenery.lamp(root, Vector3(-19.6, 1.4, -21.6), Props.FIRE, 1.6, 7.0)


func _portal_green() -> void:
	s = Sculpt.new(39)
	Props.flagstones(s, Rect2(-10.5, 22.2, 21, 9.6), 1.2, 0.07, Props.STONE.lerp(EARTH, 0.15), func(x: float, z: float) -> bool:
		return Vector2(x / 10.5, (z - 27.0) / 5.0).length() < s.rng.randf_range(0.8, 1.05))
	for x: float in [-11.4, 11.4]:
		Props.lantern_post(s, Vector3(x, 0, 27.6), 180 if x > 0 else 180)
	Props.brazier(s, Vector3(-4, 0, 29.6))
	Props.brazier(s, Vector3(4, 0, 29.6))
	# The bog portal has soaked the ground around it already.
	for i in 5:
		Props.mushroom(s, Vector3(22 + s.rng.randf_range(-2.4, 2.4), 0, 16.2 + s.rng.randf_range(-0.4, 0.4)), s.rng.randf_range(0.7, 1.3), Color(0.5, 0.36, 0.26), Color(0.6, 1.0, 0.5))
	Props.reeds(s, Vector3(24.6, 0, 18.4), 1.5, 16, 0.8)
	s.commit(root)
	for x: float in [-4.0, 4.0]:
		Scenery.embers(root, Vector3(x, 1.5, 29.6))


func _far_away() -> void:
	s = Sculpt.new(40)
	s.floor_dark = 0.0
	Scenery.mountains(s, Vector3.ZERO, 260.0, 90.0, 24, Color(0.4, 0.47, 0.56), Color(0.92, 0.94, 0.97), 0.0, 360.0, Color(0.27, 0.38, 0.3))
	s.commit(root, 0.0, 1.8, false)
	var forest := Sculpt.new(42)
	Props.pine(forest, Vector3.ZERO, 9.0, Color(0.25, 0.4, 0.24))
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 900:
		var a := rng.randf() * TAU
		var r := rng.randf_range(48.0, 150.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if Scenery.blotch(x, z, 17.0) < 0.5:
			continue
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.3)), Vector3(x, land_height(x, z) - 0.4, z)))
		var v := rng.randf_range(0.82, 1.2)
		tints.append(Color(v, v, v))
	Scenery.scatter(root, forest.mesh(), places, tints, 60.0, 0.0, false, false)
	Scenery.birds(root, Vector3(-8, 16, -30), 15.0, 5, Color(0.2, 0.2, 0.24), 28.0)
	Scenery.motes(root, Vector3(0, 1.2, 0), Vector3(56, 1.6, 56), 60, {"color": Color(1.0, 0.95, 0.75, 0.7), "travel": Vector3(2.5, 0.6, 1.0), "wander": 0.8, "life": 10.0, "size": Vector2(0.04, 0.08), "hard": 0.3})
