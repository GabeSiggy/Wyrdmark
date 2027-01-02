class_name MarshDressing
extends RefCounted
## What stands in the rough Wispmire: one landmark for every place, planks and stones on the ways,
## a roof over the ways under the bog, and reeds, tussocks and dead trees in the black water.

const TIMBER := Color(0.34, 0.27, 0.2)
const SHROUD := Color(0.74, 0.74, 0.68)

var m: Marsh
var s: Sculpt


func _init(marsh: Marsh) -> void:
	m = marsh


## `full` off builds only what you can bump into.
func dress(full: bool) -> void:
	s = Sculpt.new(31)
	_tower()
	_roofs()
	_ring()
	_crannog()
	_camp()
	if full:
		for id: String in ["landing", "cross", "reeds", "hags", "lines", "fairy", "fold", "cuts", "oaks", "king", "offer", "names", "far", "gallop", "elk", "hoof", "weir", "ford", "herons", "court"]:
			call("_" + id)
		_ways()
	s.commit(m, 0.35)
	if full:
		_wild()


func _at(id: String, x: float = 0.0, z: float = 0.0) -> Vector3:
	var p := m.spot(id) + Vector3(x, 0, z)
	p.y = m.ground_at(p.x, p.z)
	return p


func _solid(at: Vector3, r: float, h: float) -> void:
	Scenery.block_round(m, r, h, at - Vector3.UP * 0.5)


func _ring_of(count: int, r: float, what: Callable) -> void:
	for i in count:
		var a := TAU * i / count
		what.call(i, a, Vector3(cos(a) * r, 0, sin(a) * r))


# ------------------------------------------------------------ the south

func _landing() -> void:
	CourtProps.ferry(s, Vector3(-28, -0.5, 243), 90, Vector2(4, -6), WispmireScenery.TRUE_WISP)
	CourtProps.ferry_landing(s, _at("landing", 0, 7), 0, 6.0, WispmireScenery.WISP)
	for i in 5:
		Props.urn(s, _at("landing", -7 + i * 0.8, -3 + (i % 2)), 1.0)
	Props.bench(s, _at("landing", 6, 2), 70)


## Arms that point everywhere, one of them straight down.
func _cross() -> void:
	for p: Array in [[0, 0, [85.0, 200.0, -30.0]], [1.6, 1.0, [10.0, 140.0]], [-1.2, 1.5, [260.0, 320.0, 60.0]]]:
		Props.signpost(s, _at("cross", p[0], p[1]), p[2])
	Props.skull(s, _at("cross", 0.8, -1.2), 10, 1.3)
	_ring_of(7, 7.5, func(i: int, a: float, v: Vector3) -> void:
		if i % 3 != 0:
			Props.standing_stone(s, _at("cross", v.x, v.z), 1.6 + i * 0.2, 0.8, WispmireScenery.STONE, "ogham", WispmireScenery.WISP.darkened(0.4), rad_to_deg(a), Vector2(i * 4 - 10, 7)))


func _reeds() -> void:
	_ring_of(44, 9.6, func(i: int, _a: float, v: Vector3) -> void:
		Props.reeds(s, _at("reeds", v.x * (1.0 + (i % 3) * 0.13), v.z * (1.0 + (i % 3) * 0.13)) + Vector3.UP * 0.1, s.rng.randf_range(3.2, 4.8), 15, 1.1, Color(0.46, 0.44, 0.24)))


## Islands of old peat as tall as a house, undercut by the water.
func _hags() -> void:
	for p: Array in [[-13, 9, 5.0], [-12, -12, 6.0], [13, 9, 5.5], [3, -16, 4.5], [0, 17, 4.0]]:
		_hag(m.spot("hags") + Vector3(p[0], -2.0, p[1]), p[2])
	_hag(_at("hags", 3.5, 1.0) - Vector3.UP * 0.4, 2.2)
	_solid(_at("hags", 3.5, 1.0), 1.9, 3.0)


func _hag(at: Vector3, r: float) -> void:
	var peat := Color(WispmireScenery.PEAT.darkened(0.15), 2.0 + Sculpt.Stuff.PEAT)
	var turf := Color(WispmireScenery.SEDGE.darkened(0.3), 2.0 + Sculpt.Stuff.LAND)
	s.lathe([Vector2(r * 0.72, 0), Vector2(r * 0.66, r * 0.35), Vector2(r * 0.95, r * 0.72), Vector2(r * 1.02, r * 0.85)], at, peat, 13)
	s.lathe([Vector2(r * 1.04, r * 0.82), Vector2(r * 0.8, r * 0.98), Vector2(0.01, r * 1.05)], at, turf, 13)
	for i in 6:
		var a := TAU * i / 6.0
		Props.grass_tuft(s, at + Vector3(cos(a) * r * 0.75, r * 0.95, sin(a) * r * 0.75), 0.9, WispmireScenery.SEDGE)


## Washing lines full of wet shrouds. Each one has the shape of somebody in it.
func _lines() -> void:
	for row: float in [-5.5, 0.0, 5.5]:
		var a := _at("lines", -8, row)
		var b := _at("lines", 8, row + 1.5)
		_line(a, b, 5)


