class_name MarshDressing
extends RefCounted
## What stands in the swamp: one landmark for every place, and between them the trees, tangles of
## roots and water plants of SwampKit.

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
	_ring()
	_crannog()
	if full:
		for id: String in ["landing", "reeds", "hags", "lines", "fairy", "king", "offer", "names", "gallop", "elk", "weir", "ford", "herons", "court"]:
			call("_" + id)
		s.commit(m, 0.35)
	_grow(full)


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
	CourtProps.ferry(s, m.spot("landing") + Vector3(0, -0.5, 16), 90, Vector2(4, -6), WispmireScenery.TRUE_WISP)
	CourtProps.ferry_landing(s, _at("landing", 0, 7), 0, 6.0, WispmireScenery.WISP)
	for i in 5:
		Props.urn(s, _at("landing", -7 + i * 0.8, -3 + (i % 2)), 1.0, Color(0.24, 0.17, 0.12))
	Props.bench(s, _at("landing", 6, 2), 70)
	# Those who came before you: boats nobody took home, and one that something bit in half.
	for p: Array in [[-4.8, 0.2, 25.0], [-9.5, 1.5, 60.0], [6.5, 5.0, -35.0], [2.6, 8.5, 10.0]]:
		Props.rowboat(s, _at("landing", p[0], p[1]) + Vector3.UP * 0.08, p[2], TIMBER)
		_solid(_at("landing", p[0], p[1]), 1.0, 1.1)
	_bitten_boat(Vector3(m.spot("landing").x - 1.5, 0.05, m.spot("landing").z + 3.2))
	Props.bones(s, _at("landing", -0.4, 0.6), 11, 1.3)
	Props.skull(s, _at("landing", 1.0, 1.2), 40, 1.3)
	# The mud it was dragged through, from the water up to the boat.
	for i in 14:
		s.ball(Vector3(0.5, 0.025, 0.42), _at("landing", -1.2 + 1.1 * sin(i * 0.5), 1.4 - i * 0.75) + Vector3.UP * 0.015, Color(0.11, 0.05, 0.035), 0.2, 1)
	Props.fish_rack(s, _at("landing", -6.5, 5.5), 25)
	Props.crate(s, _at("landing", -5.0, 2.6), 1.0, 20)
	Props.barrel(s, _at("landing", -6.2, 2.2), 1.0)
	Props.rope_coil(s, _at("landing", -4.0, 3.6))
	# Two lit posts show where the water begins, and that you have to go in.
	for x: float in [-3.5, 3.5]:
		Props.lantern_post(s, _at("landing", x, -8.5), 180, MarshLamp.WARM)
		Scenery.lamp(m, _at("landing", x, -8.5) + Vector3(0, 2.4, 0), MarshLamp.WARM, 2.0, 9.0, 0.0)


## Half a boat, its end torn off in a curve of tooth marks.
func _bitten_boat(at: Vector3) -> void:
	s.begin(at, 50, 1.0, Vector2(-9, 14))
	s.stuff = Sculpt.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var end := 0.5 - absf(1.6 - k) * 0.42 + (0.25 if side > 0.0 else 0.0)
			s.tube([Vector3(0, 0.15 + k * 0.17, -2.5), Vector3(side * (0.42 + k * 0.1), 0.02 + k * 0.17, -1.3), Vector3(side * (0.58 + k * 0.12), k * 0.17, end)], 0.1, 0.08, s.vary(TIMBER, 0.15), 5)
	for z: float in [-1.6, -0.7]:
		s.box(Vector3(1.2, 0.08, 0.28), Vector3(0, 0.38, z), s.vary(TIMBER, 0.1))
	s.stuff = Sculpt.Stuff.STONE
	s.end()


func _reeds() -> void:
	_ring_of(44, 9.6, func(i: int, _a: float, v: Vector3) -> void:
		Props.reeds(s, _at("reeds", v.x * (1.0 + (i % 3) * 0.13), v.z * (1.0 + (i % 3) * 0.13)) + Vector3.UP * 0.1, s.rng.randf_range(3.2, 4.8), 15, 1.1, Color(0.46, 0.44, 0.24)))


