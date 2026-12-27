class_name SaltgraveStartsScenery
extends RefCounted
## What the six ways into Saltgrave Barrow look like (environment-art spec E18). Only the start a
## run picked is built. saltgrave_starts.gd owns where things stand and what blocks you.

const REEF := Color(0.17, 0.25, 0.31)
const WEED := Color(0.22, 0.29, 0.12)
const CLIFF := SaltgraveScenery.CLIFF
const TURF := Color(0.36, 0.45, 0.2)
const MUD := Color(0.36, 0.28, 0.19)
const GHOST := Color(0.35, 1.0, 0.72)
const HULL := Color(0.25, 0.2, 0.17)
const RAIDER_RED := SaltgraveScenery.SAIL
const TIDE_GLOW := Color(0.3, 0.85, 1.0)
const LAND := SaltgraveStarts.HEADLAND
const DECK := SaltgraveStarts.DECK

var root: Node3D
var s: Sculpt
var has_tunnel: bool = false


func build(p_root: Node3D, id: StringName) -> void:
	root = p_root
	match id:
		&"shingle":
			_shingle()
		&"cave":
			_cave()
		&"reef":
			_reef(true)
		&"headland":
			_headland(true)
		&"ship":
			_ship()
			_reef(false)
		&"camp":
			_camp()
			_headland(false)


# ------------------------------------------------------------ Shingle Landing

func _shingle() -> void:
	s = Sculpt.new(110)
	Props.rowboat(s, Vector3(5.6, 0, 1.6), 160)
	Props.rope_coil(s, Vector3(3.4, 0, 2.4))
	Props.lantern_post(s, Vector3(7.6, 0, 2.6), 200)
	Props.crate(s, Vector3(8.8, 0, 1.4), 0.9, 20)
	s.commit(root, 0.35)
	Scenery.post_glow(root, Vector3(7.6, 0, 2.6), 200, Props.LANTERN)


# ------------------------------------------------------------ Smugglers' Cave

func _cave() -> void:
	var stone := Color(0.25, 0.31, 0.36)
	s = Sculpt.new(111)
	s.floor_dark = 0.0
	s.ground(Rect2(20, -46, 39, 42), 1.6, func(_x: float, _z: float) -> float: return 0.0, func(x: float, z: float) -> Color:
		var wet := smoothstep(16.0, 5.0, Vector2(x - 48, z + 35).length())
		return stone.lerp(SaltgraveScenery.WET_SAND, 0.55 * Scenery.blotch(x, z, 4.0)).darkened(wet * 0.3))
	s.commit(root, 0.75, 1.8, false)
	s = Sculpt.new(112)
	# Rough walls all round. The roof fell in long ago, so the sky is the ceiling.
	var far := 6.0
	Props.cliff(s, Vector3(41, 0, -4), Vector3(59, 0, -4), 10.0, Vector3(0, 0, -1), stone, SaltgraveScenery.HEATH, 2.4, far)
	Props.cliff(s, Vector3(58.5, 0, -46), Vector3(58.5, 0, -3), 11.0, Vector3(-1, 0, 0), stone, SaltgraveScenery.HEATH, 2.6, far)
	var back: Array[Vector2] = [Vector2(29, 59)]
	if has_tunnel:
		back = [Vector2(29, SaltgraveStarts.TUNNEL_X.x), Vector2(SaltgraveStarts.TUNNEL_X.y, 59)]
	for part in back:
		Props.cliff(s, Vector3(part.x, 0, -45.6), Vector3(part.y, 0, -45.6), 11.0, Vector3(0, 0, 1), stone, SaltgraveScenery.HEATH, 2.6 if not has_tunnel else 1.4, far)
	Props.cliff(s, Vector3(42, 0, -20), Vector3(42, 0, -3.5), 9.0, Vector3(1, 0, 0), stone, SaltgraveScenery.HEATH, 2.2, far)
	Props.cliff(s, Vector3(29, 0, -19.8), Vector3(42.5, 0, -19.8), 9.5, Vector3(0, 0, -1), stone, SaltgraveScenery.HEATH, 2.2, far)
	Props.cliff(s, Vector3(30, 0, -31), Vector3(30, 0, -19), 9.0, Vector3(1, 0, 0), stone, SaltgraveScenery.HEATH, 1.8, 3.0)
	Props.cliff(s, Vector3(30, 0, -46), Vector3(30, 0, -39), 9.0, Vector3(1, 0, 0), stone, SaltgraveScenery.HEATH, 1.8, 3.0)
	# The passage out, and the crags that pinch the store room.
	Props.cliff(s, Vector3(20, 0, -31.6), Vector3(31, 0, -31.6), 8.0, Vector3(0, 0, -1), stone, SaltgraveScenery.HEATH, 1.2, 4.0)
	Props.cliff(s, Vector3(20, 0, -38.4), Vector3(31, 0, -38.4), 8.0, Vector3(0, 0, 1), stone, SaltgraveScenery.HEATH, 1.2, 4.0)
	for p: Vector3 in [Vector3(43.6, -0.4, -20), Vector3(45.0, -0.4, -20.4), Vector3(55.4, -0.4, -20.2), Vector3(57.2, -0.4, -19.8)]:
		Props.rock(s, p, 2.0, stone, 1.9)
	# Natural arches: all that is left of the roof.
	_arch(Vector3(43, 6.0, -20), Vector3(57, 6.4, -21), 3.2, 1.5, stone)
	_arch(Vector3(24.6, 6.0, -31), Vector3(24.8, 6.0, -39), 1.8, 1.5, stone)
	_arch(Vector3(30, 7.6, -27), Vector3(46, 8.4, -46), 3.0, 1.1, stone)
	for p: Vector3 in [Vector3(48, 8.4, -20.4), Vector3(51.6, 8.8, -20.8), Vector3(36, 9.6, -34), Vector3(40, 10.2, -38.6)]:
		Props.stalactite(s, p, s.rng.randf_range(1.6, 3.0), 0.5, stone.lightened(0.05))
	# The smugglers' store: their boat, their goods, their lanterns.
	Props.rowboat(s, Vector3(54.6, 0, -8.0), 25)
	Props.rope_coil(s, Vector3(52.0, 0, -5.8))
	for p: Array in [[Vector3(43.4, 0, -7), 1.1], [Vector3(43.5, 0, -8.4), 1.0], [Vector3(43.4, 1.1, -7.6), 0.9], [Vector3(43.8, 0, -14.4), 1.0], [Vector3(57.0, 0, -14), 1.1], [Vector3(56.9, 1.1, -14.1), 0.8]]:
		Props.crate(s, p[0], p[1], s.rng.randf() * 30.0)
	for p: Vector3 in [Vector3(44.8, 0, -6), Vector3(43.6, 0, -10), Vector3(56.6, 0, -15.6), Vector3(55.6, 0, -12.8)]:
		Props.barrel(s, p)
	Props.sack(s, Vector3(45.0, 0, -8.2))
	Props.table(s, Vector3(44.0, 0, -12.2), 80)
	Props.candles(s, Vector3(44.0, 0.9, -12.0), 4)
	Props.lantern_string(s, Vector3(43, 4.4, -6), Vector3(57, 4.8, -12), 6, 1.2)
	Props.lantern_post(s, Vector3(46.2, 0, -17.8), 30)
	Props.fish_rack(s, Vector3(57.0, 0, -18.2), 90)
	# The nest: pale eggs in a ring of bones and weed.
	var nest := Vector3(34.6, 0, -42.0)
	for i in 14:
		var a := s.rng.randf() * TAU
		var r := s.rng.randf_range(0.2, 2.0)
		s.ball(Vector3(0.34, 0.42, 0.34), nest + Vector3(cos(a) * r, 0.3, sin(a) * r), Color(0.86, 0.62, 0.56), 0.1, 1)
	Props.bones(s, nest + Vector3(2.6, 0, 1.0), 9, 1.6)
	Props.whale_ribs(s, Vector3(32.4, 0, -24.4), 60, 5, 0.8)
	for i in 20:
		var a := TAU * i / 20.0
		var at := Vector3(48 + cos(a) * 9.4, 0, -36 + sin(a) * 8.6)
		if at.z > -44.6 and at.x < 57.6:
			Props.rocks(s, at, s.rng.randf_range(0.3, 0.7), 2, stone.darkened(0.15))
	for i in 26:
		var at := Vector3(s.rng.randf_range(31, 57), 0, -44.6 if i % 2 == 0 else -21.2)
		Props.mushroom(s, at, s.rng.randf_range(0.7, 1.8), Color(0.3, 0.4, 0.46), TIDE_GLOW if i % 3 > 0 else Color(1.0, 0.55, 0.8))
	for i in 12:
		s.begin(Vector3(s.rng.randf_range(31, 56), s.rng.randf_range(5.0, 8.0), -45.2), 0)
		Props.hanging(s, Vector3.ZERO, s.rng.randf_range(1.4, 3.0), 6, 0.8, WEED)
		s.end()
	_hole(Vector3(47, 0, -34), stone)
	s.commit(root, 0.6)
	Scenery.lamp(root, Vector3(50, 4.0, -9), Props.LANTERN, 2.6, 13.0, 0.0)
	Scenery.lamp(root, Vector3(48, 1.6, -36), TIDE_GLOW, 3.0, 16.0, 0.0)
	Scenery.lamp(root, Vector3(34, 2.4, -41), Color(1.0, 0.6, 0.75), 1.8, 9.0, 0.0)
	Scenery.post_glow(root, Vector3(46.2, 0, -17.8), 30, Props.LANTERN)
	Scenery.shaft(root, Vector3(44, 16, -30), Vector3(47, 0.2, -35), Color(0.75, 0.95, 1.0), 0.2, 3.0)
	Scenery.shaft(root, Vector3(52, 15, -14), Vector3(50, 0.2, -11), Color(1.0, 0.9, 0.7), 0.13, 2.2)
	Scenery.drips(root, Vector3(42, 9.0, -33), Vector3(28, 0.5, 24), 34)
	Scenery.fireflies(root, Vector3(44, 2.0, -34), Vector3(26, 3.5, 22), 34, TIDE_GLOW)