func _line(a: Vector3, b: Vector3, sheets: int) -> void:
	for p: Vector3 in [a, b]:
		s.tube([p - Vector3.UP, p + Vector3(0.1, 3.4, 0)], 0.1, 0.07, TIMBER, 6)
	s.tube([a + Vector3.UP * 3.3, (a + b) * 0.5 + Vector3.UP * 2.95, b + Vector3.UP * 3.3], 0.025, 0.025, Props.ROPE, 4)
	var along := (b - a).normalized()
	var was := s.stuff
	s.stuff = Sculpt.Stuff.CLOTH
	for i in sheets:
		var c := a.lerp(b, (i + 0.7) / (sheets + 0.4)) + Vector3.UP * 3.0
		_shroud(c, along, s.rng.randf_range(1.0, 1.3), s.rng.randf_range(2.1, 2.6))
	s.stuff = was


func _shroud(top: Vector3, along: Vector3, wide: float, long: float) -> void:
	var out := along.cross(Vector3.UP)
	var grid: Array[Array] = []
	for k in 7:
		var row: Array[Vector3] = []
		for j in 7:
			var u := j / 6.0 - 0.5
			var v := k / 6.0
			var body := 0.28 * exp(-pow(u * 4.5, 2)) * smoothstep(0.1, 0.3, v) * (1.0 + 0.5 * exp(-pow((v - 0.22) * 9, 2)))
			row.append(top + along * u * wide * (1.0 - 0.12 * v) - Vector3.UP * (v * long + 0.1 * cos(u * 9)) + out * (body + 0.05 * sin(u * 17 + v * 3)))
		grid.append(row)
	for k in 6:
		for j in 6:
			var c := s.vary(SHROUD.darkened(0.1 + 0.35 * k / 6.0), 0.03)
			s.quad(grid[k][j], grid[k + 1][j], grid[k + 1][j + 1], grid[k][j + 1], c)
			s.quad(grid[k][j], grid[k][j + 1], grid[k + 1][j + 1], grid[k + 1][j], c)


func _fairy() -> void:
	var c := _at("fairy")
	Props.gnarled_tree(s, c, 9.5, Color(0.36, 0.3, 0.27), Color(0.93, 0.86, 0.9), 1.25)
	_solid(c, 0.9, 5.0)
	_ring_of(34, 9.0, func(i: int, _a: float, v: Vector3) -> void:
		Props.mushroom(s, _at("fairy", v.x, v.z), s.rng.randf_range(1.0, 2.3), [Color(0.72, 0.28, 0.24), Color(0.62, 0.42, 0.66), Color(0.75, 0.6, 0.4)][i % 3], WispmireScenery.FAE.lightened(0.3)))
	Scenery.lamp(m, c + Vector3(0, 3.4, 2.6), Color(1.0, 0.85, 0.75), 2.4, 15.0, 0.0)
	Scenery.motes(m, c + Vector3(0, 6.2, 0), Vector3(13, 1.5, 13), 50, {"color": Color(0.96, 0.88, 0.92, 0.95), "end": Color(0.96, 0.88, 0.92, 0.9), "travel": Vector3(2.0, -6.2, 1.0), "wander": 0.7, "life": 9.0, "size": Vector2(0.07, 0.12), "hard": 0.6})


# ------------------------------------------------------------ Lanthorn's side

func _ring() -> void:
	for i in 7:
		var v := Marsh.ring_stone(i)
		var p := _at("ring", v.x, v.z)
		_solid(p, 0.9, 4.0)
		Props.standing_stone(s, p - Vector3.UP * 0.4, 5.4 + (i % 3) * 0.5, 1.9, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.15), "ogham", WispmireScenery.TRUE_WISP if i % 2 == 0 else WispmireScenery.WISP.darkened(0.3), rad_to_deg(atan2(-v.x, -v.z)), Vector2(i * 3 - 9, 6 - i * 2))
	var half := m.spot("ring")
	Props.flagstones(s, Rect2(half.x, half.z - 17, 18, 34), 0.07, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.1))


## Wattle pens for wisps, as a shepherd builds them for sheep. Most gates hang open.
func _fold() -> void:
	for pen: Array in [[-5, -4, 2.6], [5, -3, 2.3], [0, 6.5, 2.0]]:
		var c := _at("fold", pen[0], pen[1])
		for i in 11:
			var a := TAU * i / 13.0
			var b := TAU * (i + 1) / 13.0
			Props.fence(s, c + Vector3(cos(a), 0, sin(a)) * pen[2], c + Vector3(cos(b), 0, sin(b)) * pen[2], 1.5, TIMBER)
		Scenery.fireflies(m, c + Vector3.UP, Vector3(3, 1.4, 3), 16, WispmireScenery.WISP, Vector2(0.14, 0.3), true)
		Scenery.lamp(m, c + Vector3.UP * 1.5, WispmireScenery.WISP, 1.8, 7.0, 0.0)


# ------------------------------------------------------------ the king's side

