class_name LayoutMixes
extends RefCounted
## Three ways to add "you can get lost here" to Down Through the City. Each changes one part:
##   under    The Undercity: a maze of drains under the streets, with two back doors into the well
##   crooked  The Crooked Streets: the streets themselves become a maze of alleys
##   tide     The Turning Tide: the bell raises and lowers the sea, so the way changes (--tide=high)
## Mazes are drawn on squares of 7 metres. Prototype only.

const CELL := 7.0
const HALL := 5.5
## Floors under the city: level with the well's third landing (east) and its fifth (west).
const UPPER := -23.5
const LOWER := -32.5
const BED := -14.8
const HIGH_WATER := -11.6
## Where Oran the Tollman waits, in the mega dungeon.
const TOLL_YARD := Vector3(-56, -14, 56)
## The middle of the four roofs where Dahan fights.
const HALL_ROOF := Vector3(58, -6.5, -50)
const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const VIOLET := Color(0.8, 0.5, 1.0)
## The Great Cistern (layout LY3): a hall 49 by 35 metres and 16 high, by its squares. A causeway crosses
## it at the height of the upper drains, and its floor is level with the lower ones.
const CISTERN := Rect2i(-6, 8, 7, 5)
const CISTERN_HIGH := 15.8
## Storeys of the city's houses (LY1). Every one is a finished piece ChatGPT can swap: tenement_4 and so on.
const STOREYS: Array[int] = [4, 6, 8]
const STOREY := 3.6
## House fronts stand this far into the alley, so 7 metres of street become 5.6 (LY2).
const FRONT := 0.7

var kit: LayoutKit
## Floors below the streets, kept apart so the map can draw them on their own.
var below: Array[Array] = []
## Square -> height of its floor.
var _cells: Dictionary[Vector2i, float] = {}
## Sloping squares: square -> {way, from, to}, going down along `way`.
var _slopes: Dictionary[Vector2i, Dictionary] = {}
## Squares cut out of the canal bed, where stairs and drops go down.
var _holes: Array[Vector2i] = []
## Squares with a higher roof: the two boss halls.
var _tall: Dictionary[Vector2i, float] = {}
var _bed: float = BED
var _mega: bool = false
## The smugglers' tunnel comes out in the cistern (SC14). Only with the cave start.
var tunnel: bool = false
## How far the sea wall moved out from the first shape (LY6).
var grown: float = 0.0
## Small squares where alleys meet: room for a fight.
var courts: Array[Vector3] = []


func _init(p_kit: LayoutKit) -> void:
	kit = p_kit


static func spot(c: Vector2i, y: float) -> Vector3:
	return Vector3(c.x * CELL, y, c.y * CELL)


# ------------------------------------------------------------ 1: the Undercity

func plan_undercity(mega: bool = false) -> void:
	_mega = mega
	if mega:
		_plan_mega()
		return
	for l: Array in [[5, 0, 8, 0], [8, -6, 8, 5], [8, 5, -3, 5], [5, 3, 8, 3], [5, 3, 5, 5], [8, -6, -2, -6], [3, -6, 3, -9], [3, -9, 6, -9],
			[-2, -6, -2, -9], [-2, -9, -8, -9], [-1, 5, -1, 7], [9, -3, 9, -3], [-5, -9, -5, -7]]:
		_carve(l[0], l[1], l[2], l[3], UPPER)
	_carve_room(-2, 8, 0, 10, UPPER)
	_carve_room(10, -4, 11, -2, UPPER)
	for l: Array in [[-5, 0, -8, 0], [-8, -5, -8, 5], [-8, 5, -7, 5], [-8, -3, -5, -3], [-9, 5, -9, 5], [-5, 3, -8, 3]]:
		_carve(l[0], l[1], l[2], l[3], LOWER)
	_carve_room(-11, 4, -10, 6, LOWER)
	# From the upper drains to the lower ones, north and south.
	_slope(Vector2i(-4, 5), Vector2i(-1, 0), UPPER, LOWER)
	_slope(Vector2i(-8, -8), Vector2i(0, 1), UPPER, LOWER)
	# From the streets down: market cellar, choir drain, chapel crypt.
	_slope(Vector2i(3, 8), Vector2i(0, -1), LayoutMixes.street(), UPPER, true)
	_slope(Vector2i(8, -9), Vector2i(0, 1), LayoutMixes.street(), UPPER, true)
	_slope(Vector2i(-7, -12), Vector2i(0, 1), LayoutMixes.street(), UPPER, true)
	# The harbour drain: a hole you jump into.
	_holes.append(Vector2i(-11, 5))


## The drains as part 1 of the mega dungeon: in from the beach, two boss halls, out by the well.
func _plan_mega() -> void:
	for l: Array in [[1, 16 + int(grown / CELL), 1, 12], [-1, 5, -1, 7], [8, -6, 8, 5], [8, 5, -3, 5], [5, 0, 8, 0], [5, 3, 8, 3], [5, 3, 5, 5],
			[8, -6, -2, -6], [3, -6, 3, -9], [3, -9, 6, -9], [-2, -6, -2, -9], [-2, -9, -8, -9], [9, -3, 9, -3], [-5, -9, -5, -7]]:
		_carve(l[0], l[1], l[2], l[3], UPPER)
	# The long way to the Drainwarden, whose hall is out under the sea.
	_carve(8, -3, 17 + int(grown / CELL), -3, UPPER)
	for l: Array in [[-5, 0, -8, 0], [-8, -5, -8, 5], [-8, 5, -7, 5], [-9, -3, -9, -3], [-5, 3, -8, 3], [-9, 3, -10, 3], [-7, 9, -8, 9], [-8, 9, -8, 6]]:
		_carve(l[0], l[1], l[2], l[3], LOWER)
	_hall(-13, -5, -10, -2, LOWER, CISTERN_HIGH)
	_hall(CISTERN.position.x, CISTERN.position.y, CISTERN.end.x - 1, CISTERN.end.y - 1, LOWER, CISTERN_HIGH)
	_slope(Vector2i(-4, 5), Vector2i(-1, 0), UPPER, LOWER)
	_slope(Vector2i(-8, -8), Vector2i(0, 1), UPPER, LOWER)