## A bridge of raw rock from a to b, `lift` metres higher in the middle.
func _arch(a: Vector3, b: Vector3, lift: float, thick: float, color: Color) -> void:
	var path: Array = []
	for i in 8:
		var t := i / 7.0
		path.append(a.lerp(b, t) + Vector3(s.rng.randf_range(-0.3, 0.3), sin(t * PI) * lift + s.rng.randf_range(-0.2, 0.2), s.rng.randf_range(-0.3, 0.3)))
	s.tube(path, thick, thick * 0.85, color, 7)


## The mouth of a blowhole: a dark hole in a low ring of wet stone.
func _hole(at: Vector3, color: Color) -> void:
	s.cyl(1.5, 1.1, 0.06, at, color.darkened(0.2), 11)
	s.cyl(0.95, 0.95, 0.04, at + Vector3(0, 0.05, 0), Color(0.02, 0.05, 0.08), 10)
	for i in 9:
		var a := TAU * i / 9.0
		s.ball(Vector3(0.3, 0.14, 0.26), at + Vector3(cos(a) * 1.2, 0.05, sin(a) * 1.2), color.lightened(0.2), 0.3, 0)
	s.layer = Sculpt.Layer.GLOW
	for i in 14:
		var a := TAU * i / 14.0
		var p := at + Vector3(cos(a) * 2.9, 0.07, sin(a) * 2.9)
		s.box(Vector3(0.5, 0.02, 0.07), p, TIDE_GLOW.darkened(0.45), Vector3(0, 90.0 - rad_to_deg(a), 0))
	s.layer = Sculpt.Layer.SOLID


# ------------------------------------------------------------ Breaker Reef