func _camp() -> void:
	for p: Array in [[-5.5, -5, 30.0], [5.5, -6, -40.0]]:
		CourtProps.round_house(s, _at("camp", p[0], p[1]), p[2])
		_solid(_at("camp", p[0], p[1]), 3.0, 4.0)
	for i in 5:
		_turf_stack(_at("camp", -7 + i * 2.6, 7.5 - (i % 2) * 2.0))
	Props.campfire(s, _at("camp", 0, 1))


func _turf_stack(at: Vector3) -> void:
	for y in 5:
		for k in 5 - y:
			s.stuff = Sculpt.Stuff.PEAT
			s.box(Vector3(0.55, 0.26, 0.9), at + Vector3((k - (4 - y) * 0.5) * 0.58, 0.14 + y * 0.27, 0), s.vary(WispmireScenery.PEAT.lightened(0.08), 0.15), Vector3(0, s.rng.randf_range(-8, 8), 0))
	s.stuff = Sculpt.Stuff.STONE


## Spade-cut ledges, and the dead who were found in them, with gold at their necks.
func _cuts() -> void:
	for w: Dictionary in m.ways:
		if w.kind != "cut":
			continue
		for i in range(1, w.points.size() - 1):
			var a := Vector3(w.points[i][0], w.points[i][2], w.points[i][1])
			var b := Vector3(w.points[i + 1][0], w.points[i + 1][2], w.points[i + 1][1])
			if a.y > -2.0:
				continue
			var across := (b - a).cross(Vector3.UP).normalized()
			for side: float in [-1.0, 1.0]:
				var foot := a + across * side * 3.5
				for k in 3:
					s.stuff = Sculpt.Stuff.PEAT
					s.box(Vector3(1.0, 0.5, a.distance_to(b) + 0.8), foot + across * side * (0.2 + k * 0.45) + Vector3.UP * (0.3 + k * 1.3), s.vary(WispmireScenery.PEAT.darkened(0.1 - k * 0.05), 0.08), Vector3(0, rad_to_deg(atan2(b.x - a.x, b.z - a.z)), 0))
				s.stuff = Sculpt.Stuff.STONE
				if (i + int(side)) % 4 == 0:
					_bog_body(foot + Vector3.UP * 1.2 - across * side * 0.25, rad_to_deg(atan2(-across.x * side, -across.z * side)))
			if i % 3 == 0:
				s.tube([a + across * 4.2 + Vector3.UP * 5.0, a + Vector3.UP * 4.6, a - across * 4.2 + Vector3.UP * 5.3], 0.22, 0.16, WispmireScenery.BARK, 6)
				s.begin(a + Vector3.UP * 4.6, rad_to_deg(atan2(-across.z, across.x)))
				Props.hanging(s, Vector3.ZERO, 1.6, 7, 2.2, WispmireScenery.MOSS.darkened(0.15))
				s.end()


func _bog_body(at: Vector3, turn: float) -> void:
	var hide := Color(0.32, 0.2, 0.13)
	s.begin(at, turn)
	s.ball(Vector3(0.38, 0.24, 0.18), Vector3(0.05, 0, 0.12), hide, 0.1, 1)
	s.ball(Vector3(0.15, 0.17, 0.15), Vector3(-0.5, 0.14, 0.16), hide.lightened(0.05), 0.05, 1)
	s.tube([Vector3(-0.2, 0.05, 0.2), Vector3(-0.35, -0.25, 0.32), Vector3(-0.1, -0.4, 0.42)], 0.07, 0.04, hide, 5)
	s.tube([Vector3(0.35, -0.05, 0.15), Vector3(0.75, 0.15, 0.3), Vector3(0.95, -0.25, 0.2)], 0.09, 0.05, hide, 5)
	CourtProps.torc(s, Vector3(-0.34, 0.08, 0.2), 0.16, Vector3(0, 0, 90), Color(0.9, 0.68, 0.26))
	s.end()


## A roof of peat and roots over every way that runs under the bog.
func _roofs() -> void:
	for w: Dictionary in m.ways:
		if w.kind != "under":
			continue
		for i in w.points.size() - 1:
			var a := Vector3(w.points[i][0], w.points[i][2], w.points[i][1])
			var b := Vector3(w.points[i + 1][0], w.points[i + 1][2], w.points[i + 1][1])
			if minf(a.y, b.y) > -1.9:
				continue
			var mid := (a + b) * 0.5
			var under := minf(mid.y + 4.9, 2.4)
			s.stuff = Sculpt.Stuff.PEAT
			s.box(Vector3(11.5, 3.6 - under, a.distance_to(b) + 2.2), Vector3(mid.x, (under + 3.6) * 0.5, mid.z), s.vary(WispmireScenery.PEAT.darkened(0.2), 0.1), Vector3(0, rad_to_deg(atan2(b.x - a.x, b.z - a.z)), 0))
			var across := (b - a).cross(Vector3.UP).normalized()
			s.stuff = Sculpt.Stuff.BARK
			s.tube([mid + across * 3.4 - Vector3.UP * 0.3, mid + across * 2.7 + Vector3.UP * 3.4, mid + Vector3(0, under - mid.y - 0.2, 0), mid - across * 2.7 + Vector3.UP * 3.2, mid - across * 3.4 - Vector3.UP * 0.3], 0.3, 0.2, WispmireScenery.BARK.darkened(0.25), 7)
	var c := m.spot("oaks")
	s.stuff = Sculpt.Stuff.PEAT
	s.cyl(15.5, 15.0, 2.0, Vector3(c.x, 1.7, c.z), WispmireScenery.PEAT.darkened(0.25), 26)
	s.stuff = Sculpt.Stuff.STONE