## Islands of old peat as tall as a house, undercut by the water.
func _hags() -> void:
	for p: Array in [[-13, 9, 5.0], [-12, -12, 6.0], [13, 9, 5.5], [3, -16, 4.5], [0, 17, 4.0]]:
		_hag(m.spot("hags") + Vector3(p[0], -0.9, p[1]), p[2])
		_solid(m.spot("hags") + Vector3(p[0], -0.9, p[1]), p[2] * 0.84, p[2] + 0.4)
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
	s.tube([a + Vector3.UP * 3.3, (a + b) * 0.5 + Vector3.UP * 2.95, b + Vector3.UP * 3.3], 0.02, 0.02, Props.ROPE.darkened(0.6), 4)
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
	const DOWN := 14
	const ACROSS := 12
	var tear := s.rng.randf() * TAU
	var cloth := s.vary(SHROUD, 0.12)
	for k in DOWN + 1:
		var row: Array[Vector3] = []
		for j in ACROSS + 1:
			var u := float(j) / ACROSS - 0.5
			var v := float(k) / DOWN
			var body := 0.28 * exp(-pow(u * 4.5, 2)) * smoothstep(0.1, 0.3, v) * (1.0 + 0.5 * exp(-pow((v - 0.22) * 9, 2)))
			row.append(top + along * u * wide * (1.0 - 0.12 * v) - Vector3.UP * (v * long + 0.07 * cos(u * 9) * (1.0 - v) + pow(v, 6) * (0.16 * sin(u * 13 + tear) + 0.09 * sin(u * 41 + tear))) + out * (body + 0.06 * v * sin(u * 23 + v * 3 + tear) + 0.02 * sin(u * 17)))
		grid.append(row)
	for k in DOWN:
		for j in ACROSS:
			# Wet and grey at the top, peat-brown where it drags.
			var c := cloth.darkened(0.45).lerp(Color(0.13, 0.1, 0.07, SHROUD.a), 0.85 * pow(float(k) / DOWN, 2.0))
			s.quad(grid[k][j], grid[k + 1][j], grid[k + 1][j + 1], grid[k][j + 1], c)
			s.quad(grid[k][j], grid[k][j + 1], grid[k + 1][j + 1], grid[k + 1][j], c)


func _fairy() -> void:
	var c := _at("fairy")
	Props.gnarled_tree(s, c, 9.5, Color(0.36, 0.3, 0.27), Color(0.5, 0.42, 0.46), 1.25)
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
		if i % 2 == 0:
			# These four hold the fog back, so they have to look lit (W8).
			var lamp := p + Vector3(-v.x, 0, -v.z).normalized() * 1.25 + Vector3(0, 3.1, 0)
			s.tube([p + Vector3(0, 4.3, 0), lamp + Vector3(0, 1.3, 0), lamp + Vector3(0, 0.45, 0)], 0.07, 0.05, Props.ROPE.darkened(0.3), 5)
			Props._lantern_body(s, lamp, WispmireScenery.TRUE_WISP, 1.7)
			Scenery.lamp(m, lamp, WispmireScenery.TRUE_WISP, 3.0, 11.0, 0.0)
		Props.standing_stone(s, p - Vector3.UP * 0.4, 5.4 + (i % 3) * 0.5, 1.9, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.4).darkened(0.35), "ogham", WispmireScenery.TRUE_WISP if i % 2 == 0 else WispmireScenery.WISP.darkened(0.3), rad_to_deg(atan2(-v.x, -v.z)), Vector2(i * 3 - 9, 6 - i * 2))
	var half := m.spot("ring")
	Props.flagstones(s, Rect2(half.x, half.z - 17, 18, 34), 0.07, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.4).darkened(0.35), _worn(half.x + 9.0, half.z, Vector2(9, 17)))
	# He herds wisps as others herd sheep: wattle pens at the edge, full of light.
	for p: Array in [[-17.5, 13.5], [-15, -16.5], [12, 19]]:
		_pen(half + Vector3(p[0], 0, p[1]))


## Flagstones with a ragged edge: fewer the nearer you come to it.
func _worn(x: float, z: float, half: Vector2) -> Callable:
	return func(px: float, pz: float) -> bool:
		var far := maxf(absf(px - x) / half.x, absf(pz - z) / half.y)
		return far < 0.72 + 0.28 * absf(sin(px * 12.9 + pz * 78.2))


## A wattle fence: crooked stakes, and hazel rods woven in and out of them. The ends of the rods are broken.
func _wattle(a: Vector3, b: Vector3, height: float) -> void:
	var was := s.stuff
	s.stuff = Sculpt.Stuff.WOOD
	var long := a.distance_to(b)
	var along := (b - a) / long
	var out := along.cross(Vector3.UP)
	var stakes := maxi(2, roundi(long / 0.55))
	for i in stakes + 1:
		var p := a.lerp(b, float(i) / stakes)
		s.tube([p - Vector3.UP * 0.6, p + out * s.rng.randf_range(-0.06, 0.06) + Vector3.UP * height * s.rng.randf_range(1.0, 1.35)], 0.05, 0.035, TIMBER.darkened(0.3), 5)
	var rows := int(height / 0.13)
	for k in rows:
		if k > rows - 4 and s.rng.randf() < 0.35:
			continue
		var line: Array = []
		var last := stakes if k < rows - 4 else s.rng.randi_range(1, stakes)
		for i in last * 2 + 1:
			var side := 0.07 * (1.0 if (i / 2 + k) % 2 == 0 else -1.0) * float((i + 1) % 2)
			line.append(a + along * long * i * 0.5 / stakes + out * side + Vector3.UP * (0.08 + k * 0.13 + s.rng.randf_range(-0.02, 0.02)))
		s.tube(line, 0.04, 0.03, s.vary(TIMBER.darkened(0.15), 0.25), 4)
	s.stuff = was