func _reef(first: bool) -> void:
	s = Sculpt.new(120)
	s.floor_dark = 0.0
	s.ground(Rect2(-22, 4, 44, 74.5), 1.7, func(x: float, z: float) -> float:
		var edge := maxf(smoothstep(-19.5, -22.0, x), smoothstep(76.0, 78.5, z) if first else 0.0)
		return -0.9 * edge, func(x: float, z: float) -> Color:
		var c := REEF.lerp(REEF.lightened(0.16), Scenery.blotch(x, z, 3.0))
		c = c.lerp(WEED.darkened(0.15), smoothstep(0.55, 0.85, Scenery.blotch(x + 40.0, z, 5.0)) * 0.85)
		# Crusts of pink and orange weed, brightest round the pools.
		c = c.lerp(Color(0.42, 0.27, 0.31), smoothstep(0.6, 0.85, Scenery.blotch(x, z + 70.0, 3.6)) * 0.5)
		c = c.lerp(Color(0.44, 0.36, 0.24), smoothstep(0.68, 0.9, Scenery.blotch(x - 60.0, z, 2.8)) * 0.5)
		return c.lerp(SaltgraveScenery.WET_SAND, smoothstep(14.0, 5.0, z)))
	s.commit(root, 0.85, 1.8, false)
	s = Sculpt.new(121)
	Props.cliff(s, Vector3(20.4, 0, 79), Vector3(20.4, 0, 3.5), 12.0, Vector3(-1, 0, 0), CLIFF, SaltgraveScenery.HEATH, 3.2)
	# Broken rock along the sea edge, and stacks that split the waves.
	var z := 77.0
	while z > 4.0:
		Props.rocks(s, Vector3(-21.0 - s.rng.randf() * 1.4, -0.4, z), s.rng.randf_range(0.9, 2.0), 3, REEF.lightened(0.05))
		z -= s.rng.randf_range(1.9, 2.9)
	if first:
		for i in 15:
			Props.rocks(s, Vector3(-19 + i * 2.8, -0.4, 77.4 + s.rng.randf()), s.rng.randf_range(0.8, 1.6), 3, REEF.lightened(0.05))
		Props.rowboat(s, Vector3(5.6, 0, 73.6), 70)
		Props.rope_coil(s, Vector3(3.0, 0, 74.4))
		Props.lantern_post(s, Vector3(-4.4, 0, 74.2), 160)
	for r in SaltgraveStarts.STACKS:
		_stack(Vector3(r.x, -0.3, r.y), r.z)
	for h in SaltgraveStarts.HOLES:
		_hole(h, REEF.lightened(0.1))
	# Tide-pool life: anemones, starfish, coral fans, kelp.
	var bright: Array[Color] = [Color(0.6, 0.24, 0.32), Color(0.62, 0.38, 0.17), Color(0.4, 0.3, 0.58), Color(0.24, 0.5, 0.45)]
	for pool: Array in [[Vector3(-11, 0, 58), 7.5, 8.5], [Vector3(11, 0, 33), 7.5, 10.5], [Vector3(-13, 0, 18), 5.5, 8.5]]:
		for i in 30:
			var a := s.rng.randf() * TAU
			var at: Vector3 = pool[0] + Vector3(cos(a) * float(pool[1]) * s.rng.randf_range(0.75, 1.08), 0, sin(a) * float(pool[2]) * s.rng.randf_range(0.75, 1.08))
			at.x = clampf(at.x, -19.6, 19.6)
			var c := bright[s.rng.randi() % bright.size()]
			match i % 4:
				0, 1:
					_anemone(at, s.rng.randf_range(0.8, 1.9), c)
				2:
					_starfish(at, s.rng.randf_range(0.4, 0.8), c)
				3:
					if i % 8 == 3:
						Props.rocks(s, at, s.rng.randf_range(0.3, 0.6), 3, REEF.lightened(0.12))
					else:
						_coral(at, s.rng.randf_range(0.8, 1.7), c)
	for i in 46:
		var at := Vector3(s.rng.randf_range(-19, 19), 0, s.rng.randf_range(8, 74))
		s.layer = Sculpt.Layer.SWAY
		s.sway(0.1, 0.0, 0.8)
		Props.grass_tuft(s, at, s.rng.randf_range(0.3, 0.6), WEED.lightened(0.12), 3)
		s.sway(0.0)
		s.layer = Sculpt.Layer.SOLID
	# Old wrecks, and the bones of something far bigger than a whale.
	Props.longship(s, Vector3(15.4, 0.5, 54), 8, 11.0, RAIDER_RED, Props.BONE, true, Vector2(3, -18))
	for i in 7:
		for side: float in [-1.0, 1.0]:
			var rz := 49.0 - i * 3.0
			var high := 6.6 - absf(i - 3.0) * 0.8
			s.tube([Vector3(-15.6 + side * 3.4, -0.4, rz), Vector3(-15.6 + side * 3.9, high * 0.55, rz - 0.4), Vector3(-15.6 + side * 2.4, high * 0.92, rz - 0.9), Vector3(-15.6 + side * 0.3, high, rz - 1.2)], 0.34, 0.1, Props.BONE, 6)
	# Two masts lean together over the way into the cove, hung with nets and lanterns.
	for side: float in [-1.0, 1.0]:
		for i in 6:
			Props.rock(s, Vector3(side * (9.6 + i * 2.1), -0.4, 4.6 + s.rng.randf_range(-0.5, 0.5)), 2.5, CLIFF, 1.5 + s.rng.randf() * 0.5)
		s.tube([Vector3(side * 8.0, -0.3, 5.4), Vector3(side * 3.6, 6.0, 5.0), Vector3(side * -1.0, 11.2, 4.6)], 0.36, 0.18, Props.WOOD, 7)
		_net(Vector3(side * 7.6, 0.8, 5.4), Vector3(side * 2.6, 7.4, 5.0), 3.0)
	Props.lantern_string(s, Vector3(-6.0, 3.0, 5.4), Vector3(6.0, 3.0, 5.4), 5, -2.0)
	s.commit(root, 0.6)
	for p: Vector3 in [Vector3(-11, 1.4, 58), Vector3(11, 1.4, 33), Vector3(-13, 1.4, 18)]:
		Scenery.lamp(root, p, TIDE_GLOW, 1.6, 13.0, 0.0)
	Scenery.lamp(root, Vector3(0, 4.4, 6.5), Props.LANTERN, 2.0, 11.0, 0.0)
	Scenery.mist(root, Vector3(-24, 0.8, 40), Vector3(18, 1.0, 72), 15, Color(0.7, 0.85, 0.88, 0.16), Vector2(6, 11))
	# Spray blows off the breakers.
	Scenery.motes(root, Vector3(-19, 1.8, 42), Vector3(8, 2.6, 70), 90, {"color": Color(0.9, 0.98, 1.0, 0.75), "travel": Vector3(6.0, 1.4, -1.0), "wander": 0.9, "life": 3.2, "size": Vector2(0.04, 0.11), "hard": 0.4})


func _stack(at: Vector3, wide: float) -> void:
	var high := wide * s.rng.randf_range(2.6, 3.8)
	var c := CLIFF.lightened(0.04)
	var start := s.rng.randf() * TAU
	# Four scanned cliff faces back to back make one weathered pillar of rock.
	var real := Vector3(10.21, 10.52, 5.25)
	for i in 4:
		var a := start + TAU * i / 4.0 + s.rng.randf_range(-0.2, 0.2)
		var out := Vector3(sin(a), 0, cos(a))
		var tall := high * s.rng.randf_range(0.86, 1.06)
		var b := Basis(Vector3.UP, a) * Basis.from_scale(Vector3(wide * 2.0, tall, wide * 0.95) / real)
		s.place(&"cliff_tall", 0, Transform3D(b, at + out * wide * 0.42 - Vector3(0, tall * 0.03, 0)), Color(s.vary(c, 0.08), 0.8))
	for i in 6:
		var a := s.rng.randf() * TAU
		Props.rock(s, at + Vector3(cos(a) * wide * 1.02, 0, sin(a) * wide * 1.02), wide * s.rng.randf_range(0.2, 0.42), REEF.lightened(0.04), 0.8)
	var turf := Color(TURF.darkened(0.1), 2.0 + Sculpt.Stuff.LAND)
	s.lathe([Vector2(wide * 0.8, 0), Vector2(wide * 0.55, 0.3), Vector2(0, 0.55)], at + Vector3(0, high * 0.8, 0), turf, 12)
	for i in 5:
		var a := TAU * i / 5.0
		s.begin(at + Vector3(cos(a) * wide * 0.95, high * 0.5, sin(a) * wide * 0.95), -rad_to_deg(a) + 90.0)
		Props.hanging(s, Vector3.ZERO, high * 0.3, 5, 0.5, WEED)
		s.end()


func _anemone(at: Vector3, size: float, color: Color) -> void:
	s.cyl(0.2 * size, 0.16 * size, 0.24 * size, at, color.darkened(0.45), 6)
	s.layer = Sculpt.Layer.GLOW
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		s.tri(at + d.rotated(Vector3.UP, 0.4) * 0.1 * size + Vector3(0, 0.22 * size, 0), at + d.rotated(Vector3.UP, -0.4) * 0.1 * size + Vector3(0, 0.22 * size, 0), at + d * 0.42 * size + Vector3(0, 0.55 * size, 0), color.darkened(0.25))
		s.tri(at + d.rotated(Vector3.UP, -0.4) * 0.1 * size + Vector3(0, 0.22 * size, 0), at + d.rotated(Vector3.UP, 0.4) * 0.1 * size + Vector3(0, 0.22 * size, 0), at + d * 0.42 * size + Vector3(0, 0.55 * size, 0), color.darkened(0.25))
	s.layer = Sculpt.Layer.SOLID


## A fan of branching coral.
func _coral(at: Vector3, size: float, color: Color) -> void:
	var turn := s.rng.randf() * 180.0
	s.begin(at, turn, size)
	for i in 5:
		var a := deg_to_rad(-56.0 + i * 28.0)
		var tip := Vector3(sin(a) * 0.7, cos(a) * 0.95, 0.1 * (i % 2))
		s.tube([Vector3.ZERO, tip * 0.55, tip], 0.09, 0.05, color.darkened(0.12), 4)
		s.tube([tip * 0.55, tip * 0.8 + Vector3(0.16 * (1 - 2 * (i % 2)), 0.12, 0)], 0.06, 0.03, color.lightened(0.1), 4)
	s.end()