## A wood that drowned 5,000 years ago. The trunks still stand, black as iron, and hold the bog up.
func _oaks() -> void:
	_ring_of(7, 7.8, func(i: int, a: float, v: Vector3) -> void:
		var p := _at("oaks", v.x, v.z)
		s.stuff = Sculpt.Stuff.BARK
		s.tube([p - Vector3.UP, p + Vector3(cos(a + 1) * 0.5, 4, sin(a + 1) * 0.5), p + Vector3(0, 8.4, 0)], 0.95, 0.6, WispmireScenery.BARK.darkened(0.45), 9)
		for k in 4:
			var b := a + TAU * k / 4.0
			s.tube([p + Vector3.UP * 1.1, p + Vector3(cos(b) * 1.6, 0.35, sin(b) * 1.6), p + Vector3(cos(b) * 2.9, -0.2, sin(b) * 2.9)], 0.32, 0.08, WispmireScenery.BARK.darkened(0.4), 6)
			s.tube([p + Vector3.UP * 5.6, p + Vector3(cos(b) * 2.0, 7.0, sin(b) * 2.0), p + Vector3(cos(b) * 4.0, 7.9, sin(b) * 4.0)], 0.3, 0.1, WispmireScenery.BARK.darkened(0.4), 6)
		_solid(p, 1.0, 7.0)
		if i % 2 == 0:
			for k in 5:
				Props.mushroom(s, _at("oaks", v.x * 1.25 + k * 0.4, v.z * 1.25), 1.5, Color(0.5, 0.62, 0.6), WispmireScenery.WISP))
	s.stuff = Sculpt.Stuff.STONE
	for v: Vector3 in [Vector3(0, 2.0, 0), Vector3(6, 2, 6), Vector3(-6, 2, -6)]:
		Scenery.lamp(m, m.spot("oaks") + v, WispmireScenery.WISP, 2.6, 13.0, 0.0)
	Scenery.fireflies(m, m.spot("oaks") + Vector3(0, 2.5, 0), Vector3(20, 4, 20), 46, WispmireScenery.WISP, Vector2(0.06, 0.16), true)
	Scenery.drips(m, m.spot("oaks") + Vector3(0, 7.0, 0), Vector3(20, 0.5, 20), 24)


func _king() -> void:
	var c := m.spot("king")
	var size := Vector2(24, 20)
	var w := MeshInstance3D.new()
	w.mesh = Scenery.water_mesh(size)
	w.material_override = Scenery.water_material(size, WispmireScenery.POOL_DEEP, WispmireScenery.POOL_SHALLOW, 0.1, 0.9, 0.3)
	m.add_child(w)
	w.position = c + Vector3(-3, 0.12, 2)
	Props.flagstones(s, Rect2(c.x + 10.5, c.z - 15, 11, 30), c.y + 0.08, WispmireScenery.STONE)
	for z: float in [-10.0, 10.0]:
		Props.standing_stone(s, c + Vector3(18, 0, z), 5.2, 1.8, WispmireScenery.STONE, "ogham", WispmireScenery.TRUE_WISP, -90)
	# Steps cut up the wall behind his stair, and wicker figures looking down from the rim.
	for i in 9:
		s.box(Vector3(1.0, 0.45 + i * 0.6, 9.0 - i * 0.5), c + Vector3(21.5 + i * 0.8, 0.2 + i * 0.3, 0), s.vary(WispmireScenery.STONE, 0.07))
	for i in 9:
		var a := 1.1 + i * 0.5
		CourtProps.wicker_giant(s, c + Vector3(cos(a) * 28.5, 6.2, sin(a) * 28.5), rad_to_deg(atan2(-cos(a), -sin(a))))


func _offer() -> void:
	_ring_of(9, 7.0, func(i: int, a: float, v: Vector3) -> void:
		var p := _at("offer", v.x, v.z)
		if i % 3 == 0:
			Props.sword(s, p + Vector3(0, 1.45, 0), 1.6, Vector3(180, i * 40.0, 8))
		elif i % 3 == 1:
			s.stuff = Sculpt.Stuff.BRONZE
			s.lathe([Vector2(0.3, 0), Vector2(0.75, 0.3), Vector2(0.82, 0.75), Vector2(0.63, 0.93), Vector2(0.72, 1.05), Vector2(0.57, 1.0)], p, Props.BRONZE.darkened(0.2), 14)
			s.stuff = Sculpt.Stuff.STONE
		else:
			CourtProps.torc(s, p + Vector3(0, 0.55, 0), 0.65, Vector3(-40, rad_to_deg(-a) + 90.0, 0), Props.BRONZE))
	Props.standing_stone(s, _at("offer", 0, -2), 3.2, 2.4, WispmireScenery.STONE, "ogham", WispmireScenery.TRUE_WISP, 20, Vector2(-8, 4))