func _pen(c: Vector3) -> void:
	c.y = m.ground_at(c.x, c.z)
	_solid(c, 2.0, 1.6)
	for i in 10:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		_wattle(c + Vector3(cos(a), 0, sin(a)) * 2.1, c + Vector3(cos(b), 0, sin(b)) * 2.1, 1.1)
	Scenery.fireflies(m, c + Vector3.UP, Vector3(1.6, 0.9, 1.6), 14, WispmireScenery.WISP, Vector2(0.12, 0.26), true)
	Scenery.lamp(m, c + Vector3.UP * 1.3, WispmireScenery.WISP, 1.8, 7.0, 0.0)


# ------------------------------------------------------------ the king's side

func _king() -> void:
	var c := m.spot("king")
	Props.flagstones(s, Rect2(c.x + 10.5, c.z - 15, 11, 30), c.y + 0.08, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.35).darkened(0.3))
	# What was given to him hangs and lies round the pool: bog oak posts, torcs, and the cut peat of his grave.
	for i in 13:
		var a := 0.95 + i * 0.37
		var p := c + Vector3(-3 + cos(a) * 15.2, 0, 2 + sin(a) * 13.0)
		s.stuff = Sculpt.Stuff.WOOD
		var tall := 2.2 + (i * 7 % 5) * 0.45
		s.tube([p - Vector3.UP, p + Vector3(0.06, tall * 0.6, 0), p + Vector3(cos(a) * -0.35, tall, sin(a) * -0.35)], 0.2, 0.12, TIMBER.darkened(0.35), 7)
		if i % 3 == 0:
			CourtProps.torc(s, p + Vector3(cos(a) * -0.3, tall - 0.35, sin(a) * -0.3), 0.42, Vector3(80, rad_to_deg(-a), 0), Props.BRONZE)
		elif i % 3 == 1:
			Props.skull(s, p + Vector3(cos(a) * -0.35, tall, sin(a) * -0.35), rad_to_deg(-a) - 90.0, 1.3)
	for p: Array in [[-17, -12, 20.0], [-19, 11, -35.0], [-4, -17.5, 80.0], [-3, 19, 95.0]]:
		_peat_stack(c + Vector3(p[0], 0, p[1]), p[2])
	for z: float in [-10.0, 10.0]:
		Props.standing_stone(s, c + Vector3(18, 0, z), 5.2, 1.8, WispmireScenery.STONE, "ogham", WispmireScenery.TRUE_WISP, -90)
	# Wicker figures stand in the water round his room, looking in.
	for i in 9:
		var a := 1.1 + i * 0.5
		CourtProps.wicker_giant(s, c + Vector3(cos(a) * 27.5, -0.8, sin(a) * 27.5), rad_to_deg(atan2(-cos(a), -sin(a))))


## Cut peat, stacked to dry.
func _peat_stack(at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	s.stuff = Sculpt.Stuff.PEAT
	for y in 5:
		for k in 7 - y:
			s.box(Vector3(0.55, 0.26, 0.95), Vector3((k - (6 - y) * 0.5) * 0.58, 0.14 + y * 0.27, 0), s.vary(WispmireScenery.PEAT.darkened(0.1), 0.15), Vector3(0, s.rng.randf_range(-8, 8), 0))
	s.stuff = Sculpt.Stuff.STONE
	s.end()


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
	# Hundreds of small gifts at the foot of the stone, and hands that reach up out of the mud for them.
	Props.hoard(s, _at("offer", 0, 0.6), Vector3(2.6, 0.45, 1.6), 260)
	Props.candles(s, _at("offer", 1.9, -0.6), 6)
	Props.candles(s, _at("offer", -1.9, -0.4), 5)
	Scenery.lamp(m, _at("offer", 0, 2.2) + Vector3.UP * 1.2, Color(1.0, 0.68, 0.36), 1.8, 9.0, 0.0)
	for i in 7:
		var a := 0.5 + i * 0.9
		_hand(_at("offer", cos(a) * 3.6, sin(a) * 3.0), rad_to_deg(-a) - 90.0)
	Props.standing_stone(s, _at("offer", 0, -2), 3.2, 2.4, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.4).darkened(0.3), "ogham", WispmireScenery.TRUE_WISP, 20, Vector2(-8, 4))


