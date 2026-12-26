class_name CairnmoorScenery
extends RefCounted
## What Cairnmoor looks like (environment-art spec E25): a windswept heath on the sea cliffs, with
## old waystones, a shepherd's hut and, over it all, the Vow Stone. cairnmoor.gd owns the layout,
## collision and events.

const HEATH := Color(0.34, 0.42, 0.22)
const HEATHER := Color(0.42, 0.29, 0.36)
const EARTH := Color(0.46, 0.38, 0.28)
const CLIFF := Color(0.36, 0.37, 0.4)
const VOW_GLOW := Color(0.45, 0.85, 1.0)
const COLD_GLOW := Color(0.4, 0.8, 1.0)
const NO_GLOW := Color(0, 0, 0, 0)
const HEARTH := Color(1.0, 0.6, 0.25)
## Where the land starts to rise (or, in the east, to fall): the flat part is where you play.
const FLAT := 57.0
## The low ridge of the waystones: its top is flat at this height, like the box in cairnmoor.gd.
const RIDGE := Rect2(-51, -21, 20, 46)
const RIDGE_TOP := 0.8
const TARN := Vector3(-22, 0, 30)
const VOW_STONE := Vector3(4, 0, -74)

var root: Node3D
var s: Sculpt
var air: WorldEnvironment
var sun: DirectionalLight3D
var _tween: Tween
var _squall: float = 0.0


## Lays the land and everything on it. `cairns` are the waystones' places.
func build(level: Node3D, cairns: Array[Vector3]) -> void:
	# Straight under the level, where the zone director looks for the sun.
	air = Scenery.stage(level, Scenery.mood("cairnmoor"))
	sun = level.get_node(^"Sun") as DirectionalLight3D
	root = Node3D.new()
	root.name = "Scenery"
	level.add_child(root)
	_land()
	_growth(cairns)
	_edges()
	_road()
	_tarn()
	_cairns(cairns)
	_wreck_point()
	_landmark()
	_far_away()


# ------------------------------------------------------------ the land

## How far a place is from the road, in metres: 0 on it.
static func _off_road(x: float, z: float) -> float:
	var north := maxf(absf(x + 0.6 * sin(z * 0.21)) - 1.9, maxf(6.0 - z, z - 58.0))
	var east := maxf(absf(z - 8.0 - 0.7 * sin(x * 0.19)) - 1.6, maxf(-x, x - 45.0))
	var shore := maxf(absf(x - 44.5) - 1.5, maxf(-10.0 - z, z - 26.0))
	return maxf(minf(minf(north, east), shore), 0.0)


## 0 on bare ground, 1 where plants grow thick.
static func wildness(x: float, z: float) -> float:
	var d := _off_road(x, z)
	d = minf(d, Vector2(x, z - 1.0).length() - 6.5)  # the hut's yard
	d = minf(d, Vector2((x - TARN.x) * 0.85, z - TARN.z).length() - 6.0)
	d = minf(d, Vector2(x, z - 54.0).length() - 4.0)
	return clampf(d / 3.0, 0.0, 1.0)


static func land_height(x: float, z: float) -> float:
	var d := maxf(maxf(-FLAT - x, absf(z) - FLAT), 0.0)
	var up := smoothstep(0.0, 9.0, d) * 5.5 + smoothstep(8.0, 100.0, d) * 20.0 * (0.75 + 0.25 * sin(x * 0.035 + z * 0.05))
	up += smoothstep(2.0, 12.0, d) * (sin(x * 0.11 + z * 0.07) + 0.8 * sin(z * 0.16 - x * 0.09))
	# The east breaks off into the sea along a ragged edge.
	var edge := x - 1.6 * sin(z * 0.17) - 0.9 * sin(z * 0.43)
	return lerpf(up * (1.0 - smoothstep(20.0, 60.0, x) * 0.6), -16.0, smoothstep(59.5, 63.5, edge))


## Where the heather grows, 0 to 1: broad drifts, like on a real moor.
static func heathery(x: float, z: float) -> float:
	return smoothstep(0.45, 0.72, Scenery.blotch(x + 40.0, z, 11.0))


static func _tint(x: float, z: float) -> Color:
	var c := HEATH.lerp(HEATH.darkened(0.22), Scenery.blotch(x, z, 7.0))
	c = c.lerp(HEATHER.darkened(0.25), heathery(x, z) * 0.45)
	return EARTH.lerp(EARTH.darkened(0.2), Scenery.blotch(x, z, 2.5)).lerp(c, smoothstep(0.1, 0.8, wildness(x, z)))