# ------------------------------------------------------------ the north

## Ogham stones in rows like a graveyard. Every name on them has been scratched out but one.
func _names() -> void:
	for ix in 5:
		for iz in 4:
			var x := (ix - 2) * 4.0 + (iz % 2) * 1.2
			var z := (iz - 1.5) * 4.6
			if Vector2(x, z).length() < 2.6 or Vector2(x, z).length() > 10.5:
				continue
			var p := _at("names", x, z)
			Props.standing_stone(s, p - Vector3.UP * 0.3, s.rng.randf_range(2.4, 4.0), 1.0, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.2), "ogham", WispmireScenery.TRUE_WISP if ix == 3 and iz == 2 else WispmireScenery.STONE.darkened(0.55), s.rng.randf_range(-20, 20), Vector2(s.rng.randf_range(-12, 12), s.rng.randf_range(-12, 12)))
			_solid(p, 0.55, 2.5)


const TOWER_R := 4.2
const DECK := 15.0
## How many times the stair goes round the tower.
const TURNS := 2.5

## A round tower that leans out over the bog. A ramp winds up the outside, above the fog.
func _tower() -> void:
	var c := _at("tower", 0, -1)
	CourtProps.round_tower(s, c, 27.0, TOWER_R, WispmireScenery.TRUE_WISP, Vector2(0, 0), true)
	_solid(c, TOWER_R + 0.1, 30.0)
	const PIECES := 86
	for i in PIECES:
		var a := PI * 0.5 + TAU * TURNS * i / PIECES
		var r := TOWER_R + 1.55
		var y := DECK * (i + 0.5) / PIECES - 0.3
		var arc := TAU * TURNS * r / PIECES
		var pitch := atan2(DECK / PIECES, arc)
		var at := c + Vector3(cos(a) * r, y, sin(a) * r)
		# Runs along the way you walk, and tips up with it.
		var turn := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -pitch)
		_slab(at, turn, Vector3(3.0, 0.3, arc + 0.55))
		if i % 4 == 0:
			s.tube([c + Vector3(cos(a) * TOWER_R, y - 1.9, sin(a) * TOWER_R), at + Vector3(cos(a) * 1.0, -0.2, sin(a) * 1.0)], 0.14, 0.12, TIMBER, 5)
			s.tube([at + Vector3(cos(a) * 1.4, 0, sin(a) * 1.4), at + Vector3(cos(a) * 1.4, 1.2, sin(a) * 1.4)], 0.07, 0.06, TIMBER, 5)
	# A platform at the end, to stand and look.
	var e := PI * 0.5 + TAU * TURNS
	_slab(c + Vector3(cos(e) * (TOWER_R + 2.4), DECK - 0.35, sin(e) * (TOWER_R + 2.4)) + Vector3(-sin(e), 0, cos(e)) * 2.2, Basis(Vector3.UP, -e), Vector3(5.2, 0.3, 5.0))


func _slab(at: Vector3, turn: Basis, size: Vector3) -> void:
	var body := Scenery.block(m, size, at)
	body.basis = turn
	s.stuff = Sculpt.Stuff.PLANKS
	s.pen = Transform3D(turn, at)
	s.box(size, Vector3.ZERO, s.vary(TIMBER, 0.15))
	s.pen = Transform3D.IDENTITY
	s.stuff = Sculpt.Stuff.STONE


func _far() -> void:
	for p: Array in [[-5, 4, 30.0], [4, 5, 200.0], [6, -4, 95.0]]:
		Props.rowboat(s, _at("far", p[0], p[1]) + Vector3.UP * 0.1, p[2], TIMBER)
	for i in 6:
		s.tube([_at("far", -8 + i * 3.1, -8.5) - Vector3.UP * 2, _at("far", -8 + i * 3.1, -8.5) + Vector3(0.1, 2.0, 0)], 0.16, 0.13, TIMBER, 6)
	Props.fish_rack(s, _at("far", -2, -5), 15)


# ------------------------------------------------------------ the mare's side

## A flat sheet of water, hoof prints that don't fill, and posts nobody ties a horse to twice.
func _gallop() -> void:
	_ring_of(16, 25.5, func(i: int, _a: float, v: Vector3) -> void:
		var p := _at("gallop", v.x, v.z)
		if i % 2 == 0:
			Props.standing_stone(s, p - Vector3.UP * 0.5, 2.6 + (i % 5) * 0.4, 1.1, WispmireScenery.STONE.darkened(0.15), "", WispmireScenery.WISP, i * 31.0, Vector2(i - 8, 8 - i))
		else:
			Props.reeds(s, p, 2.0, 14, 0.9))
	for i in 46:
		var a := i * 0.33
		var p := _at("gallop", cos(a) * (18 - i * 0.12), sin(a) * (15 - i * 0.1))
		s.ball(Vector3(0.28, 0.05, 0.34), Vector3(p.x, Marsh.WATER + 0.03, p.z), Color(0.02, 0.03, 0.03), 0.1, 1)
	s.tube([_at("gallop", 0, -24) + Vector3(-5, 0, 0), _at("gallop", 0, -24) + Vector3(-4, 3.6, 0), _at("gallop", 0, -24) + Vector3(4, 3.6, 0), _at("gallop", 0, -24) + Vector3(5, 0, 0)], 0.3, 0.3, TIMBER, 7)