## An arm of bog oak brown skin, palm up.
func _hand(at: Vector3, turn: float) -> void:
	s.begin(at, turn, s.rng.randf_range(1.0, 1.35))
	s.stuff = Sculpt.Stuff.PEAT
	var skin := Color(0.17, 0.11, 0.07)
	s.tube([Vector3(0, -0.3, 0), Vector3(0, 0.35, 0.05), Vector3(0, 0.62, 0.16)], 0.085, 0.06, skin, 7)
	s.ball(Vector3(0.1, 0.05, 0.11), Vector3(0, 0.68, 0.24), skin, 0.05, 2)
	for f in 5:
		var x := (f - 2) * 0.045
		s.tube([Vector3(x, 0.69, 0.3), Vector3(x * 1.7, 0.75, 0.42), Vector3(x * 1.9, 0.85, 0.47)], 0.024, 0.014, skin, 5)
	s.stuff = Sculpt.Stuff.STONE
	s.end()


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
			Props.standing_stone(s, p - Vector3.UP * 0.3, s.rng.randf_range(2.4, 4.0), 1.0, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.45).darkened(0.3), "ogham", WispmireScenery.TRUE_WISP if ix == 3 and iz == 2 else WispmireScenery.STONE.darkened(0.55), s.rng.randf_range(-20, 20), Vector2(s.rng.randf_range(-12, 12), s.rng.randf_range(-12, 12)))
			_solid(p, 0.55, 2.5)
			# Somebody still comes here: a grave mound, and a candle or a bowl before every other stone.
			s.stuff = Sculpt.Stuff.PEAT
			s.ball(Vector3(0.75, 0.3, 1.25), p + Vector3(0, 0, 1.6), WispmireScenery.PEAT.darkened(0.25), 0.12, 2)
			s.stuff = Sculpt.Stuff.STONE
			if (ix + iz) % 2 == 0:
				Props.candles(s, p + Vector3(0.5, 0, 0.9), 4)
			else:
				Props.urn(s, p + Vector3(-0.5, 0, 0.9), 0.6, WispmireScenery.PEAT)
	# One grave is open, and its stone has no name yet.
	var open := _at("names", 1.0, 9.0)
	s.stuff = Sculpt.Stuff.PEAT
	s.box(Vector3(1.3, 0.05, 2.4), open + Vector3(0, 0.05, 0), Color(0.01, 0.01, 0.01))
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.5, 0.45, 1.5), open + Vector3(side * 1.15, 0, 0), WispmireScenery.PEAT.darkened(0.15), 0.2, 2)
	s.stuff = Sculpt.Stuff.STONE
	Props.standing_stone(s, open - Vector3(0, 0.2, 1.9), 2.2, 0.9, WispmireScenery.STONE.darkened(0.35))
	Scenery.lamp(m, _at("names", 0, 1) + Vector3.UP * 1.0, Color(1.0, 0.68, 0.36), 1.4, 11.0, 0.0)


const TOWER_R := 4.2
const DECK := 15.0
## How many times the stair goes round the tower.
const TURNS := 2.5

## How far the tower leans, in degrees, towards the east.
const LEAN := 5.0