func _land() -> void:
	s = Sculpt.new(201)
	s.floor_dark = 0.0
	s.ground(Rect2(-56, -56, 112, 112), 1.5, func(_x: float, _z: float) -> float: return 0.0, _tint)
	s.ground(RIDGE, 1.6, func(_x: float, _z: float) -> float: return RIDGE_TOP, func(x: float, z: float) -> Color: return _tint(x, z).darkened(0.08))
	s.commit(root, 0.05, 1.8, false)
	s = Sculpt.new(202)
	s.floor_dark = 0.0
	s.ground(Rect2(-72, -72, 144, 144), 2.0, land_height, func(x: float, z: float) -> Color:
		return _tint(x, z).lerp(CLIFF.darkened(0.15), smoothstep(-0.5, -4.0, land_height(x, z))), Rect2(-56, -56, 112, 112))
	s.ground(Rect2(-240, -240, 312, 480), 8.0, func(x: float, z: float) -> float: return land_height(x, z) - 0.15, _tint, Rect2(-72, -72, 144, 144))
	s.commit(root, 0.0, 1.8, false)
	Scenery.sea(root, Vector3(210, -12, 0), Vector2(310, 520), Color(0.05, 0.13, 0.19), Color(0.2, 0.36, 0.4), false)


## Grass, heather, gorse and loose stones. All of it stays below the knee inside the fighting space.
func _growth(cairns: Array[Vector3]) -> void:
	var clear := func(x: float, z: float) -> float:
		if RIDGE.grow(1.0).has_point(Vector2(x, z)):
			return 0.0
		for c in cairns:
			if Vector2(x - c.x, z - c.z).length() < 2.2:
				return 0.0
		return wildness(x, z)
	Scenery.grass(root, Rect2(-56, -56, 112, 112), 1.3, func(x: float, z: float) -> float:
		return (clear.call(x, z) as float) * (0.25 + 0.75 * Scenery.blotch(x, z, 5.0)) * (1.0 - 0.6 * heathery(x, z)), Color(0.44, 0.52, 0.26), 203, 0.42)
	Scenery.grass(root, RIDGE.grow(-0.8), 1.0, func(x: float, z: float) -> float: return 0.3 + 0.5 * Scenery.blotch(x, z, 4.0), Color(0.46, 0.48, 0.27), 204, 0.34,
		func(_x: float, _z: float) -> float: return RIDGE_TOP)
	Scenery.litter(root, Rect2(-56, -56, 112, 112), 5200, func(x: float, z: float) -> float:
		return clampf(1.1 - wildness(x, z), 0.06, 0.8), CLIFF.lightened(0.1), Vector2(0.03, 0.14))
	_heather(clear)
	# Boulders and bushes stand on the slopes, outside the fights.
	s = Sculpt.new(206)
	for i in 90:
		var x := s.rng.randf_range(-92, 52)
		var z := s.rng.randf_range(-92, 92)
		if maxf(-x, absf(z)) < FLAT + 3.0 or Vector2(x - VOW_STONE.x, z - VOW_STONE.z).length() < 12.0 or (absf(x) < 5.0 and z > 0.0):
			continue
		var p := Vector3(x, land_height(x, z) - 0.1, z)
		match i % 4:
			0:
				Props.rock(s, p, s.rng.randf_range(0.8, 2.4), CLIFF.lerp(Props.MOSS, 0.2))
			1:
				CourtProps.far_tree(s.begin(p), s.rng.randf_range(3.0, 5.5), Color(0.34, 0.37, 0.2))
				s.end()
			_:
				Props.bush(s, p, s.rng.randf_range(0.7, 1.3), Color(0.5, 0.45, 0.16) if i % 3 == 0 else Color(0.3, 0.35, 0.18))
	s.commit(root)