## The bones of an Irish elk, standing where it sank. Its antlers are wider than the path.
func _elk() -> void:
	var c := _at("elk", 0, 0)
	s.stuff = Sculpt.Stuff.BONE
	var bone := Props.BONE.darkened(0.15)
	s.begin(c + Vector3(0, -0.4, 0), 35, 2.6)
	var spine: Array = [Vector3(0, 1.9, -2.2), Vector3(0, 2.25, -1.0), Vector3(0, 2.3, 0.4), Vector3(0, 2.6, 1.4), Vector3(0, 3.3, 2.2)]
	s.tube(spine, 0.13, 0.1, bone, 7)
	for i in 8:
		var z := -1.5 + i * 0.36
		for side: float in [-1.0, 1.0]:
			s.tube([Vector3(0, 2.25, z), Vector3(side * 0.62, 1.9, z + 0.05), Vector3(side * 0.66, 1.2, z + 0.1), Vector3(side * 0.25, 0.85, z + 0.15)], 0.06, 0.035, bone, 5)
	for leg: Array in [[0.45, -1.9], [-0.45, -1.9], [0.45, 1.2], [-0.45, 1.2]]:
		s.tube([Vector3(leg[0] * 0.7, 2.0, leg[1]), Vector3(leg[0], 1.1, leg[1] + 0.25), Vector3(leg[0], 0, leg[1])], 0.1, 0.07, bone, 6)
	s.ball(Vector3(0.24, 0.26, 0.55), Vector3(0, 3.35, 2.6), bone, 0.05, 2)
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.15, 3.55, 2.4), Vector3(side * 0.9, 4.0, 2.3), Vector3(side * 1.7, 4.3, 2.2), Vector3(side * 2.5, 5.0, 2.4)], 0.11, 0.06, bone, 6)
		for k in 6:
			var from := Vector3(side * (1.0 + k * 0.28), 4.05 + k * 0.13, 2.3)
			s.tube([from, from + Vector3(side * 0.15, 0.55, 0.1), from + Vector3(side * (0.35 + k * 0.05), 1.0 + k * 0.08, 0.0)], 0.07, 0.02, bone, 5)
	s.end()
	s.stuff = Sculpt.Stuff.STONE


func _hoof() -> void:
	_ring_of(6, 5.0, func(i: int, a: float, v: Vector3) -> void:
		Props.boulder(s, _at("hoof", v.x, v.z), Vector3(1.9, 1.0 + (i % 3) * 0.3, 1.6), rad_to_deg(a), WispmireScenery.STONE))


func _herons() -> void:
	for p: Array in [[3, 2], [-4, 1], [1, -5], [-2, 5]]:
		_heron(_at("herons", p[0], p[1]), p[0] * 50.0)
	Props.gnarled_tree(s, _at("herons", 5, -4), 7.0, WispmireScenery.BARK)
	Scenery.birds(m, m.spot("herons") + Vector3(0, 11, 0), 13.0, 5, Color(0.3, 0.33, 0.36), 30.0)


func _heron(at: Vector3, turn: float) -> void:
	var gray := Color(0.5, 0.54, 0.57)
	s.begin(at, turn, 1.25)
	s.stuff = Sculpt.Stuff.WAX
	for side: float in [-0.06, 0.06]:
		s.tube([Vector3(side, 0, 0), Vector3(side, 0.35, 0.04), Vector3(side, 0.62, 0)], 0.014, 0.018, Color(0.35, 0.33, 0.24), 5)
	s.ball(Vector3(0.13, 0.15, 0.3), Vector3(0, 0.74, -0.03), gray, 0.03, 2, Vector3(-22, 0, 0))
	s.tube([Vector3(0, 0.82, 0.2), Vector3(0, 1.0, 0.34), Vector3(0, 1.16, 0.22), Vector3(0, 1.32, 0.28)], 0.05, 0.032, gray.lightened(0.25), 7)
	s.ball(Vector3(0.045, 0.045, 0.09), Vector3(0, 1.34, 0.32), gray.lightened(0.3), 0.0, 1)
	s.tube([Vector3(0, 1.34, 0.38), Vector3(0, 1.31, 0.62)], 0.018, 0.004, Color(0.75, 0.6, 0.25), 5)
	s.end()
	s.stuff = Sculpt.Stuff.STONE


# ------------------------------------------------------------ the washer's side