## A round tower that leans out over the bog. A ramp winds up the outside, above the fog.
func _tower() -> void:
	var c := _at("tower", 0, -1)
	# The stair leans with it: everything below goes through the same tilt.
	var lean := Basis(Vector3.BACK, deg_to_rad(-LEAN))
	CourtProps.round_tower(s, c, 27.0, TOWER_R, WispmireScenery.TRUE_WISP, Vector2(0, -LEAN), true)
	var trunk := Scenery.block_round(m, TOWER_R + 0.1, 30.0, c)
	trunk.transform = Transform3D(lean, c + lean * Vector3(0, 14.5, 0))
	# It broke when it sank. What fell lies in the water, and two lit posts mark the foot of the stair.
	CourtProps.fallen_tower(s, _at("tower", 9.5, -9.0), 35)
	Props.rubble(s, _at("tower", 6.0, -6.5), 2.6, 16, WispmireScenery.STONE.darkened(0.2))
	for p: Array in [[-2.2, 9.0], [1.4, 9.6]]:
		Props.lantern_post(s, _at("tower", p[0], p[1]), 0, MarshLamp.WARM)
		Scenery.lamp(m, _at("tower", p[0], p[1]) + Vector3(0, 2.4, 0), MarshLamp.WARM, 2.0, 8.0, 0.0)
	const PIECES := 86
	for i in PIECES:
		var a := PI * 0.5 + TAU * TURNS * i / PIECES
		var r := TOWER_R + 1.55
		var y := DECK * (i + 0.5) / PIECES - 0.3
		var arc := TAU * TURNS * r / PIECES
		var pitch := atan2(DECK / PIECES, arc)
		var at := c + lean * Vector3(cos(a) * r, y, sin(a) * r)
		# Runs along the way you walk, and tips up with it.
		var turn := lean * Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -pitch)
		_slab(at, turn, Vector3(3.0, 0.3, arc + 0.55))
		if i % 4 == 0:
			s.tube([c + lean * Vector3(cos(a) * TOWER_R, y - 1.9, sin(a) * TOWER_R), at + Vector3(cos(a) * 1.0, -0.2, sin(a) * 1.0)], 0.14, 0.12, TIMBER, 5)
			s.tube([at + Vector3(cos(a) * 1.4, 0, sin(a) * 1.4), at + Vector3(cos(a) * 1.4, 1.2, sin(a) * 1.4)], 0.07, 0.06, TIMBER, 5)
	# A platform at the end, to stand and look.
	var e := PI * 0.5 + TAU * TURNS
	_slab(c + lean * (Vector3(cos(e) * (TOWER_R + 2.4), DECK - 0.35, sin(e) * (TOWER_R + 2.4)) + Vector3(-sin(e), 0, cos(e)) * 2.2), lean * Basis(Vector3.UP, -e), Vector3(5.2, 0.3, 5.0))


func _slab(at: Vector3, turn: Basis, size: Vector3) -> void:
	var body := Scenery.block(m, size, at)
	body.basis = turn
	s.stuff = Sculpt.Stuff.PLANKS
	s.pen = Transform3D(turn, at)
	s.box(size, Vector3.ZERO, s.vary(TIMBER, 0.15))
	s.pen = Transform3D.IDENTITY
	s.stuff = Sculpt.Stuff.STONE


# ------------------------------------------------------------ the mare's side

## A flat sheet of water, hoof prints that don't fill, and posts nobody ties a horse to twice.
func _gallop() -> void:
	# Her eight standing stones come with the fight: scripts/bosses/dorcha.gd.
	_ring_of(16, 25.5, func(_i: int, _a: float, v: Vector3) -> void:
		Props.reeds(s, _at("gallop", v.x, v.z), 2.0, 14, 0.9))
	# Where her riders ended: carts without horses.
	for p: Array in [[-17.5, 16.0, 40.0], [20.0, 13.0, -70.0], [-22.0, -9.0, 110.0]]:
		var at := _at("gallop", p[0], p[1])
		Props.cart(s, at + Vector3.UP * 0.1, p[2])
		_solid(at, 1.5, 2.2)
		Props.bones(s, at + Vector3(1.9, 0.38, 0.4), 6, 0.9)
	for i in 46:
		var a := i * 0.33
		var p := _at("gallop", cos(a) * (18 - i * 0.12), sin(a) * (15 - i * 0.1))
		s.ball(Vector3(0.28, 0.05, 0.34), Vector3(p.x, Marsh.WATER + 0.03, p.z), Color(0.02, 0.03, 0.03), 0.1, 1)
	s.tube([_at("gallop", 0, -24) + Vector3(-5, 0, 0), _at("gallop", 0, -24) + Vector3(-4, 3.6, 0), _at("gallop", 0, -24) + Vector3(4, 3.6, 0), _at("gallop", 0, -24) + Vector3(5, 0, 0)], 0.3, 0.3, TIMBER, 7)