func _starfish(at: Vector3, size: float, color: Color) -> void:
	var o := s.rng.randf() * TAU
	for i in 5:
		var a := o + TAU * i / 5.0
		var tip := at + Vector3(cos(a) * size, 0.04, sin(a) * size)
		var l := at + Vector3(cos(a - 0.6) * size * 0.35, 0.05, sin(a - 0.6) * size * 0.35)
		var r := at + Vector3(cos(a + 0.6) * size * 0.35, 0.05, sin(a + 0.6) * size * 0.35)
		s.tri(at + Vector3(0, 0.1, 0), tip, l, color)
		s.tri(at + Vector3(0, 0.1, 0), r, tip, color.darkened(0.15))


## A fishing net hanging from the line a-b.
func _net(a: Vector3, b: Vector3, drop: float) -> void:
	for i in 7:
		var p := a.lerp(b, i / 6.0)
		s.tube([p, p + Vector3(0.1, -minf(drop, p.y - 0.1), 0.1)], 0.02, 0.02, Props.ROPE, 3)
	for k in 4:
		var y := -drop * (k + 0.5) / 4.0
		s.tube([Vector3(a.x, maxf(a.y + y, 0.1), a.z), a.lerp(b, 0.5) + Vector3(0, y - 0.25, 0), b + Vector3(0, y, 0)], 0.02, 0.02, Props.ROPE, 3)


# ------------------------------------------------------------ Watcher's Headland

func _turf_color(x: float, z: float) -> Color:
	var c := TURF.lerp(Color(0.5, 0.46, 0.2), Scenery.blotch(x, z, 7.0) * 0.7)
	# Heather in drifts, and a worn path down the middle.
	c = c.lerp(Color(0.36, 0.28, 0.27), smoothstep(0.62, 0.86, Scenery.blotch(x + 90.0, z + 20.0, 6.0)) * 0.5)
	return c.lerp(MUD, smoothstep(3.6, 1.8, absf(x - 1.6 * sin(z * 0.11))) * 0.85)


func _headland(first: bool) -> void:
	var top := SaltgraveStarts.RAMP_TOP_Z
	var foot := SaltgraveStarts.RAMP_FOOT_Z
	var ramp := func(z: float) -> float: return clampf((z - foot) / (top - foot), 0.0, 1.0) * LAND
	s = Sculpt.new(130)
	s.floor_dark = 0.0
	s.ground(Rect2(-21.5, top, 43, 78.5 - top), 2.0, func(x: float, _z: float) -> float: return LAND - 0.7 * smoothstep(-20.4, -21.5, x), _turf_color)
	s.ground(Rect2(-7.5, 4, 15, top - 4), 1.8, func(_x: float, z: float) -> float: return ramp.call(z), func(x: float, z: float) -> Color:
		return _turf_color(x, z).lerp(SaltgraveScenery.SAND, smoothstep(16.0, 6.0, z)))
	for side: float in [-1.0, 1.0]:
		s.ground(Rect2(8.8 if side > 0 else -21.5, 5.5, 12.7, top - 5.5), 2.4, func(x: float, z: float) -> float:
			# The edge toward the ramp rolls over into the cliff instead of ending like a sheet of card.
			var over := 1.0 - smoothstep(8.8, 12.4, absf(x)) if absf(x) < 13.0 else 0.0
			return LAND + (4.4 * smoothstep(top, 10.0, z) * smoothstep(-21.5, -15.0, x) + 0.25 * sin(x * 0.9 + z)) * (1.0 - over) - 1.6 * over * over, _turf_color)
	s.commit(root, 0.1, 1.8, false)
	s = Sculpt.new(131)
	for side: float in [-1.0, 1.0]:
		Props.cliff(s, Vector3(side * 7.4, 0, top + 0.5), Vector3(side * 7.4, 0, 4.0), 7.4, Vector3(-side, 0, 0), CLIFF, SaltgraveScenery.HEATH, 1.3, 2.4)
		s.begin(Vector3(0, LAND, 0))
		Props.fence(s, Vector3(side * 8.0, 0, top + 0.2), Vector3(side * 20, 0, top + 0.2), 1.1)
		s.end()
	# Steps cut into the ramp, with a rope rail.
	for i in 13:
		var z := foot + 1.0 + i * 1.55
		s.box(Vector3(5.4, 0.16, 0.45), Vector3(1.6 * sin(z * 0.11), float(ramp.call(z)) + 0.01, z), s.vary(Props.PALE_WOOD.darkened(0.2), 0.15), Vector3(0, s.rng.randf_range(-5, 5), 0))
	for side: float in [-1.0, 1.0]:
		var rail: Array = []
		for i in 6:
			var z := foot + 0.6 + i * 4.0
			var p := Vector3(side * 5.8, ramp.call(z), z)
			s.cyl(0.11, 0.09, 1.3, p, Props.DARK_WOOD, 5)
			rail.append(p + Vector3(0, 1.15, 0))
		s.tube(rail, 0.035, 0.035, Props.ROPE, 4)
	# The sea cliff under the western edge.
	Props.cliff(s, Vector3(-21.0, -0.5, 134.0 if not first else 79.0), Vector3(-21.0, -0.5, 4.0), 6.2, Vector3(-1, 0, 0), CLIFF, SaltgraveScenery.HEATH, 0.6, 1.0)
	s.begin(Vector3(0, LAND, 0))
	for r in SaltgraveStarts.BOULDERS:
		Props.rock(s, Vector3(r.x, -0.3, r.y), r.z, CLIFF.lightened(0.08), 1.0)
		Props.rocks(s, Vector3(r.x + 1.6, 0, r.y + 1.2), r.z * 0.35, 3, CLIFF.lightened(0.05))
	_watchtower(Vector3(13, 0, 33))
	_beacon(Vector3(-15, 0, 48))
	Props.tent(s, Vector3(15.4, 0, 56), -80, RAIDER_RED, Color(0.62, 0.55, 0.42))
	Props.tent(s, Vector3(15.8, 0, 62.4), -100, Color(0.22, 0.34, 0.38), Color(0.62, 0.55, 0.42))
	Props.campfire(s, Vector3(11.4, 0, 59.4))
	Props.weapon_rack(s, Vector3(17.6, 0, 50.4), -90)
	Props.bench(s, Vector3(9.6, 0, 61.6), 35)
	for p: Vector3 in [Vector3(17.8, 0, 46.6), Vector3(17.2, 0, 45.2), Vector3(16.6, 0, 37.4)]:
		Props.barrel(s, p)
	Props.crate(s, Vector3(18.4, 0, 48.0), 1.0, 14)
	for p: Array in [[Vector3(-7.6, 0, 66), 0], [Vector3(7.6, 0, 66), 0], [Vector3(-8.4, 0, 31), 20], [Vector3(8.4, 0, 31), -20]]:
		Props.banner_pole(s, p[0], p[1], RAIDER_RED, Props.BONE, 7, 5.6)
	Props.standing_stone(s, Vector3(-16.4, 0, 66), 5.4, 1.8, Props.STONE.lightened(0.05), "vows", SaltgraveScenery.TIDE, 80, Vector2(3, 6))
	# Skulls on stakes warn you off.
	for x: float in [-6.4, 6.4]:
		s.cyl(0.06, 0.05, 2.2, Vector3(x, 0, 57), Props.DARK_WOOD, 5)
		Props.skull(s, Vector3(x, 2.15, 57), x * 4.0, 1.4)
	if first:
		_ridge(78.5, 21.5)
	for i in 12:
		var at := Vector3(s.rng.randf_range(-19, 19), 0, s.rng.randf_range(31, 75))
		if absf(at.x) > 6.5 and Vector2(at.x - 13, at.z - 33).length() > 4.0:
			Props.bush(s, at, s.rng.randf_range(0.4, 0.8), Color(0.42, 0.44, 0.18))
	s.end()
	s.commit(root, 0.1)
	Scenery.lamp(root, Vector3(-15, LAND + 4.0, 48), Props.FIRE, 3.4, 17.0)
	Scenery.lamp(root, Vector3(11.4, LAND + 1.4, 59.4), Props.FIRE, 2.4, 10.0)
	Scenery.embers(root, Vector3(-15, LAND + 3.6, 48))
	Scenery.embers(root, Vector3(11.4, LAND + 0.6, 59.4))
	Scenery.smoke(root, Vector3(-15, LAND + 5.0, 48), Color(0.36, 0.3, 0.32, 0.4), 9.0)
	Scenery.grass(root, Rect2(-20, 28, 40, 50), 4.5, func(x: float, z: float) -> bool: return absf(x - 1.6 * sin(z * 0.11)) > 2.8 and Vector2(x - 13, z - 33).length() > 3.2, Color(0.5, 0.56, 0.24), 31, 0.5, func(_x: float, _z: float) -> float: return LAND)
	Scenery.birds(root, Vector3(-20, LAND + 7.0, 46), 13.0, 7, Color(0.92, 0.93, 0.95), 20.0)