func _hall(x0: int, z0: int, x1: int, z1: int, y: float, high: float) -> void:
	_carve_room(x0, z0, x1, z1, y)
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			_tall[Vector2i(x, z)] = high


## From a pit on the beach, under the sea wall, to the first square of the drains.
func way_in_from_the_beach() -> void:
	var top := Vector3(7, 0, 160 + grown)
	var foot := Vector3(7, UPPER, 117 + grown)
	kit.stairs(top, foot, CELL, 1.2)
	kit.deck(Vector3(7, UPPER, 116 + grown), Vector2(CELL, 3), 0, 1.0)
	for x: float in [3.5, 10.5]:
		var n := 9
		for i in n:
			var a := top.lerp(foot, float(i) / n)
			var b := top.lerp(foot, float(i + 1) / n)
			var high := minf(a.y + 6.0, 0.9 if b.z > 147.0 + grown else -2.9) - b.y
			kit.wall(Vector3(x, b.y, a.z), Vector3(x, b.y, b.z), high, 0.8)
			if b.z <= 147.0 + grown and x < 5.0:
				_lid(Vector3(3.5, minf(a.y + 6.0, -2.9), b.z), Vector2(CELL, a.z - b.z))
	_lid(Vector3(3.5, UPPER + HALL, 114.5 + grown), Vector2(CELL, 3))
	for x: float in [3.5, 10.5]:
		kit.wall(Vector3(x, UPPER, 117.2 + grown), Vector3(x, UPPER, 115.4 + grown), HALL, 0.8)
	kit.lamp(Vector3(9.6, -0.1, 161.5 + grown))
	kit.arch(Vector3(7, -6.9, 146.0 + grown), 0, 5.4, 1.4)
	for z: float in [138.0, 126.0]:
		kit.lamp(Vector3(4.4, top.lerp(foot, inverse_lerp(160.0, 117.0, z)).y, z + grown), LayoutKit.LAMP, 4.5, 16.0)


func _lid(corner: Vector3, size: Vector2) -> void:
	var q: Array[Vector3] = [corner, corner + Vector3(size.x, 0, 0), corner + Vector3(size.x, 0, size.y), corner + Vector3(0, 0, size.y)]
	kit.s.quad(q[0], q[1], q[2], q[3], LayoutKit.STONE.darkened(0.35))


static func street() -> float:
	return -14.0


func _carve(x0: int, z0: int, x1: int, z1: int, y: float) -> void:
	var at := Vector2i(x0, z0)
	var to := Vector2i(x1, z1)
	_cells[at] = y
	while at != to:
		at += Vector2i(signi(to.x - at.x), signi(to.y - at.y))
		_cells[at] = y


func _carve_room(x0: int, z0: int, x1: int, z1: int, y: float) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			_cells[Vector2i(x, z)] = y


## Three squares of stairs, starting high at `at`. `open` ones start in the street.
func _slope(at: Vector2i, way: Vector2i, high: float, low: float, open: bool = false) -> void:
	for i in 3:
		var c := at + way * i
		_cells[c] = lerpf(high, low, (i + 1) / 3.0)
		_slopes[c] = {"way": way, "from": lerpf(high, low, i / 3.0), "to": _cells[c], "open": open and i < 2}
		if open and i < 2:
			_holes.append(c)


func is_hole(x: float, z: float) -> bool:
	return Vector2i(roundi(x / CELL), roundi(z / CELL)) in _holes