## The bones of an Irish elk, standing where it sank. Its antlers are wider than the path.
func _elk() -> void:
	var c := _at("elk", 0, 0)
	s.stuff = Sculpt.Stuff.BONE
	# Old bone: brown with peat, and green where the moss has climbed it.
	var bone := Color(0.3, 0.25, 0.16, Props.BONE.a)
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
	# Moss hangs from the ribs and antlers, and the spears that killed it still stand in it.
	for i in 12:
		var v := Vector3(0, 0, -3.6 + i * 0.5).rotated(Vector3.UP, deg_to_rad(35.0))
		Props.hanging(s, c + v + Vector3(0, 5.2 if i < 9 else 6.6, 0), 1.7, 5, 0.5, Color(0.16, 0.2, 0.09))
		if i % 2 == 0:
			s.ball(Vector3(0.5, 0.16, 0.5), c + v + Vector3(0, 5.55 if i < 8 else 7.2, 0), WispmireScenery.MOSS.darkened(0.35), 0.25, 2)
	for p: Array in [[2.2, 1.6, 24.0], [-2.4, -1.2, -28.0], [1.2, -2.8, 16.0]]:
		Props.spear(s, c + Vector3(p[0], 0.2, p[1]), 4.4, Vector3(p[2] * 0.6, 0, p[2]))
	s.stuff = Sculpt.Stuff.STONE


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
	# The village stands on a floor of planks over the water, not on a hill.
	s.stuff = Sculpt.Stuff.PLANKS
	for i in 46:
		var z := (i - 22.5) * 0.69
		var half := sqrt(maxf(0.0, 15.7 * 15.7 - z * z))
		for cut: Array in [[-half - 0.3 * (i % 3), -half * 0.33], [-half * 0.33, half * 0.4], [half * 0.4, half + 0.35 * (i % 2)]]:
			var long: float = cut[1] - cut[0] - 0.05
			if long > 0.3 and s.rng.randf() > 0.04:
				s.box(Vector3(long, 0.16, 0.63), _at("crannog", (cut[0] + cut[1]) * 0.5, z) * Vector3(1, 0, 1) + Vector3.UP * (m.spot("crannog").y + 0.01), s.vary(TIMBER.darkened(0.15), 0.25), Vector3(0, s.rng.randf_range(-1, 1), s.rng.randf_range(-0.3, 0.3)))
	s.stuff = Sculpt.Stuff.STONE
	for p: Array in [[-3.5, -12, 20.0], [12.5, 2.5, 95.0]]:
		Props.fish_rack(s, _at("crannog", p[0], p[1]), p[2])
	for p: Array in [[11, 6.5], [-12.5, 1.5], [-11.8, 2.6]]:
		Props.barrel(s, _at("crannog", p[0], p[1]), 1.0)
	# Something has dragged the people out: a smear across the planks, and the table still laid.
	for i in 16:
		var v := Vector2(2.5, 2.5).lerp(Vector2(13.0, 9.5), i / 15.0)
		s.ball(Vector3(0.4, 0.02, 0.26), _at("crannog", v.x + 0.3 * sin(i * 1.3), v.y) + Vector3.UP * 0.09, Color(0.12, 0.02, 0.015), 0.15, 1)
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
		# Woven between the posts, so the two arms really lead into the trap.
		var near := _at("weir", side * 1.6, -5.5)
		var wide := _at("weir", side * 11.35, 6.85)
		_wattle(near, wide, 1.25)
		var fence := Scenery.block(m, Vector3(0.3, 2.6, near.distance_to(wide)), (near + wide) * 0.5)
		fence.basis = Basis.looking_at(wide - near)
	# The catch: eels as thick as an arm, hung up to dry and still moving a little.
	for p: Array in [[-6.5, -4.5, 30.0], [7, -5, -35.0]]:
		var c := _at("weir", p[0], p[1])
		Props.fish_rack(s, c, p[2])
	s.stuff = Sculpt.Stuff.WOOD
	var beam := [_at("weir", -1.8, -5.6) * Vector3(1, 0, 1) + Vector3.UP * 2.3, _at("weir", 1.8, -5.6) * Vector3(1, 0, 1) + Vector3.UP * 2.35]
	for p: Vector3 in beam:
		s.tube([p - Vector3.UP * 4, p + Vector3.UP * 0.3], 0.14, 0.11, TIMBER, 6)
	s.tube(beam, 0.1, 0.1, TIMBER, 6)
	s.stuff = Sculpt.Stuff.STONE
	for i in 8:
		var top: Vector3 = (beam[0] as Vector3).lerp(beam[1], (i + 0.5) / 8.0)
		var long := 1.0 + (i * 5 % 4) * 0.22
		s.tube([top, top + Vector3(0.05, -long * 0.4, 0.05), top + Vector3(-0.06, -long * 0.75, -0.04), top + Vector3(0.04, -long, 0.05)], 0.075, 0.025, Color(0.06, 0.07, 0.05), 7)
	for p: Array in [[-3, 3], [2, 4], [4, 0]]:
		Props.basket(s, _at("weir", p[0], p[1]), Color(0.16, 0.18, 0.14), 1.6)