## Drifts of heather, up the slopes too. One tuft is drawn many times, so it costs little.
func _heather(clear: Callable) -> void:
	var tuft := Sculpt.new(205)
	for i in 4:
		Props.heather(tuft, Vector3(tuft.rng.randf_range(-0.28, 0.28), 0, tuft.rng.randf_range(-0.28, 0.28)), tuft.rng.randf_range(0.32, 0.5), Color(1, 1, 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 205
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in 15000:
		var x := rng.randf_range(-80, 56)
		var z := rng.randf_range(-80, 80)
		var y := land_height(x, z)
		var thick: float = clear.call(x, z) if y == 0.0 else 0.8
		if rng.randf() > thick * heathery(x, z) or y < 0.0:
			continue
		places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), Vector3(x, y - 0.03, z)))
		var v := rng.randf_range(0.75, 1.2)
		tints.append(Color(0.52 * v, 0.29 * v, 0.45 * v))
	Scenery.scatter(root, tuft.mesh(), places, tints, 20.0, 70.0)


## Old field walls and rock where the play space ends.
func _edges() -> void:
	s = Sculpt.new(207)
	# Dry-stone walls at the foot of the hills, broken in places.
	for run: Array in [[Vector3(-56.6, 0, -56), Vector3(-56.6, 0, 56)], [Vector3(-56, 0, 56.6), Vector3(-6, 0, 56.6)], [Vector3(6, 0, 56.6), Vector3(56, 0, 56.6)], [Vector3(-56, 0, -56.6), Vector3(-12, 0, -56.6)], [Vector3(18, 0, -56.6), Vector3(56, 0, -56.6)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var n := roundi(a.distance_to(b) / 1.15)
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			if sin(i * 0.37) + sin(i * 0.11 + a.x) > 1.25:
				Props.rock(s, p, 0.4, CLIFF)
				continue
			for row in 2:
				Props.rock(s, p + Vector3(s.rng.randf_range(-0.12, 0.12), row * 0.52, s.rng.randf_range(-0.12, 0.12)), s.rng.randf_range(0.6, 0.74) - row * 0.08, s.vary(CLIFF.lerp(Props.MOSS, 0.12), 0.1), 0.75)
	# The cliff's lip: low crags you can see the sea over.
	var z := -56.0
	while z < 57.0:
		Props.rock(s, Vector3(56.6 + s.rng.randf_range(-0.3, 0.9), -0.1, z), s.rng.randf_range(0.7, 1.35), s.vary(CLIFF, 0.12), 0.8)
		z += s.rng.randf_range(1.5, 2.3)
	# The ridge stands on a bank of broken stone.
	for i in 104:
		var t := i / 104.0 * 132.0
		var p := Vector3(RIDGE.position.x, 0, RIDGE.position.y)
		if t < 20.0:
			p += Vector3(t, 0, 0)
		elif t < 66.0:
			p += Vector3(20, 0, t - 20.0)
		elif t < 86.0:
			p += Vector3(86.0 - t, 0, 46)
		else:
			p += Vector3(0, 0, 132.0 - t)
		Props.rock(s, p + Vector3(0, -0.05, 0), s.rng.randf_range(0.56, 0.72), s.vary(CLIFF.lerp(Props.MOSS, 0.15), 0.1), 0.85)
	s.commit(root)


# ------------------------------------------------------------ the five spots

func _road() -> void:
	s = Sculpt.new(208)
	for i in 120:
		var on_east := i > 66
		var x := s.rng.randf_range(1, 44) if on_east else s.rng.randf_range(-1.6, 1.6) - 0.6 * sin(i * 0.2)
		var z := 8.0 + 0.7 * sin(x * 0.19) + s.rng.randf_range(-1.3, 1.3) if on_east else 7.0 + i * 0.75
		var pts := PackedVector2Array()
		for k in 6:
			var a := TAU * k / 6.0
			pts.push_back(Vector2(cos(a), sin(a)) * s.rng.randf_range(0.28, 0.55))
		s.paver(Vector3(x, 0, z), pts, 0.05, Props.STONE.lerp(EARTH, 0.35))
	# Two oath posts greet whoever comes up from Hawmoor.
	CourtProps.oath_post(s, Vector3(-3.6, 0, 44), 0, 4.4, 2)
	CourtProps.oath_post(s, Vector3(3.6, 0, 44), 0, 4.4, 9, CourtProps.MOSS_GREEN)
	Props.signpost(s, Vector3(2.9, 0, 10.6), [0.0, 95.0, 180.0])
	Props.lantern_post(s, Vector3(-2.9, 0, 30), 90.0)
	Props.lantern_post(s, Vector3(28, 0, 10.6), 180.0)
	s.commit(root)
	Scenery.lamp(root, Vector3(-2.2, 2.7, 30), Props.LANTERN, 1.6, 9.0, 0.0)
	Scenery.lamp(root, Vector3(28, 2.7, 9.9), Props.LANTERN, 1.6, 9.0, 0.0)


## The Shieling: a low hut of field stones with a turf roof, a peat stack and a pen. Returns its whole
## roof and its burnt one, for the hut to swap between.
func shieling(at: Vector3) -> Array[Node3D]:
	s = Sculpt.new(209)
	var stone := Props.STONE.lerp(EARTH, 0.18)
	# Walls: the same boxes as the collision, skinned with field stones on both sides.
	for w: Array in [[Vector3(6, 2.4, 0.6), Vector3(0, 0, -2.5)], [Vector3(2, 2.4, 0.6), Vector3(-2, 0, 2.5)], [Vector3(2, 2.4, 0.6), Vector3(2, 0, 2.5)]]:
		var size: Vector3 = w[0]
		var c: Vector3 = at + w[1]
		s.box(size - Vector3(0.06, 0, 0.08), c + Vector3(0, 1.2, 0), stone.darkened(0.35))
		for f: float in [-1.0, 1.0]:
			s.panel(c + Vector3(-size.x * 0.5, 0, f * 0.3), c + Vector3(size.x * 0.5, 0, f * 0.3), 2.4, Vector3(0, 0, f), stone)
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.52, 2.4, 5), at + Vector3(side * 3, 1.2, 0), stone.darkened(0.35))
		for f: float in [-1.0, 1.0]:
			s.panel(at + Vector3(side * 3 + f * 0.3, 0, -2.8), at + Vector3(side * 3 + f * 0.3, 0, 2.8), 2.4, Vector3(f, 0, 0), stone)
		# The gable ends under the roof, and a doorpost.
		s.begin(at + Vector3(side * 2.95, 2.35, 0), 90)
		s.cutout(PackedVector2Array([Vector2(-2.7, 0), Vector2(2.7, 0), Vector2(0, 1.75)]), 0.3, stone.darkened(0.12))
		s.end()
		s.tube([at + Vector3(side * 1.0, -0.1, 2.85), at + Vector3(side * 0.95, 1.4, 2.88), at + Vector3(side * 0.6, 2.35, 2.86), at + Vector3(-side * 0.2, 2.5, 2.9)], 0.13, 0.08, CourtProps.ROOT, 6)
		for k in 7:
			Props.rock(s, at + Vector3(side * 3.35, 0, -2.6 + k * 0.85), 0.32, stone)
	# Inside: a hearth, a bench and hay.
	Props.campfire(s, at + Vector3(0, 0, -0.7))
	Props.bench(s, at + Vector3(-2.2, 0, -0.4), 90, 1.8)
	Props.hay_bale(s, at + Vector3(2.0, 0, -1.6), 12)
	# Outside: peat, a butt of water, wool drying, and the pen posts with their ribbons.
	Props.woodpile(s, at + Vector3(-4.0, 0, -0.6), 90, 5, 4)
	Props.barrel(s, at + Vector3(3.9, 0, 2.2))
	Props.basket(s, at + Vector3(3.9, 0, 1.2), CourtProps.WOOL)
	for i in 8:
		var a := TAU * i / 8.0
		var p := at + Vector3(cos(a) * 9, 0, 6 + sin(a) * 4)
		s.tube([p - Vector3(0, 0.2, 0), p + Vector3(s.rng.randf_range(-0.06, 0.06), 1.2, 0)], 0.13, 0.09, CourtProps.ROOT, 6)
		Props.hanging(s, p + Vector3(0, 1.1, 0.06), 0.6, 2, 0.06, CourtProps.RIBBONS[i % 4])
	s.commit(root)
	s = Sculpt.new(210)
	Props.gable_roof(s, at + Vector3(0, 2.3, 0), Vector3(7.2, 2.1, 6.8), Color(0.4, 0.46, 0.23), true)
	for side: float in [-1.0, 1.0]:
		s.begin(at + Vector3(side * 3.6, 4.3, 0), 90)
		for k: float in [-1.0, 1.0]:
			CourtProps.antler(s, Vector3(k * 0.08, 0, 0), k, 0.75)
		s.end()
	var whole := s.commit(root)
	s = Sculpt.new(211)
	var char_wood := Color(0.07, 0.06, 0.055, 2.0 + Sculpt.Stuff.WOOD)
	for i in 6:
		var x := -3.2 + i * 1.28
		for side: float in [-1.0, 1.0]:
			if (i + int(side)) % 3 == 0:
				continue
			s.tube([at + Vector3(x, 2.35, side * 3.0), at + Vector3(x + s.rng.randf_range(-0.2, 0.2), 3.3, side * 1.5), at + Vector3(x, 4.2 - s.rng.randf() * 0.5, side * 0.1)], 0.11, 0.07, char_wood, 5)
	s.tube([at + Vector3(-3.4, 4.2, 0), at + Vector3(0.4, 3.9, 0.1)], 0.12, 0.09, char_wood, 6)
	for p: Vector3 in [Vector3(-2.0, 2.4, -2.2), Vector3(2.4, 2.4, 0.8), Vector3(0.6, 2.4, -2.5)]:
		s.fire(at + p, 1.5, HEARTH)
	var burnt := s.commit(root)
	burnt.visible = false
	Scenery.smoke(root, at + Vector3(1.6, 4.6, 0), Color(0.5, 0.48, 0.48, 0.3), 5.0)
	return [whole, burnt]