## The canal bed and its water in strips, so stairs can go down through them.
func bed_with_holes(rim: float, level: float = BED, wet: bool = true) -> void:
	_bed = level
	var stuff := Color(0.27, 0.27, 0.26, 2.0 + Sculpt.Stuff.PEBBLES) if wet else LayoutKit.STREET
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	kit.ring(Vector3.ZERO, 26.0, 37.0, 0, 360, _bed - 0.02, _bed - 0.02, 1.0, stuff)
	var last_x := ceili(rim / CELL) + 1
	for z in range(-last_x, last_x + 1):
		var start := 999
		for x in range(-last_x, last_x + 1):
			var near := Vector2(maxf(absf(x) - 0.5, 0), maxf(absf(z) - 0.5, 0)).length() * CELL
			var solid := near < rim and near > 26.5 and not Vector2i(x, z) in _holes and not (_mega and in_strand(Vector2(x, z) * CELL))
			if solid and start == 999:
				start = x
			if start != 999 and (not solid or x == last_x):
				var last := x - 1 if not solid else x
				var wide := (last - start + 1) * CELL
				kit.deck(Vector3((start + last) * 0.5 * CELL, _bed, z * CELL), Vector2(wide, CELL), 0, 1.0, stuff)
				for k in range(start, last + 1):
					_quad(water, spot(Vector2i(k, z), BED + 0.45))
				start = 999
	if not wet:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = water.commit()
	var m := Scenery.water_material(Vector2(rim, rim) * 2.0, Color(0.04, 0.1, 0.15), Color(0.2, 0.31, 0.36), 0.8, 0.8, 0.7)
	m.set_shader_parameter("shoreline", 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.root.add_child(mi)
	kit.sea_round(Vector3(0, BED + 0.44, 0), 26.0, 34.0, 0.7)


func _quad(st: SurfaceTool, at: Vector3) -> void:
	var h := CELL * 0.5
	var q: Array[Vector3] = [at + Vector3(-h, 0, -h), at + Vector3(h, 0, -h), at + Vector3(h, 0, h), at + Vector3(-h, 0, h)]
	for j: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.add_vertex(q[j])


func build_undercity() -> void:
	var street_floors := kit.floors
	kit.floors = [] as Array[Array]
	var s := kit.s
	var h := CELL * 0.5
	for c: Vector2i in _cells:
		var y := _cells[c]
		var at := spot(c, y)
		var high: float = _tall.get(c, HALL)
		var top := y + high
		var slope: Dictionary = _slopes.get(c, {})
		if slope.is_empty():
			kit.deck(at, Vector2(CELL, CELL), 0, 1.0, LayoutKit.STREET if posmod(c.x + c.y, 3) > 0 else LayoutKit.PAVE)
			if not c in _holes:
				_ceiling(at + Vector3(0, high, 0))
			_dress(c, at)
		else:
			var way := Vector3(slope["way"].x, 0, slope["way"].y)
			var mid := spot(c, 0)
			var hi: Vector3 = mid - way * h + Vector3(0, slope["from"], 0)
			var lo: Vector3 = mid + way * h + Vector3(0, slope["to"], 0)
			var side := way.cross(Vector3.UP) * h
			if slope["open"] and slope["from"] == street():
				kit.deck(spot(c - (slope["way"] as Vector2i), street()), Vector2(CELL, CELL), 0, 1.0, LayoutKit.STREET)
			kit._solid([hi - side, hi + side, lo + side, lo - side] as Array[Vector3], 1.0)
			kit._steps(hi - side, hi + side, lo - side, lo + side, 1.0, LayoutKit.PAVE, false)
			top = BED + 1.5 if slope["open"] else minf(slope["from"] + HALL, BED - 0.9)
			if not slope["open"] and slope["from"] + HALL < BED - 1.0:
				_ceiling(Vector3(mid.x, top, mid.z))
		if c in _holes and slope.is_empty():
			top = BED + 1.0
		for d in STEPS:
			var n := c + d
			var over: float = _tall.get(n, HALL)
			if n in _cells and not (c in _holes and slope.is_empty()) and (slope.has("way") or _slopes.has(n) or high <= over):
				continue
			if slope.get("open", false) and n == c - (slope["way"] as Vector2i):
				continue
			var out := Vector3(d.x, 0, d.y)
			var bottom := y
			if _tall.has(c) and _cells.get(n, y) > y + 1.0:
				# A door high up in the hall's wall: closed under it too.
				var sill := Vector3(at.x, y, at.z) + out * h
				var wide := out.cross(Vector3.UP) * h
				kit.wall(sill + wide, sill - wide, _cells[n] - y - 0.05, 0.8, 1 if (-2.0 * wide).cross(Vector3.UP).dot(out) < 0.0 else 2)
				bottom = _cells[n] + HALL - 0.2
			elif tunnel and c == Vector2i(0, 9) and n == Vector2i(1, 9):
				for z: float in [-3.0, 3.0]:
					kit.wall(at + Vector3(h, 0, z - 0.6), at + Vector3(h, 0, z + 0.6), 4.8, 0.8)
				bottom = y + 4.6
			elif n in _cells:
				bottom = y + (over if high > over else HALL) - 0.2
			elif n == Vector2i(1, 17 + int(grown / CELL)) or n == Vector2i(18 + int(grown / CELL), -3):
				continue
			elif _is_well_door(c, n):
				_well_door(c, n, y)
				continue
			var across := out.cross(Vector3.UP) * h
			var edge := Vector3(at.x, bottom, at.z) + out * h
			kit.wall(edge + across, edge - across, top - bottom, 0.8, 1 if (-2.0 * across).cross(Vector3.UP).dot(out) < 0.0 else 2)
	if _mega:
		_dress_halls()
		below = kit.floors
		kit.floors = street_floors
		return
	# The drop from the harbour lane, with water going down it.
	var drop := spot(Vector2i(-11, 5), LOWER)
	kit.waterfall(Vector3(drop.x - 3.0, BED + 0.4, drop.z), 5.0, BED - LOWER, Vector3(1, 0, 0))
	kit.pool(drop + Vector3(3.5, 0.25, 0), Vector2(14, 21), false)
	kit.pool(spot(Vector2i(-1, 9), UPPER + 0.25), Vector2(21, 21), false)
	for x: int in [-2, 0]:
		for z: int in [8, 10]:
			Props.pillar(s, spot(Vector2i(x, z), UPPER), HALL, 0.7, LayoutKit.STONE)
	Props.sarcophagus(s, spot(Vector2i(11, -3), UPPER), 90, LayoutKit.STONE, VIOLET)
	below = kit.floors
	kit.floors = street_floors


func _dress_halls() -> void:
	_dress_cistern()
	var larder := Vector3(-11.5 * CELL, LOWER, -3.5 * CELL)
	kit.boss(larder, 12.5, 3.4, Color(0.8, 0.45, 1.0))
	for a: float in [45.0, 135.0, 225.0, 315.0]:
		Props.pillar(kit.s, LayoutKit.on_ring(larder, 16.0, a, LOWER), CISTERN_HIGH, 1.3, LayoutKit.STONE)
	for i in 8:
		Props.hanging(kit.s, LayoutKit.on_ring(larder, 8.0, i * 45.0, LOWER + CISTERN_HIGH), 7.0, 9, 1.2, LayoutKit.WEED)
	for p: Vector3 in [larder + Vector3(-11, 0, 9), larder + Vector3(9, 0, -11), larder + Vector3(-11, 0, -9)]:
		kit.lamp(p, VIOLET, 5.0, 19.0)


func _is_well_door(c: Vector2i, n: Vector2i) -> bool:
	return (c == Vector2i(5, 0) and n == Vector2i(4, 0)) or (c == Vector2i(-5, 0) and n == Vector2i(-4, 0))


## The short passage from the last square into the well's landing.
func _well_door(c: Vector2i, n: Vector2i, y: float) -> void:
	var way := float(n.x - c.x)
	var from := c.x * CELL + way * CELL * 0.5
	var to := -way * 25.6
	kit.deck(Vector3((from + to) * 0.5, y, 0), Vector2(absf(from - to), CELL), 0, 1.0)
	for z: float in [-1.0, 1.0]:
		kit.wall(Vector3(from, y, z * CELL * 0.5), Vector3(to, y, z * CELL * 0.5), HALL, 0.8)
		kit.wall(Vector3(to, y, z * CELL * 0.5), Vector3(to, y, z * 6.2), HALL, 0.8)
	_ceiling(Vector3((from + to) * 0.5, y + HALL, 0))
	kit.arch(Vector3(to, y, 0), 90, 5.0, 3.0, 1.0)


func _ceiling(at: Vector3) -> void:
	var h := CELL * 0.5
	var q: Array[Vector3] = [at + Vector3(-h, 0, -h), at + Vector3(h, 0, -h), at + Vector3(h, 0, h), at + Vector3(-h, 0, h)]
	kit._solid([q[0] + Vector3.UP, q[1] + Vector3.UP, q[2] + Vector3.UP, q[3] + Vector3.UP] as Array[Vector3], 1.0)
	kit.s.quad(q[0], q[1], q[2], q[3], LayoutKit.STONE.darkened(0.35))


## Blue lamps mark the way to the king, violet ones a side way. Ribs carry the roof.
func _dress(c: Vector2i, at: Vector3) -> void:
	var s := kit.s
	var links := 0
	var along_x := false
	for d in STEPS:
		if c + d in _cells:
			links += 1
			along_x = along_x or d.x != 0
	if links == 2 and (c.x + c.y) % 2 == 0:
		s.begin(at, 90.0 if along_x else 0.0)
		for side: float in [-1.0, 1.0]:
			s.tube([Vector3(side * 3.1, 0, 0), Vector3(side * 3.0, 3.4, 0), Vector3(side * 1.6, 4.9, 0), Vector3(0, 5.3, 0)], 0.32, 0.26, LayoutKit.STONE.lightened(0.05), 6)
		s.end()
	if c in _tall:
		return
	var main := absi(c.x) == 8 or c.y == 0 or c.y == 5
	if posmod(c.x * 3 + c.y * 5, 7) < (3 if links != 2 else 2):
		kit.lamp(at + Vector3(2.4, 0, 2.4), LayoutKit.LAMP if main else VIOLET, 4.2, 15.0)
	if posmod(c.x * 5 + c.y, 6) == 0:
		Props.hanging(s, at + Vector3(-1, HALL, 1), 2.4, 8, 1.2, LayoutKit.WEED)
	if links == 1:
		Props.urn(s, at + Vector3(-2.2, 0, 2.0), 1.1)
		CourtProps.coral(s, at + Vector3(2.0, 0, -2.2), 0.9, CourtProps.CORALS[posmod(c.x, 4)])


# ------------------------------------------------------------ 2: the Crooked Streets

var _maze: AStarGrid2D


## The causeway across the cistern, its pillars, the stair to its floor, and the drowned king at its end.
func _dress_cistern() -> void:
	var s := kit.s
	var c := CELL
	kit.deck(Vector3(-0.5 * c, UPPER, 12 * c), Vector2(2 * c, c), 0, 1.4)
	kit.deck(Vector3(-c, UPPER, 9.5 * c), Vector2(c, 4 * c), 0, 1.4)
	kit.rail(Vector3(3.5, UPPER, 80.7), Vector3(-3.4, UPPER, 80.7))
	for x: float in [-3.7, -10.3]:
		kit.rail(Vector3(x, UPPER, 80.5), Vector3(x, UPPER, 52.9))
	kit.stairs(Vector3(-10.5, UPPER, 84), Vector3(-30, LOWER, 84), 6.0, 1.4)
	kit.rail(Vector3(-10.6, UPPER, 81.2), Vector3(-29, LOWER + 0.4, 81.2))
	for z: float in [57.0, 67.0, 77.0]:
		for x: float in [-3.9, -10.1]:
			_great_pillar(Vector3(x, LOWER, z), UPPER - LOWER - 1.2)
	for p: Vector2 in [Vector2(-20, 58), Vector2(-20, 70), Vector2(-31, 58), Vector2(-31, 70), Vector2(-41, 80), Vector2(-41, 57)]:
		_great_pillar(Vector3(p.x, LOWER, p.y), CISTERN_HIGH)
	Props.statue(s, Vector3(-42, LOWER, 71.5), 90, 12.5, LayoutKit.STONE.lightened(0.05))
	Scenery.block_round(kit.root, 2.6, 12.0, Vector3(-42, LOWER, 71.5))
	kit.pool(Vector3(-21, LOWER + 0.22, 66.5), Vector2(49, 28), false)
	kit.waterfall(Vector3(-25.5, -16.8, 64), 4.0, 15.6, Vector3(1, 0, 0))
	for p: Vector3 in [Vector3(-9.4, UPPER, 86.5), Vector3(-4.6, UPPER, 54), Vector3(-9.4, UPPER, 66)]:
		kit.lamp(p, LayoutKit.LAMP, 5.0, 20.0)
	for p: Vector3 in [Vector3(-37, LOWER, 67), Vector3(-37, LOWER, 77), Vector3(-15, LOWER, 60), Vector3(1.5, LOWER, 58)]:
		kit.lamp(p, VIOLET, 6.0, 22.0)
	for i in 7:
		Props.hanging(s, Vector3(-40 + i * 6.5, LOWER + CISTERN_HIGH, 62 + (i % 3) * 7.0), 5.0, 9, 1.6, LayoutKit.WEED)


func _great_pillar(at: Vector3, high: float) -> void:
	Props.pillar(kit.s, at, high, 1.2, LayoutKit.STONE)
	Scenery.block_round(kit.root, 1.2, high, at)


## The smugglers' tunnel (SC14): from the back of their cave, round outside the sea wall and under it,
## down to the floor of the cistern.
const TUNNEL: Array[Vector3] = [Vector3(41, 0, 160.5), Vector3(86, -16, 150), Vector3(66, -22, 140), Vector3(8.6, LOWER, 63)]
const TUNNEL_WIDE := 5.0
const TUNNEL_MOUTH := Rect2(34, 148, 34, 20)
const TUNNEL_HIGH := 4.4
const TURN_ROOM := 4.2


func dig_tunnel() -> void:
	_tunnel_run(Vector3(41, 0, 165), TUNNEL[0] + Vector3(0, 0, 3.4))
	for i in TUNNEL.size():
		var here := TUNNEL[i]
		var back := Vector3(41, 0, 165) if i == 0 else TUNNEL[i - 1]
		var on := Vector3(0, LOWER, 63) if i == TUNNEL.size() - 1 else TUNNEL[i + 1]
		_turn_room(here, _flat_way(here, back), _flat_way(here, on))
		if i < TUNNEL.size() - 1:
			_tunnel_run(here + _flat_way(here, on) * 3.4, on - _flat_way(here, on) * 3.4)
	_tunnel_run(TUNNEL[-1] - Vector3(3.4, 0, 0), Vector3(3.3, LOWER, 63))
	# Rocks over the stretch that is not yet deep enough to lie under the sea.
	for i in 16:
		var p := TUNNEL[0].lerp(TUNNEL[1], i / 26.0) + Vector3(0, TUNNEL_HIGH + 0.6, 0)
		for side: float in [-4.6, 0.0, 4.6]:
			Props.boulder(kit.s, p + Vector3(side * 0.25, -absf(side) * 0.5, side), Vector3(4.6, 2.6, 4.6), i * 47.0 + side * 9.0)


static func _flat_way(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0, b.z - a.z).normalized()


## One straight stretch, sloping or level, with rough walls, a roof, props and a lantern now and then.
func _tunnel_run(a: Vector3, b: Vector3) -> void:
	var side := _flat_way(a, b).cross(Vector3.UP) * TUNNEL_WIDE * 0.5
	if is_equal_approx(a.y, b.y):
		kit._solid([a - side, a + side, b + side, b - side] as Array[Vector3], 1.0)
		kit._steps(a - side, a + side, b - side, b + side, 1.0, LayoutKit.STREET, false)
	else:
		kit.stairs(a, b, TUNNEL_WIDE, 1.0, LayoutKit.STREET)
	var n := maxi(1, ceili(a.distance_to(b) / 5.0))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var low := minf(p.y, q.y)
		var high := absf(p.y - q.y) + TUNNEL_HIGH
		for f: float in [-1.0, 1.0]:
			kit.wall(Vector3(p.x, low, p.z) + side * f, Vector3(q.x, low, q.z) + side * f, high, 0.8)
		var up := Vector3(0, TUNNEL_HIGH, 0)
		_roof(p - side + up, p + side + up, q + side + up, q - side + up)
		if i > 0:
			for f: float in [-0.9, 0.9]:
				kit.s.box(Vector3(0.3, TUNNEL_HIGH, 0.3), p + side * f + Vector3(0, TUNNEL_HIGH * 0.5, 0), LayoutKit.WOOD)
			kit.s.tube([p - side + up * 0.95, p + side + up * 0.95], 0.2, 0.2, LayoutKit.WOOD, 5)
		if i % 3 == 1:
			kit.lamp(p + side * 0.75, Color(1.0, 0.72, 0.4), 3.2, 13.0)


func _roof(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	kit._solid([a + Vector3.UP, b + Vector3.UP, c + Vector3.UP, d + Vector3.UP] as Array[Vector3], 1.0)
	kit.s.quad(a, b, c, d, LayoutKit.STONE.darkened(0.45))
	kit.s.quad(d, c, b, a, LayoutKit.STONE.darkened(0.45))


## A round place where the tunnel turns, open towards `one` and `two`.
func _turn_room(at: Vector3, one: Vector3, two: Vector3) -> void:
	kit.disc(at + Vector3(0, 0.01, 0), TURN_ROOM + 0.6, 1.0, LayoutKit.STREET, 16)
	for i in 30:
		var a := i * 12.0
		var out := LayoutKit.on_ring(Vector3.ZERO, 1.0, a + 6.0, 0.0)
		if maxf(out.dot(one), out.dot(two)) < cos(asin(TUNNEL_WIDE * 0.5 / TURN_ROOM)):
			kit.ring_wall(at, TURN_ROOM, a, a + 12.0, at.y, at.y + TUNNEL_HIGH + 0.4, true, 5.0)
	var r := TURN_ROOM + 1.0
	var up := at + Vector3(0, TUNNEL_HIGH + 0.3, 0)
	_roof(up + Vector3(-r, 0, -r), up + Vector3(r, 0, -r), up + Vector3(r, 0, r), up + Vector3(-r, 0, r))
	Props.crate(kit.s, at - (one + two).normalized() * 2.9 if one.dot(two) > -0.95 else at + one.cross(Vector3.UP) * 3.0, 1.0, 20.0)


## Squares that already hold something: ring street, harbour, choir, market, bells, chapel, stairs.
static func taken(p: Vector2) -> bool:
	var r := p.length()
	if r < 53.0 or r > 100.0:
		return true
	if p.distance_to(Vector2(-76, 0)) < 26.0 or (absf(p.y) < 9.5 and absf(p.x) < 64.0):
		return true
	if p.distance_to(Vector2(78, 0)) < 24.0 or (r > 90.0 and absf(p.angle()) < deg_to_rad(28)) or (r > 89.0 and absf(p.angle()) > deg_to_rad(158)):
		return true
	if absf(p.x) < 22.5 and absf(p.y) > 44.0:
		return true
	for q: Vector3 in [Vector3(35, 69, 13), Vector3(50, 53, 12), Vector3(65, 35, 12), Vector3(38, -80, 14), Vector3(-52, -60, 17), Vector3(-29, 72, 9), Vector3(-37, 69, 7), Vector3(-30, -71, 9), Vector3(-39, -45, 8)]:
		if p.distance_to(Vector2(q.x, q.y)) < q.z:
			return true
	return false


## Buildings everywhere, with alleys cut through them: a maze with a few loops, the same every time.
func build_alleys(mega: bool = false) -> void:
	_mega = mega
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var free: Dictionary[Vector2i, bool] = {}
	for x in range(-_reach(), _reach() + 1):
		for z in range(-_reach(), _reach() + 1):
			if not _taken_here(Vector2(x, z) * CELL):
				free[Vector2i(x, z)] = true
	var nodes: Array[Vector2i] = []
	for c in free:
		if posmod(c.x, 2) == 0 and posmod(c.y, 2) == 0:
			nodes.append(c)
	var open: Dictionary[Vector2i, bool] = {}
	for start in nodes:
		if start in open:
			continue
		open[start] = true
		var trail: Array[Vector2i] = [start]
		while not trail.is_empty():
			var here: Vector2i = trail.back()
			var ways: Array[Vector2i] = []
			for d in STEPS:
				if here + d * 2 in free and here + d in free and not here + d * 2 in open:
					ways.append(d)
			if ways.is_empty():
				trail.pop_back()
				continue
			var way := ways[rng.randi() % ways.size()]
			open[here + way] = true
			open[here + way * 2] = true
			trail.append(here + way * 2)
	# Loops, so a wrong turn rarely means walking all the way back.
	# The big city has fewer, so its houses stand in rows and the alleys stay a maze (LY2).
	var loops := 0.15 if mega else 0.3
	for c in free:
		if not c in open and posmod(c.x + c.y, 2) == 1 and rng.randf() < loops:
			open[c] = true
	if mega:
		_open_courts(nodes, free, open)
	_maze = AStarGrid2D.new()
	_maze.region = Rect2i(-_reach() - 3, -_reach() - 3, _reach() * 2 + 7, _reach() * 2 + 7)
	_maze.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_maze.update()
	for x in range(-_reach() - 3, _reach() + 4):
		for z in range(-_reach() - 3, _reach() + 4):
			_maze.set_point_solid(Vector2i(x, z), not Vector2i(x, z) in open)
	for c in free:
		if c in open:
			_alley(c, rng)
			continue
		var seen := false
		for d in STEPS:
			seen = seen or c + d in open or not c + d in free
		if mega:
			_tenement(c, open, free, seen, rng)
			continue
		var tall := rng.randf_range(-7.0, -1.5) + (1.5 if Vector2(c).length() * CELL > 76.0 else 0.0)
		var low := _under_planks(spot(c, 0.0))
		if low < 90.0:
			kit.house(spot(c, BED), Vector2(CELL + 0.1, CELL + 0.1), 0, minf(tall, low - 1.2))
		elif seen:
			kit.house(spot(c, BED), Vector2(CELL + 0.1, CELL + 0.1), 0, tall, true, rng.randf_range(1.6, 3.2) if rng.randf() < 0.6 else 0.0)
		else:
			kit.deck(spot(c, tall), Vector2(CELL, CELL), 0, tall - BED)


## Three by three squares cleared where the alleys leave room for it, well apart (LY2).
func _open_courts(nodes: Array[Vector2i], free: Dictionary[Vector2i, bool], open: Dictionary[Vector2i, bool]) -> void:
	for n in nodes:
		var fits := courts.all(func(p: Vector3) -> bool: return p.distance_to(spot(n, street())) > 45.0)
		for x in range(-1, 2):
			for z in range(-1, 2):
				fits = fits and n + Vector2i(x, z) in free and _under_planks(spot(n + Vector2i(x, z), 0.0)) > 90.0
		if not fits:
			continue
		courts.append(spot(n, street()))
		for x in range(-1, 2):
			for z in range(-1, 2):
				open[n + Vector2i(x, z)] = true


## One of the city's tall houses (LY1). Under the plank ways they end below the planks, so part 3 has its roofs.
func _tenement(c: Vector2i, open: Dictionary[Vector2i, bool], free: Dictionary[Vector2i, bool], seen: bool, rng: RandomNumberGenerator) -> void:
	# Neighbours differ a little in width, so their fronts never lie in one plane.
	var wide := CELL + FRONT * 2.0 * (0.9 if posmod(c.x + c.y, 2) == 0 else 1.1)
	var low := _under_planks(spot(c, 0.0))
	if low < 90.0:
		kit.house(spot(c, BED), Vector2(CELL + 0.1, CELL + 0.1), 0, minf(-3.0, low - 1.2))
		return
	var far := Vector2(c).length() * CELL > 80.0
	var storeys := STOREYS[mini(rng.randi() % 3 + (1 if far else 0), 2)]
	var fronts: Array[int] = []
	var ways: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	for f in 4:
		if c + ways[f] in open or not c + ways[f] in free:
			fronts.append(f)
	var roof := BED + storeys * STOREY
	_hides(spot(c, BED), wide - 0.3, storeys * STOREY)
	if not ArtSlot.has_prop("tenement_%d" % storeys):
		_rough_tenement(spot(c, BED), wide, storeys, fronts, seen, rng)
		return
	kit._solid(_square(spot(c, roof), wide), storeys * STOREY)
	var place := Node3D.new()
	kit.root.add_child(place)
	place.position = spot(c, BED)
	place.rotation.y = (fronts[0] if not fronts.is_empty() else 0) * PI * 0.5
	place.scale = Vector3(wide / (CELL + FRONT * 2.0), 1, wide / (CELL + FRONT * 2.0))
	ArtSlot.prop(place, "tenement_%d" % storeys, Callable())


## Stone below, a timber storey leaning out on top, a steep roof. Narrow windows, few of them lit.
func _rough_tenement(at: Vector3, wide: float, storeys: int, fronts: Array[int], lit: bool, rng: RandomNumberGenerator) -> void:
	var s := kit.s
	var high := storeys * STOREY
	kit.slab(_square(at + Vector3(0, high, 0), wide), high, LayoutKit.STONE, true, false)
	s.begin(at, 0.0)
	var wood := LayoutKit.WOOD.lightened(rng.randf_range(-0.04, 0.08))
	s.box(Vector3(wide + 1.0, STOREY - 0.4, wide + 1.0), Vector3(0, high - STOREY * 0.5, 0), wood)
	s.box(Vector3(wide + 1.3, 0.35, wide + 1.3), Vector3(0, high - STOREY + 0.1, 0), wood.darkened(0.35))
	s.begin(Vector3(0, high - 0.1, 0), 90.0 if rng.randf() < 0.5 else 0.0)
	Props.gable_roof(s, Vector3.ZERO, Vector3(wide + 1.8, rng.randf_range(4.8, 7.5), wide + 1.6), Color(0.2, 0.23, 0.27), false)
	s.end()
	s.cyl(0.55, 0.42, 7.5, Vector3(wide * 0.28, high, wide * rng.randf_range(-0.3, 0.3)), LayoutKit.STONE.darkened(0.2), 8)
	for f in fronts:
		s.begin(Vector3.ZERO, f * 90.0)
		var face := wide * 0.5
		var top := high - STOREY
		Props.block_wall(s, Vector3(-face, 0, face + 0.03), Vector3(face, 0, face + 0.03), top, Vector3(0, 0, 1), LayoutKit.STONE, 0.0)
		for side: float in [-1.0, 1.0]:
			s.box(Vector3(1.1, top * 0.55, 0.9), Vector3(side * (face - 0.5), top * 0.275, face + 0.1), LayoutKit.STONE.darkened(0.08), Vector3.ZERO, Vector2(0.75, 0.25))
			for k in 2:
				s.box(Vector3(0.3, STOREY - 0.5, 0.12), Vector3(side * (0.9 + k * 2.4), high - STOREY * 0.5, face + 0.55), wood.darkened(0.4))
		s.box(Vector3(1.5, 2.5, 0.2), Vector3(0, 1.25, face), Color(0.03, 0.04, 0.05))
		s.box(Vector3(2.1, 0.5, 0.5), Vector3(0, 2.7, face + 0.05), LayoutKit.STONE.lightened(0.05))
		for row in range(1, storeys):
			for x: float in [-2.2, 0.0, 2.2]:
				if rng.randf() < 0.4:
					continue
				var y := row * STOREY + 1.7
				var out := face + (0.5 if row == storeys - 1 else 0.02)
				s.box(Vector3(0.62, 1.7, 0.12), Vector3(x, y, out), Color(0.03, 0.04, 0.05))
				s.box(Vector3(0.95, 0.22, 0.35), Vector3(x, y - 0.95, out + 0.05), LayoutKit.STONE.lightened(0.04))
				if lit and rng.randf() < 0.16:
					s.layer = Sculpt.Layer.GLOW
					s.box(Vector3(0.46, 1.5, 0.05), Vector3(x, y, out + 0.06), Color(0.16, 0.32, 0.36))
					s.layer = Sculpt.Layer.SOLID
		if rng.randf() < 0.5:
			Props.hanging(s, Vector3(rng.randf_range(-1.5, 1.5), top, face + 0.15), 4.0, 9, 1.8, LayoutKit.WEED)
		s.end()
	s.end()


## What stands behind a tall house isn't drawn: a box for the engine's occlusion culling.
func _hides(foot: Vector3, wide: float, high: float) -> void:
	var box := BoxOccluder3D.new()
	box.size = Vector3(wide, high, wide)
	var it := OccluderInstance3D.new()
	it.occluder = box
	kit.root.add_child(it)
	it.position = foot + Vector3(0, high * 0.5, 0)


static func _square(at: Vector3, wide: float) -> Array[Vector3]:
	var h := wide * 0.5
	return [at + Vector3(-h, 0, -h), at + Vector3(h, 0, -h), at + Vector3(h, 0, h), at + Vector3(-h, 0, h)] as Array[Vector3]


## The last square an alley can reach, counted from the middle.
func _reach() -> int:
	return ceili((100.0 + grown) / CELL)


func _alley(c: Vector2i, rng: RandomNumberGenerator) -> void:
	var at := spot(c, street())
	kit.deck(at, Vector2(CELL, CELL), 0, 0.9, LayoutKit.STREET)
	if rng.randf() < 0.24:
		kit.lamp(at + Vector3(2.4, 0, 2.4), LayoutKit.LAMP if rng.randf() < 0.75 else VIOLET, 4.0, 14.0)
	var kind := rng.randf()
	if kind < 0.12:
		CourtProps.coral(kit.s, at + Vector3(-2.4, 0, -2.3), 1.0, CourtProps.CORALS[rng.randi() % 4])
	elif kind < 0.3:
		Props.basket(kit.s, at + Vector3(-2.3, 0, 2.2), Color(0.4, 0.3, 0.3))


## The way through the alleys from the mouth nearest `from` to the mouth nearest `to`.
func way_through(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var start := _near(from)
	var last := _near(to, start)
	if _maze.get_id_path(start, last).is_empty():
		# That mouth belongs to a short alley of its own. Take the nearest one with a way to the goal.
		last = _near(to)
		start = _near(from, last)
	var line := _maze.get_id_path(start, last)
	out.append(_doorstep(line[0]))
	for c in line:
		out.append(spot(c, street()))
	out.append(_doorstep(line[-1]))
	return out


## Brannoc's beach (specs/salt-court/brannoc.md), which lies lower than the streets round it.
static func in_strand(p: Vector2, margin: float = 0.0) -> bool:
	return p.x < -101.5 + margin and absf(p.y) < 24.5 + margin


func _taken_here(p: Vector2) -> bool:
	if not _mega:
		return taken(p)
	var r := p.length()
	# The street under the sea wall, the harbour's lane, the Singers' Bridge, and the courts behind them.
	if r > 100.0 + grown:
		return true
	if in_strand(p, 13.0):
		return true
	if r > 100.0:
		if absf(p.x) < 22.5 or absf(p.y) < 10.5:
			return true
		return r < 120.0 and absf(p.angle()) < deg_to_rad(27) or r < 118.0 and absf(p.angle()) > deg_to_rad(160)
	if taken(p):
		return true
	if in_strand(p, 13.0):
		return true
	if p.distance_to(Vector2(TOLL_YARD.x, TOLL_YARD.z)) < 28.0:
		return true
	for q: Vector3 in [Vector3(-27, 62, 9), Vector3(-31, 42, 8), Vector3(-44, 14, 8)]:
		if p.distance_to(Vector2(q.x, q.y)) < q.z:
			return true
	return absf(p.x - HALL_ROOF.x) < 30.0 and absf(p.y - HALL_ROOF.z) < 24.0


## The height of the lowest plank or bridge over this place, or 99.
func _under_planks(p: Vector3) -> float:
	var low := 99.0
	if _mega:
		for line in _roof_lines():
			for i in line.size() - 1:
				var a := Vector2(line[i].x, line[i].z)
				var b := Vector2(line[i + 1].x, line[i + 1].z)
				if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b).distance_to(Vector2(p.x, p.z)) < 7.5:
					low = minf(low, minf(line[i].y, line[i + 1].y))
	return low


## The open square just outside an alley's mouth, or INF if it isn't one.
func _doorstep(c: Vector2i) -> Vector3:
	for d in STEPS:
		var q := c + d
		if _maze.is_point_solid(q) and _taken_here(Vector2(q) * CELL) and not _is_raised(Vector2(q) * CELL) and Vector2(q).length() * CELL < 109.0 + grown:
			return spot(q, street())
	return Vector3.INF


## The market, the choir and its bridge stand high above the alleys beside them.
func _is_raised(p: Vector2) -> bool:
	return _mega and (p.distance_to(Vector2(78, 0)) < 26.0 or (absf(p.x) < 22.5 and absf(p.y) > 60.0) or (p.x > 90.0 and absf(p.angle()) < deg_to_rad(27)))


## The alley mouth nearest to a place; with `from`, only one you can reach from there.
func _near(p: Vector3, from: Vector2i = Vector2i(99, 99)) -> Vector2i:
	var best := Vector2i.ZERO
	var far := 1e9
	for x in range(-_reach(), _reach() + 1):
		for z in range(-_reach(), _reach() + 1):
			var d := Vector2(p.x, p.z).distance_to(Vector2(x, z) * CELL)
			if d < far and not _maze.is_point_solid(Vector2i(x, z)) and _doorstep(Vector2i(x, z)) != Vector3.INF and (from.x == 99 or (Vector2i(x, z) != from and not _maze.get_id_path(from, Vector2i(x, z)).is_empty())):
				far = d
				best = Vector2i(x, z)
	return best


# ------------------------------------------------------------ 3: the Turning Tide

func _roof_lines() -> Array[Array]:
	# West: market, over the roofs, to the harbour's upper quay, then the king's island.
	var west: Array[Vector3] = [Vector3(-17, -6, 80), Vector3(-34, -7, 78), Vector3(-52, -7.5, 66), Vector3(-64, -8, 48), Vector3(-60, -8.5, 28), Vector3(-44, -9, 14)]
	if _mega:
		# Round the toll yard, not over it.
		west = [Vector3(-17, -6, 80), Vector3(-27, -7.5, 62), Vector3(-31, -8, 42), Vector3(-44, -9, 14)]
	# East: from the choir over the roofs to the bells.
	var east: Array[Vector3] = [Vector3(74, -8, -17), Vector3(66, -7.5, -34), Vector3(50, -6.5, -48), Vector3(35, -5, -62)]
	if _mega:
		# To Dahan's first roof, over the four of them, and on from the last.
		east = [Vector3(68.8, -8, -22.2), HALL_ROOF + Vector3(10, 0, 18.3), HALL_ROOF + Vector3(18.5, 0, 11), HALL_ROOF + Vector3(18.5, 0, -15.5), HALL_ROOF + Vector3(-18.5, 0, -15.5), HALL_ROOF + Vector3(-18.5, 0, 11), HALL_ROOF + Vector3(-23.6, 0, 11), Vector3(17.5, -4, -74)]
	return [west, east]


## What you walk on when the sea is in: planks from roof to roof and lashed boats between them.
func build_high_ways(mega: bool = false) -> Array[Array]:
	_mega = mega
	var ways := _roof_lines()
	for line: Array[Vector3] in ways:
		if mega and line == ways[1]:
			kit.stairs(line[0], line[1], 3.0, 0.3, LayoutKit.WOOD)
			kit.stairs(line[6], line[7], 3.0, 0.3, LayoutKit.WOOD)
			continue
		for i in line.size() - 1:
			# From roof edge to roof edge.
			var way := Vector3(line[i + 1].x - line[i].x, 0, line[i + 1].z - line[i].z).normalized()
			var out := way * 4.0 if i > 0 else Vector3.ZERO
			var back := way * 4.0
			kit.stairs(line[i] + out, line[i + 1] - back, 3.0, 0.3, LayoutKit.WOOD)
		for i in range(1, line.size()):
			if i < line.size() - 1:
				kit.house(Vector3(line[i].x, BED, line[i].z), Vector2(10, 9), 30.0 * i, line[i].y + 0.01)
			else:
				kit.deck(line[i] + Vector3(0, 0.01, 0), Vector2(8, 8), 40, 0.6, LayoutKit.WOOD)
	var quay := Vector3(55.6, -8, 9.2) if mega else Vector3(62.5, -8, 8)
	kit.stairs(quay, Vector3(24.2, -10, 7), 3.6, 0.4, LayoutKit.WOOD)
	kit.stairs(Vector3(-44, -9, 14), Vector3(-24.8, -10, 4.2), 3.0, 0.3, LayoutKit.WOOD)
	if not mega:
		kit.stairs(Vector3(35, -5, -62), Vector3(17.5, -4, -74), 3.0, 0.3, LayoutKit.WOOD)
	(ways[0] as Array[Vector3]).append(Vector3(-21, -10, 3.7))
	(ways[1] as Array[Vector3]).append_array([Vector3(17, -4, -74.4), Vector3(8, -4, -77)] as Array[Vector3])
	var bridge: Array[Vector3] = [Vector3(66, -8, 5), quay, Vector3(24.2, -10, 7), Vector3(19.5, -10, 6)]
	if mega:
		bridge.reverse()
	ways.append(bridge)
	return ways


## The sea over the streets. `out` puts it just under them, ready to rise.
func flood(out: bool = false) -> Node3D:
	var sea := Node3D.new()
	kit.root.add_child(sea)
	var home := kit.root
	kit.root = sea
	kit.sea_round(Vector3.ZERO, 26.0, 114.0 + grown, 0.9)
	kit.root = home
	sea.position.y = street() - 0.6 if out else HIGH_WATER
	if not out:
		for p: Array in [[-54, 40, 20], [52, 12, 60], [-40, -30, 100], [38, -34, 10], [30, 50, 70], [-88, 20, 45]]:
			CourtProps.round_boat(kit.s, Vector3(p[0], HIGH_WATER - 0.4, p[1]), p[2], 5.0, Color(0, 0, 0, 0), true, Vector2(3, 5))
	return sea


# ------------------------------------------------------------ the living city

const CALM := Color(0.45, 0.8, 1.0)


## The drowned going about their day: calm blue eyes instead of angry orange ones.
func townsfolk() -> void:
	kit.boss(TOLL_YARD, 14.0, 4.0, Color(1.0, 0.8, 0.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 12:
		kit.foe(LayoutKit.on_ring(TOLL_YARD, 15.5, i * 30.0, TOLL_YARD.y), 1.8, CALM)
	for x in range(-_reach(), _reach() + 1):
		for z in range(-_reach(), _reach() + 1):
			if not _maze.is_point_solid(Vector2i(x, z)) and rng.randf() < 0.22:
				for k in rng.randi_range(1, 2):
					kit.foe(spot(Vector2i(x, z), street()) + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), rng.randf_range(1.6, 1.95), CALM)
	for i in 14:
		kit.foe(LayoutKit.on_ring(Vector3.ZERO, rng.randf_range(38, 46), i * 26.0, street()), rng.randf_range(1.6, 1.95), CALM)
	for x: float in [-13.0, -8.5, 8.5, 13.0]:
		kit.foe(Vector3(x, -6, 74.5), 1.8, CALM)