## The hillside that closes the headland off behind you, with a few wind-bent pines.
func _ridge(z: float, half_width: float) -> void:
	Props.cliff(s, Vector3(-half_width, 0, z), Vector3(half_width, 0, z), 5.0, Vector3(0, 0, -1), CLIFF, SaltgraveScenery.HEATH, 2.4)
	for i in 7:
		Props.pine(s, Vector3(-half_width + 3.0 + i * half_width * 0.28, 5.2, z + 4.0 + s.rng.randf() * 2.0), s.rng.randf_range(4.5, 7.5))


func _watchtower(at: Vector3) -> void:
	s.begin(at)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.tube([Vector3(x * 1.9, 0, z * 1.9), Vector3(x * 1.35, 7.0, z * 1.35), Vector3(x * 1.35, 10.0, z * 1.35)], 0.2, 0.15, Props.DARK_WOOD, 6)
		s.tube([Vector3(x * 1.8, 0.8, -1.8), Vector3(x * 1.4, 6.2, 1.4)], 0.1, 0.1, Props.WOOD, 4)
		s.tube([Vector3(-1.8, 0.8, x * 1.8), Vector3(1.4, 6.2, x * 1.4)], 0.1, 0.1, Props.WOOD, 4)
	for i in 7:
		s.box(Vector3(3.9, 0.14, 0.52), Vector3(0, 7.0, -1.68 + i * 0.56), s.vary(Props.WOOD, 0.14))
	for turn: float in [0.0, 90.0, 180.0, 270.0]:
		s.begin(Vector3(0, 7.0, 0), turn)
		s.box(Vector3(3.7, 0.12, 0.1), Vector3(0, 1.0, 1.8), Props.PALE_WOOD)
		Props.shield(s, Vector3(-0.8, 0.6, 1.92), 0.46, RAIDER_RED, Props.BONE)
		Props.shield(s, Vector3(0.8, 0.6, 1.92), 0.46, Color(0.2, 0.32, 0.36), Props.BONE)
		s.tri(Vector3(-2.3, 3.0, 2.3), Vector3(2.3, 3.0, 2.3), Vector3(0, 5.2, 0), s.vary(Color(0.46, 0.38, 0.22), 0.1))
		s.tri(Vector3(2.3, 3.0, 2.3), Vector3(-2.3, 3.0, 2.3), Vector3(0, 5.2, 0), Color(0.24, 0.2, 0.14))
		s.end()
	for i in 14:
		s.box(Vector3(0.7, 0.07, 0.1), Vector3(-1.2, 0.5 + i * 0.48, 1.95 - i * 0.035), Props.PALE_WOOD)
	s.end()


func _beacon(at: Vector3) -> void:
	s.begin(at)
	s.cyl(1.7, 1.3, 1.2, Vector3.ZERO, CLIFF.lightened(0.05), 9)
	s.cyl(0.9, 1.35, 0.8, Vector3(0, 1.2, 0), Color(0.16, 0.16, 0.18), 9)
	for i in 9:
		var a := TAU * i / 9.0
		s.tube([Vector3(cos(a) * 1.0, 1.7, sin(a) * 1.0), Vector3(cos(a + 0.5) * 0.12, 3.5, sin(a + 0.5) * 0.12)], 0.13, 0.09, Props.DARK_WOOD, 5)
	Props.flame(s, Vector3(0, 2.0, 0), 3.0)
	s.end()


# ------------------------------------------------------------ The Drowned Longship

## Half the ship's width at height `v` (0 keel, 1 rail) and place `t` (0 broken bow, 1 stern).
func _hull_width(t: float, v: float) -> float:
	var taper := sqrt(maxf(1.0 - pow(maxf(t - 0.72, 0.0) / 0.3, 2.0), 0.0))
	return lerpf(8.5, 14.7, pow(v, 0.55)) * taper