## The tarn, 12 by 10 metres. Reeds and stones hold the water in.
func _tarn() -> void:
	s = Sculpt.new(212)
	for i in 46:
		var a := TAU * i / 46.0
		var p := TARN + Vector3(clampf(cos(a) * 8.4, -6.1, 6.1), 0, clampf(sin(a) * 7.0, -5.1, 5.1))
		Props.rock(s, p, s.rng.randf_range(0.35, 0.62), s.vary(CLIFF.lerp(Props.MOSS, 0.25), 0.1), 0.75)
		if i % 4 == 0 and absf(angle_difference(a, 0.6)) > 0.5:
			Props.reeds(s, p - (p - TARN).normalized() * 0.9, 1.5, 12, 0.6, Color(0.45, 0.46, 0.25))
	Props.lily_pads(s, TARN + Vector3(-2, 0.37, 1), 14, 2.6)
	CourtProps.far_tree(s.begin(TARN + Vector3(-7.6, 0, -3.5)), 4.2, Color(0.4, 0.42, 0.24))
	s.end()
	s.commit(root, 0.25)
	Scenery.mist(root, TARN + Vector3(0, 0.6, 0), Vector3(13, 0.4, 11), 8, Color(0.75, 0.8, 0.85, 0.09), Vector2(3, 6))