## Flat stones in the shallows, and a wall of wet shrouds on three sides.
func _ford() -> void:
	for i in 5:
		var a := 0.35 + i * 1.15
		var v := Vector3(cos(a) * 15.0, 0, sin(a) * 15.0)
		var across := Vector3(-sin(a), 0, cos(a))
		_line(_at("ford", v.x - across.x * 5, v.z - across.z * 5), _at("ford", v.x + across.x * 5, v.z + across.z * 5), 4)
	# The crossing: two bent rows of flat stones with the washing stone in the middle.
	for i in 22:
		var x := (i - 10.5) * 1.75
		if absf(x) < 2.6:
			continue
		var at := m.spot("ford") + Vector3(x, 0, 2.4 * sin(x * 0.16) + 0.35 * sin(i * 2.1))
		at.y = Marsh.WATER - 0.12
		Props.boulder(s, at, Vector3(0.8 + 0.12 * (i % 3), 0.34, 0.68), i * 47.0, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.4).darkened(0.55))
	var wash := m.spot("ford") + Vector3(0, 0, -1.2)
	wash.y = Marsh.WATER - 0.1
	Props.boulder(s, wash, Vector3(1.9, 0.95, 1.3), 15, WispmireScenery.STONE.lerp(WispmireScenery.MOSS, 0.2).darkened(0.55))
	# She washes the armour of those about to die. The water round the stone has gone red.
	Props.shield(s, wash + Vector3(0.5, 0.98, 0.1), 0.55, Color(0.22, 0.05, 0.04), Props.BRONZE.darkened(0.3), Vector3(-78, 0, 12))
	Props.sword(s, wash + Vector3(-0.9, 1.35, 0.5), 1.4, Vector3(168, 30, 10))
	Props.basket(s, wash + Vector3(-1.9, 0.0, 0.3), SHROUD.darkened(0.5), 1.5)
	s.stuff = Sculpt.Stuff.STONE
	for i in 9:
		var a := i * 0.7
		s.ball(Vector3(0.9 + i % 3 * 0.35, 0.012, 0.6), wash + Vector3(cos(a) * (1.5 + i * 0.22), 0.115, sin(a) * (1.2 + i * 0.2)), Color(0.09, 0.006, 0.006), 0.2, 2)
	for side: float in [-1.0, 1.0]:
		var foot := m.spot("ford") + Vector3(side * 20.0, 0, 2.4 * sin(side * 20.0 * 0.16))
		foot.y = m.ground_at(foot.x, foot.z)
		Props.lantern_post(s, foot, side * 90.0, MarshLamp.WARM)
		Scenery.lamp(m, foot + Vector3.UP * 2.4, MarshLamp.WARM, 2.0, 9.0, 0.0)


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
		Scenery.lamp(m.hill, Vector3(cos(a) * 17, y + 6, sin(a) * 17), WispmireScenery.FAE, 3.2, 24.0, 0.0)
	s.commit(m.hill, 0.3)
	s = all


# ------------------------------------------------------------ ways, water and trees

## Trees, roots and plants. `full` off leaves out what you can walk through.
func _grow(full: bool) -> void:
	var trees: Array[Vector3] = _stand_trees()
	for at in trees:
		_solid(Vector3(at.x, Marsh.BED, at.z), 0.75, 7.0)
	for t: Array in m.tangles:
		_solid(Vector3(t[0], Marsh.BED, t[1]), float(t[2]) * 0.92, 4.5)
	if not full:
		return
	var big: Array[ArrayMesh] = [SwampKit.tree(11, 11.0), SwampKit.tree(12, 13.5), SwampKit.tree(13, 9.5), SwampKit.tree(14, 15.0)]
	var spots: Array[Array] = _lists(big.size())
	for i in trees.size():
		spots[i % big.size()].append(_turned(trees[i], m.rng.randf_range(0.8, 1.2)))
	# The forest on the banks, a wall of trunks that the fog closes.
	for i in 5200:
		var at := _somewhere()
		var off := m.edge_at(at.x, at.z)
		if off > 1.5 and off < 15.0 and Vector2(at.x, at.z).length() > 68.0:
			at.y = m.ground_at(at.x, at.z) - 0.5
			spots[i % big.size()].append(_turned(at, m.rng.randf_range(0.7, 1.15)))
	# A tree grows out of every third tangle.
	for i in range(0, m.tangles.size(), 3):
		spots[i % big.size()].append(_turned(Vector3(m.tangles[i][0], Marsh.WATER, m.tangles[i][1]), m.rng.randf_range(0.6, 1.0)))
	for k in big.size():
		_scatter(big[k], spots[k], 130.0, true)
	var knots: Array[ArrayMesh] = [SwampKit.tangle(21), SwampKit.tangle(22), SwampKit.tangle(23), SwampKit.tangle(24)]
	spots = _lists(knots.size())
	for i in m.tangles.size():
		var t: Array = m.tangles[i]
		spots[i % knots.size()].append(_turned(Vector3(t[0], Marsh.WATER, t[1]), float(t[2]) * 0.56))
	for k in knots.size():
		_scatter(knots[k], spots[k], 70.0, true)
	_plants(trees)
	Scenery.mist(m, Vector3(Marsh.CENTER.x, 0.4, Marsh.CENTER.y), Vector3(330, 0.5, 330), 110, Color(0.6, 0.7, 0.6, 0.12), Vector2(8, 15))