func _ship() -> void:
	var stations := 22
	var strakes := 7
	var bow_z := 89.0
	var length := 62.0
	var high := func(t: float, v: float) -> float:
		return lerpf(-1.6, DECK + 1.5, v) + pow(maxf(t - 0.66, 0.0) / 0.34, 2.2) * 6.5 * v
	s = Sculpt.new(140)
	# Overlapping planks, some missing, on both sides.
	for i in stations:
		var t0 := float(i) / stations
		var t1 := float(i + 1) / stations
		for k in strakes:
			if s.rng.randf() < (0.4 if i < 2 else 0.05):
				continue
			var v0 := float(k) / strakes
			var v1 := float(k + 1) / strakes
			var c := s.vary(HULL.lightened(0.05 * (k % 2)), 0.12)
			if k <= 2:
				c = c.lerp(WEED.darkened(0.3), 0.45)
			for side: float in [-1.0, 1.0]:
				var out := 0.1 * (k % 2)
				var a := Vector3(side * (_hull_width(t0, v0) + out), high.call(t0, v0), bow_z + t0 * length)
				var b := Vector3(side * (_hull_width(t1, v0) + out), high.call(t1, v0), bow_z + t1 * length)
				var d := Vector3(side * (_hull_width(t0, v1) + out + 0.12), high.call(t0, v1), bow_z + t0 * length)
				var e := Vector3(side * (_hull_width(t1, v1) + out + 0.12), high.call(t1, v1), bow_z + t1 * length)
				s.quad(a, b, e, d, c)
				s.quad(b, a, d, e, c.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		var rail: Array = []
		for i in range(1, stations + 1):
			var t := float(i) / stations
			rail.append(Vector3(side * (_hull_width(t, 1.0) + 0.1), float(high.call(t, 1.0)) + 0.08, bow_z + t * length))
		s.tube(rail, 0.24, 0.2, Props.WOOD.darkened(0.1), 5)
		# Shields and broken oars.
		for i in 14:
			var z := 94.0 + i * 3.0
			var t := (z - bow_z) / length
			var x := side * (_hull_width(t, 1.0) + 0.4)
			if i % 5 != 3:
				Props.shield(s, Vector3(x, float(high.call(t, 1.0)) - 0.5, z), 0.95, [Color(0.16, 0.34, 0.34), RAIDER_RED, Color(0.42, 0.4, 0.3)][i % 3], Props.BONE.darkened(0.2), Vector3(0, 90.0 * side, 0))
			if i % 3 == 0:
				s.tube([Vector3(x, DECK + 0.4, z + 1.5), Vector3(x + side * 6.0, -0.4, z + 0.6)], 0.13, 0.11, Props.PALE_WOOD.darkened(0.3), 5)
	# Ribs bared where the bow tore away.
	for z: float in [87.4, 88.8, 90.2]:
		for side: float in [-1.0, 1.0]:
			s.tube([Vector3(0, -1.6, z), Vector3(side * 9.0, -1.0, z), Vector3(side * 13.2, 1.4, z), Vector3(side * 14.4, DECK + s.rng.randf_range(0.6, 3.0), z)], 0.34, 0.16, Props.DARK_WOOD, 6)
	# The deck: wide planks, jagged at the broken end. The cargo hides the middle.
	var x := -14.0
	while x < 14.0:
		var w := s.rng.randf_range(0.7, 1.1)
		var z0 := 90.0 - s.rng.randf_range(0.0, 1.8)
		while z0 < 143.0:
			var l := minf(s.rng.randf_range(5.0, 9.0), 143.0 - z0)
			s.box(Vector3(w - 0.05, 0.16, l - 0.05), Vector3(x + w * 0.5, DECK - 0.08, z0 + l * 0.5), s.vary(Color(0.36, 0.31, 0.25), 0.16))
			z0 += maxf(l, 0.5)
		x += w
	s.box(Vector3(27, 0.2, 50), Vector3(0, DECK - 0.3, 116), HULL.darkened(0.5))
	s.begin(Vector3(0, DECK, 0))
	_ship_cargo()
	# The stern: a curling tail post, a steersman's stand and the captain's great seat.
	s.tube([Vector3(0, -3, 151.4), Vector3(0, 3, 152.6), Vector3(0, 8.5, 152.0), Vector3(0, 13, 149.6), Vector3(0, 15.4, 146.8), Vector3(0, 14.8, 144.6), Vector3(0, 13.4, 145.2)], 0.75, 0.28, Props.DARK_WOOD.lightened(0.05), 8)
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(6.4, 2.4, 0.3), Vector3(side * 7.0, 1.2, 140.8), Props.WOOD.darkened(0.15))
		_ship_lantern(Vector3(side * 5.2, 0, 139.6))
		_ship_lantern(Vector3(side * 13.2, 0, 121))
		_ship_lantern(Vector3(side * 13.2, 0, 101))
		Props.barrel(s, Vector3(side * 12.6, 0, 131), 1.1)
		Props.rope_coil(s, Vector3(side * 11.8, 0, 128.4), 0.7)
	Props.sarcophagus(s, Vector3(0, 0, 138.6), 90, Color(0.34, 0.36, 0.36), GHOST, true)
	for i in 14:
		s.begin(Vector3((-1.0 if i % 2 == 0 else 1.0) * 14.3, 1.3, 95 + i * 3.1), 90)
		Props.hanging(s, Vector3.ZERO, s.rng.randf_range(0.7, 1.3), 6, 0.9, WEED)
		s.end()
	for p: Vector3 in [Vector3(-11.4, 0, 97), Vector3(10.6, 0, 125), Vector3(-7, 0, 127)]:
		Props.bones(s, p, 8, 1.0)
	s.end()
	# The bow that snapped off lies on the reef: a dragon's head taller than a house.
	s.begin(Vector3(-13.5, -0.6, 72.5), 38.0, 1.0, Vector2(-14, 10))
	s.tube([Vector3(0, -1, 8.0), Vector3(0, 1.6, 4.4), Vector3(0, 4.6, 1.4), Vector3(0, 8.0, 0.4)], 1.7, 1.0, HULL.lightened(0.08), 8)
	for i in 5:
		s.box(Vector3(3.0 - i * 0.3, 0.5, 0.4), Vector3(0, 0.6 + i * 1.5, 5.2 - i * 1.1), Props.BRONZE.darkened(0.2), Vector3(-35, 0, 0))
	s.begin(Vector3(0, 7.8, 0.3), 90.0)
	Props.dragon_head(s, Vector3.ZERO, 1.0, 5.2, HULL.lightened(0.12))
	s.end()
	s.end()
	s.commit(root, 0.55)
	Scenery.lamp(root, Vector3(0, DECK + 5.0, 135), GHOST, 3.0, 17.0, 0.0)
	for side: float in [-1.0, 1.0]:
		Scenery.lamp(root, Vector3(side * 10.5, DECK + 3.4, 121), GHOST, 2.4, 13.0, 0.0)
		Scenery.lamp(root, Vector3(side * 10.5, DECK + 3.4, 101), GHOST, 2.4, 13.0, 0.0)
	Scenery.fireflies(root, Vector3(0, DECK + 2.4, 114), Vector3(26, 4, 46), 60, GHOST)
	Scenery.mist(root, Vector3(0, DECK + 0.5, 114), Vector3(24, 0.5, 44), 12, Color(0.4, 0.85, 0.7, 0.08), Vector2(4, 8))
	Scenery.mist(root, Vector3(0, 0.6, 112), Vector3(60, 1.0, 70), 18, Color(0.5, 0.75, 0.75, 0.15), Vector2(7, 12))


## The wall of cargo down the middle, and the broken mast with its ghostly sail.
func _ship_cargo() -> void:
	for row in 9:
		var z := 102.6 + row * 2.75
		var y := 0.0
		for k in 3:
			var size := s.rng.randf_range(1.7, 2.1) - k * 0.2
			if k == 2 and row % 3 == 1:
				continue
			for x: float in [-1.75, 0.2, 1.85]:
				Props.crate(s, Vector3(x + s.rng.randf_range(-0.15, 0.15), y, z + s.rng.randf_range(-0.2, 0.2)), size, s.rng.randf_range(-9, 9), Props.WOOD.darkened(s.rng.randf() * 0.3))
			y += size
		if row % 2 == 0:
			for side: float in [-1.0, 1.0]:
				Props.barrel(s, Vector3(side * 3.0, 0, z + 1.4), 1.2)
	# Nets hold it all down.
	for side: float in [-1.0, 1.0]:
		_net(Vector3(side * 3.0, 5.0, 104), Vector3(side * 3.0, 5.0, 111), 4.6)
		_net(Vector3(side * 3.0, 5.0, 116), Vector3(side * 3.0, 5.0, 124), 4.6)
	s.tube([Vector3(0, 0, 113), Vector3(0.2, 9, 113.2), Vector3(0.7, 19, 114)], 0.85, 0.5, Props.WOOD, 9)
	s.tube([Vector3(-11, 16.6, 115.4), Vector3(0.6, 17.6, 113.9), Vector3(12, 15.0, 113.2)], 0.32, 0.26, Props.WOOD, 6)
	for x: float in [-13.6, 13.6]:
		for z: float in [104.0, 123.0]:
			s.tube([Vector3(0.6, 17.4, 114), Vector3(x, 1.4, z)], 0.05, 0.05, Props.ROPE, 3)
	# The sail, in rags, with a drowned face stitched on it.
	s.layer = Sculpt.Layer.SWAY
	s.sway(0.8, 16.0, -9.0)
	var cols := 12
	var rows := 6
	var at := func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(-10.6, 11.4, u), lerpf(16.4, 15.4, u) - v * 8.6, 114.2 + sin(u * PI) * sin(v * 2.6) * 2.2)
	for i in cols:
		for j in rows:
			if s.rng.randf() < 0.08 + 0.09 * j:
				continue
			var c := Color(0.32, 0.46, 0.42) if i % 2 == 0 else Color(0.56, 0.6, 0.52)
			var u0 := float(i) / cols
			var u1 := float(i + 1) / cols
			var v0 := float(j) / rows
			var v1 := float(j + 1) / rows
			s.quad(at.call(u0, v1), at.call(u1, v1), at.call(u1, v0), at.call(u0, v0), s.vary(c, 0.08))
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID


func _ship_lantern(at: Vector3) -> void:
	Props.lantern_post(s, at, 90.0 if at.x < 0.0 else -90.0, GHOST)


# ------------------------------------------------------------ Raiders' War Camp

func _camp() -> void:
	s = Sculpt.new(150)
	s.floor_dark = 0.0
	s.ground(Rect2(-25, 78, 50, 55), 2.0, func(x: float, _z: float) -> float: return LAND - 0.7 * smoothstep(-24.2, -25.0, x), func(x: float, z: float) -> Color:
		var ring := absf(Vector2(x * 0.9, z - 102.0).length() - 11.0)
		return _turf_color(x + 60.0, z).lerp(MUD, clampf(maxf(smoothstep(6.5, 2.0, ring), smoothstep(5.0, 2.5, absf(x)) * float(z < 92.0 or z > 113.0)) * 0.9, 0.0, 1.0)))
	s.commit(root, 0.15, 1.8, false)
	s = Sculpt.new(151)
	s.begin(Vector3(0, LAND, 0))
	Props.palisade(s, Vector3(-24.6, 0, 78), Vector3(-24.6, 0, 132.6), 3.6)
	Props.palisade(s, Vector3(24.6, 0, 78), Vector3(24.6, 0, 132.6), 3.6)
	Props.palisade(s, Vector3(-24.6, 0, 132.8), Vector3(24.6, 0, 132.8), 3.6)
	for side: float in [-1.0, 1.0]:
		Props.palisade(s, Vector3(minf(side * 6.4, side * 24.6), 0, 78), Vector3(maxf(side * 6.4, side * 24.6), 0, 78), 4.2)
		_gate_tower(Vector3(side * 6.8, 0, 78.4))
		Props.banner_pole(s, Vector3(side * 9.4, 0, 81.0), 0, RAIDER_RED, Props.BONE, 7, 6.4)
	# The chieftain's tent, with a dragon over the door.
	Props.tent(s, Vector3(0, 0, 102), 0, RAIDER_RED, Color(0.72, 0.62, 0.42), Vector3(8.0, 6.0, 8.0))
	Props.dragon_head(s, Vector3(0, 6.0, 106.0), 1.0, 1.5, Props.BRONZE)
	for side: float in [-1.0, 1.0]:
		Props.weapon_rack(s, Vector3(side * 5.2, 0, 107.8), side * 20.0)
		Props.banner_pole(s, Vector3(side * 3.4, 0, 108.4), 0, Color(0.16, 0.3, 0.34), Props.BONE, 7, 5.4)
	for p: Array in [[Vector3(-10.5, 0, 128), 160], [Vector3(11.5, 0, 127.4), 200], [Vector3(20.4, 0, 124.5), -100], [Vector3(-20.6, 0, 126), 95], [Vector3(20.8, 0, 101.4), -85], [Vector3(-20.6, 0, 103.6), 90], [Vector3(-11, 0, 82.6), 10], [Vector3(12.4, 0, 82.4), -15]]:
		Props.tent(s, p[0], p[1], RAIDER_RED if s.rng.randf() < 0.55 else Color(0.24, 0.36, 0.38), Color(0.62, 0.55, 0.42))
	for p: Vector3 in [Vector3(-10, 0, 104), Vector3(10, 0, 101), Vector3(4.6, 0, 120), Vector3(-6, 0, 86)]:
		Props.campfire(s, p)
	_cauldron(Vector3(-4.8, 0, 121))
	Props.cart(s, Vector3(16.4, 0, 131), 30)
	Props.cart(s, Vector3(-21.6, 0, 84), 100)
	# Plunder by the big tent.
	for p: Array in [[Vector3(5.6, 0, 98), 1.1], [Vector3(6.6, 0, 97.2), 0.9], [Vector3(-6.0, 0, 98.4), 1.0], [Vector3(14.6, 0, 121), 1.0], [Vector3(-14.4, 0, 122), 1.1]]:
		Props.crate(s, p[0], p[1], s.rng.randf() * 40.0)
	for i in 10:
		Props.barrel(s, Vector3(s.rng.randf_range(-22, 22), 0, 130.6 if i % 2 == 0 else 80.4) + Vector3(0, 0, s.rng.randf_range(-0.4, 0.4)))
	for p: Vector3 in [Vector3(7.4, 0, 105), Vector3(-7.4, 0, 100.4), Vector3(2.0, 0, 122.6)]:
		Props.bench(s, p, s.rng.randf() * 180.0)
	Props.fish_rack(s, Vector3(-14, 0, 131), 0)
	Props.woodpile(s, Vector3(22.8, 0, 107), 90)
	for i in 3:
		Props.archery_target(s, Vector3(23.2, 0, 94 + i * 3.0), -90)
	_ridge(134.0, 26.0)
	s.end()
	s.commit(root, 0.15)
	for p: Vector3 in [Vector3(-10, 0, 104), Vector3(10, 0, 101), Vector3(4.6, 0, 120), Vector3(-6, 0, 86)]:
		var at := p + Vector3(0, LAND, 0)
		Scenery.lamp(root, at + Vector3(0, 1.4, 0), Props.FIRE, 2.6, 12.0)
		Scenery.embers(root, at + Vector3(0, 0.6, 0))
	Scenery.smoke(root, Vector3(-10, LAND + 1.4, 104), Color(0.34, 0.3, 0.32, 0.4), 8.0)
	Scenery.smoke(root, Vector3(4.6, LAND + 1.4, 120), Color(0.34, 0.3, 0.32, 0.4), 8.0)
	Scenery.grass(root, Rect2(-24, 79, 48, 53), 2.2, func(x: float, z: float) -> bool: return absf(Vector2(x * 0.9, z - 102.0).length() - 11.0) > 5.0 and absf(x) > 4.6, Color(0.5, 0.54, 0.24), 33, 0.45, func(_x: float, _z: float) -> float: return LAND)


func _gate_tower(at: Vector3) -> void:
	s.begin(at)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.9, 0.9]:
			s.cyl(0.2, 0.16, 7.4, Vector3(x, 0, z), Props.DARK_WOOD, 6)
	for y: float in [2.0, 4.6]:
		s.box(Vector3(2.4, 0.2, 2.4), Vector3(0, y, 0), Props.WOOD)
	for turn: float in [0.0, 90.0, 180.0, 270.0]:
		s.begin(Vector3(0, 4.6, 0), turn)
		s.box(Vector3(2.4, 0.8, 0.12), Vector3(0, 0.5, 1.1), Props.WOOD.darkened(0.2))
		s.tri(Vector3(-1.6, 2.7, 1.6), Vector3(1.6, 2.7, 1.6), Vector3(0, 4.3, 0), s.vary(RAIDER_RED, 0.1))
		s.tri(Vector3(1.6, 2.7, 1.6), Vector3(-1.6, 2.7, 1.6), Vector3(0, 4.3, 0), RAIDER_RED.darkened(0.6))
		s.end()
	s.end()


func _cauldron(at: Vector3) -> void:
	Props.campfire(s, at)
	for i in 3:
		var a := TAU * i / 3.0
		s.tube([at + Vector3(cos(a) * 1.5, 0, sin(a) * 1.5), at + Vector3(0, 3.0, 0)], 0.09, 0.07, Props.DARK_WOOD, 5)
	s.lathe([Vector2(0.2, 0), Vector2(0.85, 0.35), Vector2(0.95, 0.8), Vector2(0.75, 1.1), Vector2(0.85, 1.2)], at + Vector3(0, 0.75, 0), Color(0.15, 0.15, 0.17), 9)
	s.layer = Sculpt.Layer.GLOW
	s.cyl(0.72, 0.72, 0.03, at + Vector3(0, 1.8, 0), Color(0.55, 0.9, 0.3).darkened(0.3), 9)
	s.layer = Sculpt.Layer.SOLID