func _cairns(cairns: Array[Vector3]) -> void:
	s = Sculpt.new(213)
	for i in cairns.size():
		var c := cairns[i]
		CourtProps.cairn(s, c, rad_to_deg(atan2(-c.x, 20.0 - c.z)), i * 3 + 1, VOW_GLOW)
		# White quartz lies where the shelter ends, six metres out.
		for k in 30:
			var a := TAU * (k + s.rng.randf_range(-0.2, 0.2)) / 30.0
			var p := c + Vector3(cos(a), 0, sin(a)) * 6.0
			# On the ridge part of the circle hangs over the edge.
			if c.y > 0.0 and not RIDGE.grow(-0.3).has_point(Vector2(p.x, p.z)):
				p.y = 0.0
			Props.rock(s, p, s.rng.randf_range(0.14, 0.22), Color(0.82, 0.82, 0.8), 0.6)
	s.commit(root)
	for c in cairns:
		Scenery.lamp(root, c + Vector3(0, 2.7, 1.3), VOW_GLOW, 0.4, 6.0, 0.0)


## Where the wreckers land: a beached round boat, a fire and stolen goods.
func _wreck_point() -> void:
	var c := Vector3(44, 0, -12)
	s = Sculpt.new(214)
	CourtProps.round_boat(s, c + Vector3(4, 0.35, 0), 8, 10.5, Color(0.42, 0.22, 0.17))
	for side: float in [-1.0, 1.0]:
		for z: float in [-2.6, 2.6]:
			s.tube([c + Vector3(4 + side * 2.6, 0, z), c + Vector3(4 + side * 1.75, 1.15, z)], 0.09, 0.07, Props.PALE_WOOD.darkened(0.25), 5)
	Props.campfire(s, c + Vector3(7.6, 0, -9.5))
	for p: Array in [[Vector3(6.4, 0, 7.6), 1.0, 12.0], [Vector3(7.6, 0, 7.0), 0.8, 40.0], [Vector3(6.7, 1.0, 7.5), 0.7, 30.0]]:
		Props.crate(s, c + p[0], p[1], p[2])
	Props.barrel(s, c + Vector3(8.4, 0, 8.4))
	Props.sack(s, c + Vector3(5.2, 0, 8.4))
	Props.rope_coil(s, c + Vector3(1.4, 0, 6.2))
	Props.fish_rack(s, c + Vector3(6.6, 0, -13.5), 80)
	# The portals to Saltgrave stand between two old gate stones.
	for z: float in [9.6, 28.4]:
		Props.standing_stone(s, Vector3(50.5, -0.2, z), 4.8, 1.6, CLIFF.lightened(0.1), "vows", VOW_GLOW, -90)
	s.commit(root)