## Houses on stilts round a deck. The people drowned at table, and the tables are still laid.
func _crannog() -> void:
	for p: Array in [[-8.5, -6, 60.0], [8, -7.5, -50.0], [0, 9.5, 180.0]]:
		CourtProps.round_house(s, _at("crannog", p[0], p[1]), p[2])
		_solid(_at("crannog", p[0], p[1]), 3.0, 4.0)
	_ring_of(30, 15.8, func(i: int, _a: float, v: Vector3) -> void:
		var p := m.spot("crannog") + v
		s.stuff = Sculpt.Stuff.WOOD
		s.tube([p - Vector3.UP * 4, p + Vector3(0, 0.6 + (i % 4) * 0.5, 0)], 0.2, 0.17, TIMBER, 6))
	s.stuff = Sculpt.Stuff.STONE
	Props.table(s, _at("crannog", 1, 0), 20, Vector3(4.0, 0.9, 1.3))
	Props.candles(s, _at("crannog", 1, 0) + Vector3.UP * 0.9, 5)


func _weir() -> void:
	for side: float in [-1.0, 1.0]:
		for i in 14:
			var p := m.spot("weir") + Vector3(side * (1.6 + i * 0.75), 0, -5.5 + i * 0.95)
			s.stuff = Sculpt.Stuff.WOOD
			s.tube([p - Vector3.UP * 2, p + Vector3(0.05, 1.5, 0)], 0.09, 0.07, TIMBER, 5)
	s.stuff = Sculpt.Stuff.STONE
	for p: Array in [[-3, 3], [2, 4], [4, 0]]:
		Props.basket(s, _at("weir", p[0], p[1]), Color(0.16, 0.18, 0.14), 1.6)


## Flat stones in the shallows, and a wall of wet shrouds on three sides.
func _ford() -> void:
	for i in 5:
		var a := 0.35 + i * 1.15
		var v := Vector3(cos(a) * 15.0, 0, sin(a) * 15.0)
		var across := Vector3(-sin(a), 0, cos(a))
		_line(_at("ford", v.x - across.x * 5, v.z - across.z * 5), _at("ford", v.x + across.x * 5, v.z + across.z * 5), 4)
	for p: Array in [[0, -3, 2.2], [-4, 2, 1.6], [4, 3, 1.8]]:
		Props.boulder(s, _at("ford", p[0], p[1]), Vector3(p[2], 0.7, p[2] * 0.8), p[0] * 20.0, WispmireScenery.STONE.darkened(0.1))


# ------------------------------------------------------------ the queen's court

func _court() -> void:
	var y := Marsh.COURT_FLOOR
	var r := 1.0
	var ring := 0
	while r < 25.0:
		var n := maxi(9, roundi(r * TAU / 2.6))
		for i in n:
			var a0 := TAU * (i + 0.5 * (ring % 2)) / n + 0.04 / r
			var a1 := TAU * (i + 1 + 0.5 * (ring % 2)) / n - 0.04 / r
			var up := Vector3(0, y + s.rng.randf_range(0.05, 0.08), 0)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			s.stuff = Sculpt.Stuff.FLAGS
			s.quad(d0 * (r + 1.9) + up, d0 * (r + 0.05) + up, d1 * (r + 0.05) + up, d1 * (r + 1.9) + up, s.vary(Color(0.42, 0.42, 0.48), 0.08))
		r += 2.0
		ring += 1
	s.stuff = Sculpt.Stuff.STONE
	var all := s
	s = Sculpt.new(77)
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		if HollowHill._in_door(a, 25.0, 4.5):
			continue
		for k in 3:
			s.stuff = Sculpt.Stuff.BARK
			s.tube([d * 25.5 + Vector3(k - 1, y - 0.5, 1 - k), d * 25.0 + Vector3(0, 4, 0), d * 21.0 + Vector3(0, 9.5, 0), d * 12.0 + Vector3(k - 1, 14.0, 0)], 0.6, 0.2, WispmireScenery.BARK, 7)
		Props._lantern_body(s, d * 21.5 + Vector3(0, 3.0, 0), WispmireScenery.FAE, 2.0)
	s.stuff = Sculpt.Stuff.STONE
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		Scenery.lamp(m.hill.inside, Vector3(cos(a) * 17, y + 6, sin(a) * 17), WispmireScenery.FAE, 3.2, 24.0, 0.0)
	s.commit(m.hill.inside, 0.3)
	s = all


# ------------------------------------------------------------ ways, water and trees

func _ways() -> void:
	for w: Dictionary in m.ways:
		var pts: Array = w.points
		for i in pts.size() - 1:
			var a := Vector3(pts[i][0], pts[i][2], pts[i][1])
			var b := Vector3(pts[i + 1][0], pts[i + 1][2], pts[i + 1][1])
			var turn := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
			match String(w.kind):
				"togher":
					_planks(a, b, turn, float(w.width))
				"causeway", "hall":
					_slabs(a, b, turn, float(w.width))
				"bank":
					if i % 3 == 0:
						var p := a + (b - a).cross(Vector3.UP).normalized() * (3.0 if i % 2 == 0 else -3.0)
						Props.fern(s, Vector3(p.x, m.ground_at(p.x, p.z), p.z), 1.2)
				"under":
					if i % 4 == 2 and a.y < -3.0:
						Scenery.lamp(m, a + Vector3.UP * 2.0, WispmireScenery.WISP, 1.8, 8.0, 0.0)
						Props.mushroom(s, a + (b - a).cross(Vector3.UP).normalized() * 2.4, 2.0, Color(0.5, 0.62, 0.6), WispmireScenery.WISP)