# ------------------------------------------------------------ moving parts (locks and gates)

## The gangplank, standing up until the bell rings. Its foot is the turning point.
static func gangplank(gate: Node3D, length: float) -> Node3D:
	var door := Node3D.new()
	gate.add_child(door)
	var b := Sculpt.new(160)
	b.floor_dark = 0.0
	for i in 9:
		b.box(Vector3(0.74, length, 0.14), Vector3(-3.1 + i * 0.775, length * 0.5, -0.07), b.vary(Props.WOOD, 0.16))
	for i in 8:
		b.box(Vector3(7.0, 0.2, 0.1), Vector3(0, 0.9 + i * 1.75, 0.04), Props.PALE_WOOD.darkened(0.1))
	# Hoisting ropes hold it up until the bell rings. The raiders' mark is painted across the planks.
	var ropes := Node3D.new()
	gate.add_child(ropes)
	var h := Sculpt.new(159)
	for x: float in [-2.9, 2.9]:
		h.tube([Vector3(x, length - 0.6, 0.1), Vector3(x * 1.5, length * 0.45, 5.0), Vector3(x * 4.6, 1.4, 9.0)], 0.07, 0.07, Props.ROPE, 4)
	h.commit(ropes)
	(gate as RouteGate).opened.connect(ropes.hide)
	Props.shield(b, Vector3(0, length * 0.62, 0.12), 2.1, Color(0.16, 0.34, 0.34), Props.BONE)
	Props.shield(b, Vector3(0, length * 0.62, -0.26), 2.1, Color(0.16, 0.34, 0.34), Props.BONE, Vector3(0, 180, 0))
	for i in 5:
		b.box(Vector3(7.2, 0.3, 0.16), Vector3(0, 1.4 + i * 2.9, -0.2), Props.DARK_WOOD.lightened(0.06))
	b.commit(door, 0.4)
	return door


## The ship's bell on its frame. It swings when the lock is done.
static func bell(sw: RouteSwitch) -> void:
	var b := Sculpt.new(161)
	for x: float in [-1.3, 1.3]:
		b.tube([Vector3(x * 1.25, 0, -1.6), Vector3(x, 3.6, -1.6)], 0.17, 0.13, Props.DARK_WOOD, 6)
	b.box(Vector3(3.2, 0.26, 0.26), Vector3(0, 3.6, -1.6), Props.DARK_WOOD)
	b.commit(sw, 0.4)
	var hung := Node3D.new()
	hung.position = Vector3(0, 3.4, -1.6)
	sw.add_child(hung)
	b = Sculpt.new(162)
	b.floor_dark = 0.0
	b.lathe([Vector2(0.92, -1.75), Vector2(0.72, -1.45), Vector2(0.55, -0.7), Vector2(0.42, -0.25), Vector2(0.0, 0)], Vector3.ZERO, Props.BRONZE.lightened(0.12), 11)
	b.ball(Vector3(0.2, 0.2, 0.2), Vector3(0, -1.75, 0), Color(0.2, 0.2, 0.2))
	b.commit(hung, 0.3)
	sw.finished.connect(func() -> void:
		var tw := hung.create_tween().set_trans(Tween.TRANS_SINE)
		for i in 6:
			tw.tween_property(hung, "rotation:x", (0.75 - i * 0.11) * (1.0 if i % 2 == 0 else -1.0), 0.42)
		tw.tween_property(hung, "rotation:x", 0.0, 0.4))


## The camp gate: sharpened logs that drop into the ground.
static func camp_gate(gate: Node3D) -> Node3D:
	var door := Node3D.new()
	gate.add_child(door)
	var b := Sculpt.new(163)
	b.floor_dark = 0.2
	Props.palisade(b, Vector3(-5.7, 0, 0), Vector3(5.7, 0, 0), 4.8, Props.WOOD.darkened(0.1))
	b.box(Vector3(11.4, 0.4, 0.8), Vector3(0, 1.4, 0), Props.DARK_WOOD)
	Props.shield(b, Vector3(0, 2.7, -0.5), 0.9, RAIDER_RED, Props.BONE, Vector3(0, 180, 0))
	Props.shield(b, Vector3(0, 2.7, 0.5), 0.9, RAIDER_RED, Props.BONE)
	b.commit(door)
	return door


## A cage with a villager inside. `side` is which edge of the camp it stands at. Once freed, the
## villager runs to the gate to help.
static func cage(sw: RouteSwitch, index: int, side: float, gate_at: Vector3) -> void:
	var mid := Vector3(side * 2.0, 0, 0)
	var b := Sculpt.new(164 + index)
	for y: float in [0.1, 2.9]:
		b.box(Vector3(2.8, 0.2, 2.8), mid + Vector3(0, y, 0), Props.DARK_WOOD)
	for i in 6:
		for f: float in [-1.0, 1.0]:
			var along := -1.2 + i * 0.48
			b.cyl(0.07, 0.07, 2.8, mid + Vector3(along, 0.1, f * 1.25), Props.WOOD, 5)
			if f * side > 0.0:
				b.cyl(0.07, 0.07, 2.8, mid + Vector3(f * 1.25, 0.1, along), Props.WOOD, 5)
	b.commit(sw)
	var front := Node3D.new()
	front.position = mid + Vector3(-side * 1.25, 0, -1.2)
	sw.add_child(front)
	b = Sculpt.new(168)
	for i in 6:
		b.cyl(0.07, 0.07, 2.7, Vector3(0, 0.15, i * 0.48), Props.WOOD.lightened(0.06), 5)
	for y: float in [0.8, 2.2]:
		b.box(Vector3(0.12, 0.16, 2.5), Vector3(0, y, 1.2), Props.DARK_WOOD)
	b.box(Vector3(0.2, 0.34, 0.3), Vector3(-side * 0.1, 1.5, 2.2), Props.BRONZE)
	b.commit(front)
	var cloths: Array[Color] = [Color(0.3, 0.42, 0.6), Color(0.6, 0.5, 0.24), Color(0.36, 0.5, 0.34), Color(0.52, 0.32, 0.5)]
	var villager := Node3D.new()
	villager.position = mid + Vector3(0, 0.2, 0)
	villager.rotation.y = side * PI * 0.5
	sw.add_child(villager)
	var figure := TraderFigure.new()
	villager.add_child(figure)
	figure.build(cloths[index % 4], Color(0.45, 0.3, 0.18))
	sw.finished.connect(func() -> void:
		var tw := villager.create_tween()
		tw.tween_property(front, "rotation:y", side * 1.9, 0.5).set_trans(Tween.TRANS_BACK)
		# Out of the cage, round the tents, then to a place beside the gate.
		var inward := villager.global_position + Vector3(-side * 6.0, 0, 0)
		var by_gate := gate_at + Vector3(-4.2 + index * 2.8, 0, 4.0)
		for stop: Vector3 in [inward, Vector3(side * 9.0, gate_at.y, 88.0), by_gate]:
			tw.tween_callback(func() -> void: villager.look_at(Vector3(stop.x, villager.global_position.y, stop.z)))
			tw.tween_property(villager, "global_position", stop, maxf(villager.global_position.distance_to(stop) / 9.0, 0.8)))