# ------------------------------------------------------------ far off

## The Vow Stone on its hill in the north: you see the sky through it from the road.
func _landmark() -> void:
	s = Sculpt.new(215)
	var foot := Vector3(VOW_STONE.x, land_height(VOW_STONE.x, VOW_STONE.z) - 0.6, VOW_STONE.z)
	CourtProps.vow_stone(s, foot, 3, 17.0, VOW_GLOW)
	for i in 9:
		# Open toward the road, so nothing stands in front of the stone.
		var a := lerpf(PI * 0.8, PI * 2.2, i / 8.0)
		var p := Vector3(foot.x + cos(a) * 9.5, 0, foot.z + sin(a) * 7.0)
		p.y = land_height(p.x, p.z) - 0.3
		Props.standing_stone(s, p, s.rng.randf_range(1.8, 3.2), 1.0, CLIFF.lightened(0.06), "", VOW_GLOW, rad_to_deg(a), Vector2(s.rng.randf_range(-9, 9), s.rng.randf_range(-9, 9)))
	s.commit(root)
	Scenery.lamp(root, foot + Vector3(0, 10.5, 2.6), VOW_GLOW, 2.0, 12.0, 0.0)


func _far_away() -> void:
	s = Sculpt.new(216)
	# A hollow hill in the west with its door ajar, and Saltgrave's drowned towers out at sea.
	CourtProps.hollow_hill(s, Vector3(-86, land_height(-86, -30) - 1.0, -30), 80, 11.0, Color(1.0, 0.76, 0.42))
	for q: Array in [[Vector3(120, -14, 34), 24.0, 3.2, Vector2(3, 5), false, COLD_GLOW], [Vector3(132, -15, 48), 34.0, 3.8, Vector2(-2, -4), false, COLD_GLOW], [Vector3(112, -14, 56), 17.0, 3.0, Vector2(6, 7), true, NO_GLOW], [Vector3(150, -15, 30), 28.0, 3.6, Vector2(-4, 3), true, NO_GLOW]]:
		CourtProps.round_tower(s, q[0], q[1], q[2], q[5], q[3], q[4])
	for p: Array in [[Vector3(84, -13, -34), 17.0, 9.0], [Vector3(98, -13, -58), 26.0, 12.0], [Vector3(76, -13, 6), 9.0, 5.0], [Vector3(150, -13, -20), 20.0, 13.0]]:
		Props.standing_stone(s, p[0], p[1], p[2], CLIFF)
	Scenery.mountains(s, Vector3.ZERO, 300.0, 90.0, 17, Color(0.24, 0.28, 0.33), Color(0.62, 0.65, 0.7), 100.0, 285.0, Color(0.24, 0.28, 0.2))
	s.commit(root, 0.2, 1.8, false)
	Scenery.birds(root, Vector3(66, 13, -4), 15.0, 8, Color(0.85, 0.86, 0.88), 21.0)
	Scenery.birds(root, VOW_STONE + Vector3(0, 27, 0), 9.0, 6, Color(0.08, 0.08, 0.1), 17.0)


# ------------------------------------------------------------ weather

## Blends the sky and the air to the squall, or back. The zone director dims the sun and brings the rain.
func set_squall(on: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = air.create_tween()
	_tween.tween_method(_blend_squall, _squall, 1.0 if on else 0.0, 3.0)


func _blend_squall(k: float) -> void:
	_squall = k
	var m := SceneryMood.blend(Scenery.mood("cairnmoor"), Scenery.mood("cairnmoor_squall"), k)
	sun.light_color = m.sun_color
	Scenery.apply_air(air.environment, m)
	Scenery.apply_sky(air.environment.sky.sky_material, m)