## Split oak laid side by side, as in the real trackways found in Irish bogs.
func _planks(a: Vector3, b: Vector3, turn: float, wide: float) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 0.62))
	s.stuff = Sculpt.Stuff.PLANKS
	for k in n:
		if s.rng.randf() < 0.05:
			continue
		var p := a.lerp(b, (k + 0.5) / n)
		s.box(Vector3(wide + s.rng.randf_range(-0.9, 0.5), 0.1, 0.52), p + Vector3(s.rng.randf_range(-0.1, 0.1), 0.05, 0), s.vary(TIMBER, 0.2), Vector3(s.rng.randf_range(-1.5, 1.5), turn + s.rng.randf_range(-5, 5), s.rng.randf_range(-1.5, 1.5)))
	s.stuff = Sculpt.Stuff.STONE


func _slabs(a: Vector3, b: Vector3, turn: float, wide: float) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 1.5))
	var across := (b - a).cross(Vector3.UP).normalized()
	s.stuff = Sculpt.Stuff.FLAGS
	for k in n:
		for j in 4:
			var p := a.lerp(b, (k + 0.5) / n) + across * ((j - 1.5) * wide / 4.0 + s.rng.randf_range(-0.1, 0.1))
			s.box(Vector3(wide / 4.0 - 0.08, 0.14, 1.42), p + Vector3(0, s.rng.randf_range(0.0, 0.05), 0), s.vary(WispmireScenery.STONE, 0.1), Vector3(s.rng.randf_range(-2, 2), turn + s.rng.randf_range(-5, 5), s.rng.randf_range(-2, 2)))
	s.stuff = Sculpt.Stuff.STONE


## Reeds at the edges, tussocks and drowned trees in the water, moss and birches on the raised bog.
func _wild() -> void:
	var kinds: Array[ArrayMesh] = []
	for k in 6:
		var t := Sculpt.new(80 + k)
		match k:
			0: Props.reeds(t, Vector3.ZERO, 1.9, 13, 0.7, Color(0.42, 0.44, 0.22))
			1:
				t.ball(Vector3(1.0, 0.62, 0.9), Vector3.ZERO, WispmireScenery.PEAT_WET.lerp(WispmireScenery.MOSS, 0.5), 0.25, 2)
				Props.grass_tuft(t, Vector3(0, 0.45, 0), 1.0, WispmireScenery.SEDGE, 18)
				Props.grass_tuft(t, Vector3(0.4, 0.35, 0.2), 0.8, WispmireScenery.SEDGE, 12)
			2: Props.gnarled_tree(t, Vector3.ZERO, 8.0, WispmireScenery.BARK.darkened(0.2))
			3: Props.gnarled_tree(t, Vector3.ZERO, 6.0, WispmireScenery.BARK, Color(0.3, 0.36, 0.18))
			4: Props.grass_tuft(t, Vector3.ZERO, 0.75, WispmireScenery.SEDGE, 16)
			5: Props.fern(t, Vector3.ZERO, 1.2, WispmireScenery.MOSS)
		kinds.append(t.mesh())
	var spots: Array[Array] = []
	for k in kinds.size():
		var none: Array[Transform3D] = []
		spots.append(none)
	for i in 9000:
		var x := m.rng.randf_range(-Marsh.HALF + 3, Marsh.HALF - 3) + Marsh.CENTER.x
		var z := m.rng.randf_range(-Marsh.HALF + 3, Marsh.HALF - 3) + Marsh.CENTER.y
		var off := m.edge_at(x, z)
		if Vector2(x, z).length() < 62.0 or off > 42.0:
			continue
		var y := m.ground_at(x, z)
		var k := -1
		if off > 1.4 and y > 1.5:
			k = [4, 4, 5, 3, 4][i % 5] if off > 2.4 else 4
		elif off > 0.3 and off < 1.6 and y < 0.1:
			k = 0
		elif off >= 1.6:
			k = [1, 0, 1, 1, 2, 1, 0, 1, 1, 3][i % 10] if off > 5.0 else [1, 0][i % 2]
			y = Marsh.WATER - 0.15
		elif off > -1.6 and off < 0.0 and m.way_kind(Vector3(x, 0, z)) in ["bank", "rim"]:
			k = 4
		if k < 0:
			continue
		var big := m.rng.randf_range(0.7, 1.45)
		(spots[k] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, m.rng.randf() * TAU).scaled(Vector3.ONE * big), Vector3(x, y - 0.08, z)))
	for k in kinds.size():
		var far := 150.0 if k in [2, 3] else 70.0
		Scenery.scatter(m, kinds[k], spots[k], [], 40.0, far, k in [2, 3])
	Scenery.mist(m, Vector3(0, 0.5, 60), Vector3(340, 0.5, 330), 60, Color(0.6, 0.7, 0.6, 0.1), Vector2(8, 15))