func _plants(trees: Array[Vector3]) -> void:
	var small: Array[ArrayMesh] = [SwampKit.knees(31), SwampKit.log_(32), SwampKit.pads(33), SwampKit.pads(34), SwampKit.reeds(35, 2.1), SwampKit.reeds(36, 1.5), SwampKit.ferns(37), SwampKit.ferns(38)]
	var spots: Array[Array] = _lists(small.size())
	for at in trees:
		spots[0].append(_turned(at + Vector3(m.rng.randf_range(-2.6, 2.6), 0, m.rng.randf_range(-2.6, 2.6)), m.rng.randf_range(0.7, 1.1)))
		spots[6].append(_turned(at + Vector3(m.rng.randf_range(-2.2, 2.2), 0, m.rng.randf_range(-2.2, 2.2)), m.rng.randf_range(0.6, 1.0)))
	for p: Dictionary in m.places.values():
		if p.kind in ["court", "door"] or p.y < -0.3:
			continue
		# A green rim round every dry place.
		for i in int(p.radius * 2.4):
			var at := Vector3(p.x, 0, p.z) + Vector3(float(p.radius) + m.rng.randf_range(-1.0, 3.2), 0, 0).rotated(Vector3.UP, m.rng.randf() * TAU)
			at.y = m.ground_at(at.x, at.z) - 0.25
			spots[[6, 7, 4][i % 3]].append(_turned(at, m.rng.randf_range(0.6, 1.1)))
	for i in 9000:
		var at := _somewhere()
		var off := m.edge_at(at.x, at.z)
		if off > 1.0 or Vector2(at.x, at.z).length() < 58.0 or _in_a_fight(at, 0.0):
			continue
		if not m.is_wet(at.x, at.z):
			at.y = m.ground_at(at.x, at.z) - 0.25
			spots[6 + i % 2].append(_turned(at, m.rng.randf_range(0.6, 1.1)))
			continue
		var k := 2 + i % 2
		if off > -4.0:
			k = [4, 5, 6, 7, 4][i % 5]
		elif i % 7 == 0:
			k = 4 + (i / 7) % 4
		elif i % 41 == 0:
			k = 1
		elif i % 3 == 0:
			continue
		spots[k].append(_turned(at, m.rng.randf_range(0.7, 1.35)))
	for k in small.size():
		_scatter(small[k], spots[k], 55.0, false)


## Single trees in the water, never in a boss's room, in a place or on top of something that hides.
func _stand_trees() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for i in 7000:
		var at := _somewhere()
		if m.edge_at(at.x, at.z) > -2.0 or Vector2(at.x, at.z).length() < 74.0 or _in_a_fight(at, 4.0):
			continue
		if m.tangles.any(func(t: Array) -> bool: return Vector2(t[0] - at.x, t[1] - at.z).length() < float(t[2]) + 3.4):
			continue
		if m.lurkers.any(func(l: Array) -> bool: return Vector2(l[1] - at.x, l[2] - at.z).length() < 3.5):
			continue
		if found.all(func(o: Vector3) -> bool: return o.distance_to(at) > 5.2):
			found.append(at)
	return found


func _in_a_fight(at: Vector3, room: float) -> bool:
	for p: Dictionary in m.places.values():
		if p.kind != "court" and Vector2(p.x - at.x, p.z - at.z).length() < float(p.radius) + room - (0.0 if p.kind == "boss" else 2.0):
			return true
	return false


func _somewhere() -> Vector3:
	return Vector3(Marsh.CENTER.x + m.rng.randf_range(-1, 1) * (Marsh.HALF - 3), Marsh.WATER, Marsh.CENTER.y + m.rng.randf_range(-1, 1) * (Marsh.HALF - 3))


func _turned(at: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, m.rng.randf() * TAU).scaled(Vector3.ONE * size), at)


static func _lists(many: int) -> Array[Array]:
	var all: Array[Array] = []
	for i in many:
		var none: Array[Transform3D] = []
		all.append(none)
	return all


func _scatter(mesh: ArrayMesh, spots: Array, far: float, shadows: bool) -> void:
	Scenery.scatter(m, mesh, spots, [], 30.0, far, shadows)
