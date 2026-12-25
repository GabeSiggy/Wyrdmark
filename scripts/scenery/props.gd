class_name Props
extends RefCounted
## The prop library: every barrel, longship, rune-stone and brazier in the game, drawn into a
## Sculpt. Nothing here collides; levels add plain collision shapes where something should block.
## All props stand on y = 0 and face +z.

const WOOD := Color(0.46, 0.33, 0.21)
const DARK_WOOD := Color(0.30, 0.21, 0.14)
const PALE_WOOD := Color(0.62, 0.5, 0.35)
const IRON := Color(0.27, 0.28, 0.31)
const BRONZE := Color(0.62, 0.45, 0.22)
const ROPE := Color(0.62, 0.53, 0.37)
const STONE := Color(0.5, 0.51, 0.53)
const MOSS := Color(0.34, 0.42, 0.22)
const BONE := Color(0.8, 0.76, 0.64)
const RUNE_BLUE := Color(0.35, 0.85, 1.0)
const FIRE := Color(1.0, 0.55, 0.18)
const FIRE_CORE := Color(1.0, 0.85, 0.45)
const LANTERN := Color(1.0, 0.72, 0.34)


# ------------------------------------------------------------ stone

static func rock(s: Sculpt, at: Vector3, r: float, color: Color = STONE, squash: float = 0.7) -> void:
	s.ball(Vector3(r * s.rng.randf_range(0.85, 1.2), r * squash, r * s.rng.randf_range(0.85, 1.2)), at + Vector3(0, r * squash * 0.45, 0), color, 0.16, 1 if r > 0.35 else 0, Vector3(0, s.rng.randf() * 360.0, s.rng.randf_range(-12, 12)))


## A heap of rocks, biggest first.
static func rocks(s: Sculpt, at: Vector3, r: float, count: int, color: Color = STONE) -> void:
	for i in count:
		var a := s.rng.randf() * TAU
		var k := 1.0 / (1.0 + i * 0.35)
		var d := 0.0 if i == 0 else r * s.rng.randf_range(0.7, 1.4)
		rock(s, at + Vector3(cos(a) * d, 0, sin(a) * d), r * k, s.vary(color, 0.1))


## A rough standing stone. `face` cuts runes ("runes"), Ogham ("ogham") or nothing into +z.
static func standing_stone(s: Sculpt, at: Vector3, height: float, width: float, color: Color = STONE, face: String = "", glow: Color = RUNE_BLUE, turn: float = 0.0, lean: Vector2 = Vector2.ZERO) -> void:
	s.begin(at, turn, 1.0, lean)
	var depth := width * 0.62
	var levels := 5
	var rings: Array = []
	for i in levels + 1:
		var t := float(i) / levels
		var w := width * (1.0 - 0.28 * t * t) * s.rng.randf_range(0.95, 1.05)
		var d := depth * (1.0 - 0.3 * t * t)
		var y := t * height * 0.93
		var cut := 0.28
		var o := s.rng.randf_range(-0.04, 0.04) * width
		var ring: Array[Vector3] = [
			Vector3(-w * 0.5 + w * cut, y, d * 0.5), Vector3(w * 0.5 - w * cut, y, d * 0.5), Vector3(w * 0.5 + o, y, d * 0.5 - d * cut), Vector3(w * 0.5 + o, y, -d * 0.5 + d * cut),
			Vector3(w * 0.5 - w * cut, y, -d * 0.5), Vector3(-w * 0.5 + w * cut, y, -d * 0.5), Vector3(-w * 0.5 + o, y, -d * 0.5 + d * cut), Vector3(-w * 0.5 + o, y, d * 0.5 - d * cut)]
		rings.append(ring)
	var had_edges := s.worn_edges
	s.worn_edges = false
	for i in levels:
		for k in 8:
			var j := (k + 1) % 8
			# The narrow cut corners are rubbed lighter.
			s.quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], s.vary(color if k % 2 == 0 else color.lightened(0.12), 0.08))
	s.worn_edges = had_edges
	var tip := Vector3(width * 0.12, height, 0)
	for k in 8:
		s.tri(rings[levels][k], rings[levels][(k + 1) % 8], tip, s.vary(color.lerp(MOSS, 0.35), 0.08))
	# Moss skirt.
	for i in 5:
		var a := TAU * i / 5.0 + s.rng.randf()
		s.ball(Vector3(0.3, 0.12, 0.3) * width, Vector3(cos(a) * width * 0.5, 0.06, sin(a) * depth * 0.55), MOSS, 0.2, 0)
	if face != "":
		s.layer = Sculpt.Layer.GLOW
		var z := depth * 0.5 + 0.03
		if face == "ogham":
			RuneShapes.ogham(s, Vector3(0, height * 0.2, z), height * 0.6, glow, width * 0.17)
		else:
			var n := clampi(int(height / 1.1), 2, 5)
			var h := height * 0.62 / n
			var first := s.rng.randi_range(0, 11)
			for i in n:
				RuneShapes.rune(s, first + i * 5, Vector3(0, height * 0.2 + i * h, z), h * 0.76, glow)
		s.layer = Sculpt.Layer.SOLID
	s.end()


## Loose cut blocks from a fallen wall.
static func rubble(s: Sculpt, at: Vector3, spread: float, count: int, color: Color = STONE) -> void:
	for i in count:
		var a := s.rng.randf() * TAU
		var d := s.rng.randf() * spread
		var k := s.rng.randf_range(0.25, 0.7)
		s.box(Vector3(k * 1.3, k * 0.7, k), at + Vector3(cos(a) * d, k * 0.25, sin(a) * d), s.vary(color, 0.1), Vector3(s.rng.randf_range(-14, 14), s.rng.randf() * 360.0, s.rng.randf_range(-14, 14)))


## A pillar of stacked stone drums with a base, a capital and a band of carved runes.
static func pillar(s: Sculpt, at: Vector3, height: float, r: float, color: Color = STONE, glow: Color = Color(0, 0, 0, 0), broken: bool = false) -> void:
	s.begin(at)
	s.box(Vector3(r * 2.9, 0.35, r * 2.9), Vector3(0, 0.17, 0), color.darkened(0.1), Vector3.ZERO, Vector2(0.94, 0.94))
	var y := 0.35
	var top := height * (0.5 if broken else 1.0) - 0.4
	while y < top:
		var h := minf(s.rng.randf_range(0.9, 1.3), top - y + 0.01)
		s.cyl(r * s.rng.randf_range(0.97, 1.03), r * 0.97, h, Vector3(s.rng.randf_range(-0.02, 0.02), y, 0), color, 8)
		y += h
	if broken:
		s.ball(Vector3(r, 0.3, r), Vector3(0, y, 0), color, 0.25, 1)
	else:
		s.lathe([Vector2(r, 0), Vector2(r * 1.45, 0.3), Vector2(r * 1.45, 0.5)], Vector3(0, y, 0), color.lightened(0.05), 8)
	if glow.a > 0.0:
		s.layer = Sculpt.Layer.GLOW
		for i in 4:
			s.begin(Vector3.ZERO, i * 90.0 + 22.5)
			RuneShapes.rune(s, i * 3 + int(absf(at.z)), Vector3(0, minf(1.7, height * 0.35), r * 0.94), 0.7, glow)
			s.end()
		s.layer = Sculpt.Layer.SOLID
	s.end()


## A run of dry-stone wall from a to b, up to `height`, with stones jutting out toward `toward`.
static func block_wall(s: Sculpt, a: Vector3, b: Vector3, height: float, toward: Vector3, color: Color, block: Vector2 = Vector2(1.9, 0.95), ragged: float = 0.6) -> void:
	var along := b - a
	var length := along.length()
	along /= length
	var y := 0.0
	var course := 0
	while y < height:
		var h := block.y * s.rng.randf_range(0.8, 1.15)
		var x := -block.x * s.rng.randf_range(0.0, 0.6)
		while x < length:
			var w := block.x * s.rng.randf_range(0.65, 1.35)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + w, length)
			if x1 - x0 > 0.15 and not (y + h > height - ragged * 1.5 and s.rng.randf() < ragged * 0.5):
				var out := s.rng.randf_range(0.02, 0.2)
				var gap := 0.035
				var p0 := a + along * (x0 + gap) + Vector3(0, y + gap, 0)
				var p1 := a + along * (x1 - gap) + Vector3(0, y + gap, 0)
				var p2 := p1 + Vector3(0, h - gap * 2.0, 0)
				var p3 := p0 + Vector3(0, h - gap * 2.0, 0)
				_raised_face(s, p0, p1, p2, p3, toward, out, s.vary(color, 0.13))
			x += w
		y += h
		course += 1


## A face pushed out of a wall, with sloped edges. Points run along the wall, bottom then top.
static func _raised_face(s: Sculpt, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, toward: Vector3, out: float, c: Color) -> void:
	var m := (p0 + p2) * 0.5
	var o := toward * out
	var q: Array[Vector3] = [p0.lerp(m, 0.08) + o, p1.lerp(m, 0.08) + o, p2.lerp(m, 0.08) + o, p3.lerp(m, 0.08) + o]
	var p: Array[Vector3] = [p0, p1, p2, p3]
	if (p1 - p0).cross(p3 - p0).dot(toward) < 0.0:
		p = [p1, p0, p3, p2]
		q = [q[1], q[0], q[3], q[2]]
	s.quad(q[0], q[1], q[2], q[3], c)
	for i in 4:
		var j := (i + 1) % 4
		s.quad(p[i], p[j], q[j], q[i], c.darkened(0.25 if i == 0 else 0.1))


## A natural cliff from a to b: rough facets leaning back from `toward`, ending in a jagged top.
static func cliff(s: Sculpt, a: Vector3, b: Vector3, height: float, toward: Vector3, color: Color, top_color: Color, depth: float = 1.6, cap_depth: float = 5.5) -> void:
	var along := b - a
	var length := along.length()
	var nx := maxi(2, ceili(length / 2.2))
	var ny := maxi(3, ceili(height / 1.8))
	var grid: Array[PackedVector3Array] = []
	for iy in ny + 1:
		var row := PackedVector3Array()
		for ix in nx + 1:
			var t := float(ix) / nx
			var v := float(iy) / ny
			var edge := 0.0 if ix == 0 or ix == nx else 1.0
			var p := a + along * (t + s.rng.randf_range(-0.3, 0.3) / nx * edge)
			var back := v * v * depth + s.rng.randf_range(0.0, 0.9) * (0.4 if iy == 0 else 1.0)
			p -= toward * back
			p.y = v * height * (1.0 + (s.rng.randf_range(-0.2, 0.25) if iy == ny else 0.0)) + (s.rng.randf_range(-0.4, 0.4) if iy > 0 and iy < ny else 0.0)
			row.push_back(p)
		grid.append(row)
	# A cap that slopes away, so the top reads as ground and not as cardboard.
	var cap := PackedVector3Array()
	for p in grid[ny]:
		cap.push_back(p - toward * cap_depth * s.rng.randf_range(0.75, 1.25) + Vector3(0, s.rng.randf_range(-0.05, 0.25) * cap_depth, 0))
	# The hill rounds off at its two ends.
	for ix: int in [0, nx]:
		cap[ix].y -= height * 0.4
	grid.append(cap)
	# A thin wall between two areas can be seen from behind, so it gets a back as well.
	if cap_depth < 2.0:
		var foot := PackedVector3Array()
		for p in cap:
			foot.push_back(Vector3(p.x, a.y, p.z) - toward * 0.4)
		grid.append(foot)
	var flip := along.cross(Vector3.UP).dot(toward) < 0.0
	for iy in grid.size() - 1:
		for ix in nx:
			var c := top_color if iy == ny else color if iy > ny else color.lerp(top_color, 0.25 * float(iy) / ny if s.rng.randf() > 0.25 else 0.55 * float(iy) / ny)
			var p0 := grid[iy][ix]
			var p1 := grid[iy][ix + 1]
			var p2 := grid[iy + 1][ix + 1]
			var p3 := grid[iy + 1][ix]
			if flip:
				s.tri(p1, p0, p3, s.vary(c, 0.12))
				s.tri(p1, p3, p2, s.vary(c, 0.12))
			else:
				s.tri(p0, p1, p2, s.vary(c, 0.12))
				s.tri(p0, p2, p3, s.vary(c, 0.12))
	# Close both ends, so a cliff seen from the side is a hill and not a sheet of paper.
	for ix: int in [0, nx]:
		var last := grid[grid.size() - 1][ix]
		var base := Vector3(last.x, a.y, last.z)
		for iy in grid.size() - 1:
			var q0 := grid[iy][ix]
			var q1 := grid[iy + 1][ix]
			var c := s.vary(color.lerp(top_color, 0.3), 0.1)
			s.tri(base, q0, q1, c)
			s.tri(base, q1, q0, c)


## Uneven flagstones filling a rectangle, set in rows. `keep(x, z)` can leave gaps.
static func flagstones(s: Sculpt, area: Rect2, size: float, height: float, color: Color, keep: Callable = Callable(), fill: float = 0.94) -> void:
	var z := area.position.y
	while z < area.end.y - 0.1:
		var d := minf(size * s.rng.randf_range(0.8, 1.15), area.end.y - z)
		var x := area.position.x - size * s.rng.randf() * 0.5
		while x < area.end.x - 0.1:
			var w := size * s.rng.randf_range(0.75, 1.5)
			var x0 := maxf(x, area.position.x)
			var x1 := minf(x + w, area.end.x)
			var at := Vector3((x0 + x1) * 0.5, 0, z + d * 0.5)
			if x1 - x0 > size * 0.3 and s.rng.randf() < fill and (not keep.is_valid() or keep.call(at.x, at.z)):
				var hx := (x1 - x0) * 0.5 - 0.03
				var hz := d * 0.5 - 0.03
				var n := 0.13 * size
				var pts := PackedVector2Array([
					Vector2(-hx + s.rng.randf() * n, -hz + s.rng.randf() * n), Vector2(hx - s.rng.randf() * n, -hz + s.rng.randf() * n),
					Vector2(hx - s.rng.randf() * n, hz - s.rng.randf() * n), Vector2(-hx + s.rng.randf() * n, hz - s.rng.randf() * n)])
				s.paver(at, pts, height * s.rng.randf_range(0.7, 1.0), color)
			x += w
		z += d


## Round cobbles, like a worn town street.
static func cobbles(s: Sculpt, area: Rect2, size: float, height: float, color: Color, keep: Callable = Callable()) -> void:
	var row := 0
	var z := area.position.y + size * 0.5
	while z < area.end.y:
		var x := area.position.x + (size * 0.5 if row % 2 == 0 else size)
		while x < area.end.x:
			var at := Vector3(x + s.rng.randf_range(-0.12, 0.12) * size, 0, z + s.rng.randf_range(-0.12, 0.12) * size)
			if not keep.is_valid() or keep.call(at.x, at.z):
				var pts := PackedVector2Array()
				var o := s.rng.randf()
				for i in 6:
					var a := TAU * (i + o) / 6.0
					var r := size * s.rng.randf_range(0.47, 0.58)
					pts.push_back(Vector2(cos(a), sin(a)) * r)
				s.paver(at, pts, height * s.rng.randf_range(0.55, 1.0), color)
			x += size
		z += size * 0.88
		row += 1


static func stalactite(s: Sculpt, at: Vector3, length: float, r: float, color: Color) -> void:
	s.lathe([Vector2(0.0, -length), Vector2(r * 0.45, -length * 0.5), Vector2(r, 0)], at, color, 5)


# ------------------------------------------------------------ light

static func flame(s: Sculpt, at: Vector3, size: float, outer: Color = FIRE, core: Color = FIRE_CORE) -> void:
	var was := s.layer
	s.layer = Sculpt.Layer.GLOW
	s.sway(1.0, at.y + size * 0.25, size)
	for i in 3:
		var a := TAU * i / 3.0 + s.rng.randf()
		s.lathe([Vector2(0.0, 0), Vector2(size * 0.24, size * 0.3), Vector2(0.0, size * s.rng.randf_range(0.8, 1.15))], at + Vector3(cos(a), 0, sin(a)) * size * 0.16, outer, 5)
	s.lathe([Vector2(0.0, 0), Vector2(size * 0.18, size * 0.22), Vector2(0.0, size * 0.75)], at + Vector3(0, 0.02, 0), core, 5)
	s.sway(0.0)
	s.layer = was


## An iron fire bowl on three legs.
static func brazier(s: Sculpt, at: Vector3, height: float = 1.2, outer: Color = FIRE, core: Color = FIRE_CORE) -> void:
	s.begin(at)
	for i in 3:
		var a := TAU * i / 3.0
		s.tube([Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), Vector3(cos(a) * 0.18, height * 0.5, sin(a) * 0.18), Vector3(cos(a) * 0.4, height, sin(a) * 0.4)], 0.045, 0.045, IRON, 4)
	s.lathe([Vector2(0.12, 0), Vector2(0.42, 0.16), Vector2(0.5, 0.34), Vector2(0.44, 0.34), Vector2(0.3, 0.22)], Vector3(0, height - 0.15, 0), IRON, 8)
	flame(s, Vector3(0, height + 0.08, 0), 0.85, outer, core)
	s.end()


## A torch in an iron bracket, for a wall facing `turn`.
static func wall_torch(s: Sculpt, at: Vector3, turn: float, outer: Color = FIRE, core: Color = FIRE_CORE) -> void:
	s.begin(at, turn)
	s.box(Vector3(0.3, 0.5, 0.08), Vector3(0, 0, 0.04), IRON)
	s.tube([Vector3(0, -0.1, 0.05), Vector3(0, -0.15, 0.3), Vector3(0, 0.05, 0.4)], 0.04, 0.04, IRON, 4)
	s.cyl(0.07, 0.12, 0.5, Vector3(0, -0.05, 0.4), DARK_WOOD, 6)
	s.lathe([Vector2(0.1, 0), Vector2(0.2, 0.12), Vector2(0.18, 0.2)], Vector3(0, 0.4, 0.4), IRON, 6)
	flame(s, Vector3(0, 0.55, 0.4), 0.6, outer, core)
	s.end()


static func _lantern_body(s: Sculpt, at: Vector3, color: Color, size: float = 1.0) -> void:
	s.begin(at, 0.0, size)
	s.cyl(0.14, 0.17, 0.06, Vector3(0, -0.02, 0), IRON, 6)
	s.cyl(0.2, 0.05, 0.14, Vector3(0, 0.34, 0), IRON, 6)
	for i in 3:
		var a := TAU * i / 3.0
		s.box(Vector3(0.025, 0.34, 0.025), Vector3(cos(a) * 0.15, 0.17, sin(a) * 0.15), IRON)
	s.layer = Sculpt.Layer.GLOW
	s.lathe([Vector2(0.07, 0.03), Vector2(0.12, 0.17), Vector2(0.06, 0.32)], Vector3.ZERO, color, 6)
	s.layer = Sculpt.Layer.SOLID
	s.end()


static func lantern_post(s: Sculpt, at: Vector3, turn: float = 0.0, color: Color = LANTERN) -> void:
	s.begin(at, turn)
	s.box(Vector3(0.5, 0.25, 0.5), Vector3(0, 0.12, 0), STONE, Vector3.ZERO, Vector2(0.8, 0.8))
	s.box(Vector3(0.18, 3.1, 0.18), Vector3(0, 1.7, 0), DARK_WOOD, Vector3.ZERO, Vector2(0.75, 0.75))
	s.tube([Vector3(0, 3.1, 0), Vector3(0, 3.45, 0.25), Vector3(0, 3.4, 0.6), Vector3(0, 3.2, 0.72)], 0.06, 0.04, DARK_WOOD, 5)
	s.tube([Vector3(0, 2.6, 0.05), Vector3(0, 3.2, 0.4)], 0.035, 0.035, DARK_WOOD, 4)
	_lantern_body(s, Vector3(0, 2.68, 0.72), color, 1.25)
	s.end()


## A sagging line of little lanterns between two points.
static func lantern_string(s: Sculpt, a: Vector3, b: Vector3, count: int, sag: float, colors: Array = [LANTERN]) -> void:
	var path: Array = []
	for i in 13:
		var t := i / 12.0
		path.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	s.tube(path, 0.02, 0.02, ROPE.darkened(0.4), 3)
	for i in count:
		var t := (i + 1.0) / (count + 1.0)
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t) + 0.34, 0)
		_lantern_body(s, p, colors[i % colors.size()], 0.75)


static func candles(s: Sculpt, at: Vector3, count: int = 4, color: Color = FIRE_CORE) -> void:
	for i in count:
		var a := TAU * i / count + s.rng.randf()
		var p := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf_range(0.08, 0.28)
		var h := s.rng.randf_range(0.12, 0.35)
		s.cyl(0.05, 0.045, h, p, Color(0.85, 0.8, 0.66), 5)
		flame(s, p + Vector3(0, h, 0), 0.16, color, color.lightened(0.4))


static func campfire(s: Sculpt, at: Vector3) -> void:
	s.begin(at)
	for i in 9:
		var a := TAU * i / 9.0
		rock(s, Vector3(cos(a) * 0.85, 0, sin(a) * 0.85), 0.26, STONE.darkened(0.2))
	s.cyl(0.7, 0.7, 0.05, Vector3.ZERO, Color(0.12, 0.1, 0.09), 9)
	for i in 5:
		var a := TAU * i / 5.0
		s.tube([Vector3(cos(a) * 0.6, 0.08, sin(a) * 0.6), Vector3(cos(a + 0.3) * 0.05, 0.6, sin(a + 0.3) * 0.05)], 0.09, 0.07, DARK_WOOD, 5)
	flame(s, Vector3(0, 0.15, 0), 1.15)
	s.end()


# ------------------------------------------------------------ everyday things

static func crate(s: Sculpt, at: Vector3, size: float = 1.0, turn: float = 0.0, color: Color = WOOD) -> void:
	s.begin(at, turn, size)
	s.box(Vector3(0.92, 0.92, 0.92), Vector3(0, 0.48, 0), color.darkened(0.15))
	for y: float in [0.06, 0.94]:
		for k: float in [-0.45, 0.45]:
			s.box(Vector3(1.0, 0.12, 0.1), Vector3(0, y, k), color)
			s.box(Vector3(0.1, 0.12, 1.0), Vector3(k, y, 0), color)
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.45, 0.45]:
			s.box(Vector3(0.12, 0.98, 0.12), Vector3(x, 0.5, z), color.lightened(0.05))
	for z: float in [-0.47, 0.47]:
		s.box(Vector3(0.1, 1.1, 0.05), Vector3(0, 0.5, z), color, Vector3(0, 0, 42))
	s.end()


static func barrel(s: Sculpt, at: Vector3, size: float = 1.0, lying: float = -1.0, color: Color = WOOD) -> void:
	s.begin(at, lying if lying >= 0.0 else s.rng.randf() * 360.0, size)
	var turn := Vector3(90, 0, 0) if lying >= 0.0 else Vector3.ZERO
	var base := Vector3(0, 0.44, -0.55) if lying >= 0.0 else Vector3.ZERO
	s.lathe([Vector2(0.34, 0), Vector2(0.43, 0.3), Vector2(0.45, 0.55), Vector2(0.43, 0.8), Vector2(0.34, 1.1), Vector2(0.29, 1.1), Vector2(0.29, 1.04)], base, color, 10, turn)
	for y: float in [0.22, 0.82]:
		s.lathe([Vector2(0.415, 0), Vector2(0.445, 0.03), Vector2(0.445, 0.08), Vector2(0.415, 0.1)], base + (Vector3(0, 0, y) if lying >= 0.0 else Vector3(0, y, 0)), IRON, 10, turn)
	s.end()


static func sack(s: Sculpt, at: Vector3, size: float = 1.0, color: Color = Color(0.64, 0.55, 0.4)) -> void:
	s.begin(at, s.rng.randf() * 360.0, size)
	s.ball(Vector3(0.36, 0.34, 0.3), Vector3(0, 0.3, 0), color, 0.08, 1)
	s.lathe([Vector2(0.14, 0), Vector2(0.08, 0.1), Vector2(0.17, 0.24)], Vector3(0, 0.56, 0), color, 6)
	s.cyl(0.095, 0.095, 0.05, Vector3(0, 0.64, 0), ROPE, 6)
	s.end()


## A wicker basket heaped with something (fish, apples, runestones).
static func basket(s: Sculpt, at: Vector3, fill: Color, size: float = 1.0) -> void:
	s.begin(at, 0.0, size)
	s.lathe([Vector2(0.26, 0), Vector2(0.38, 0.34), Vector2(0.41, 0.36), Vector2(0.35, 0.36), Vector2(0.32, 0.28)], Vector3.ZERO, ROPE.darkened(0.1), 9)
	for i in 9:
		var a := s.rng.randf() * TAU
		var d := s.rng.randf_range(0.0, 0.24)
		s.ball(Vector3.ONE * 0.1, Vector3(cos(a) * d, 0.36 + (0.24 - d) * 0.4, sin(a) * d), s.vary(fill, 0.2), 0.0, 0)
	s.end()


static func rope_coil(s: Sculpt, at: Vector3, r: float = 0.4) -> void:
	for k in 3:
		var path: Array = []
		for i in 11:
			var a := TAU * i / 10.0
			path.append(at + Vector3(cos(a) * (r - k * 0.04), 0.06 + k * 0.1, sin(a) * (r - k * 0.04)))
		s.tube(path, 0.055, 0.055, ROPE, 4)


static func bench(s: Sculpt, at: Vector3, turn: float, length: float = 2.4) -> void:
	s.begin(at, turn)
	s.box(Vector3(length, 0.12, 0.6), Vector3(0, 0.46, 0), PALE_WOOD)
	for x: float in [-length * 0.36, length * 0.36]:
		s.box(Vector3(0.16, 0.42, 0.5), Vector3(x, 0.21, 0), DARK_WOOD, Vector3.ZERO, Vector2(1, 0.7))
	s.end()


static func table(s: Sculpt, at: Vector3, turn: float, size: Vector3 = Vector3(2.4, 0.9, 1.1)) -> void:
	s.begin(at, turn)
	for i in 4:
		s.box(Vector3(size.x, 0.1, size.z / 4.0 - 0.02), Vector3(0, size.y - 0.05, -size.z * 0.5 + (i + 0.5) * size.z / 4.0), PALE_WOOD)
	for x: float in [-size.x * 0.42, size.x * 0.42]:
		for z: float in [-size.z * 0.36, size.z * 0.36]:
			s.box(Vector3(0.13, size.y - 0.1, 0.13), Vector3(x, (size.y - 0.1) * 0.5, z), DARK_WOOD)
	s.box(Vector3(size.x * 0.84, 0.08, 0.1), Vector3(0, size.y * 0.35, 0), DARK_WOOD)
	s.end()


static func woodpile(s: Sculpt, at: Vector3, turn: float, wide: int = 5, high: int = 3) -> void:
	s.begin(at, turn)
	for y in high:
		for x in wide - y % 2:
			s.cyl(0.17, 0.17, 1.3, Vector3((x - (wide - 1) * 0.5) * 0.35 + (y % 2) * 0.17, 0.17 + y * 0.3, -0.65), s.vary(WOOD, 0.15), 6, Vector3(90, 0, 0))
	s.end()


static func hay_bale(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	var c := Color(0.78, 0.65, 0.33)
	s.box(Vector3(1.4, 0.75, 0.85), Vector3(0, 0.38, 0), c, Vector3.ZERO, Vector2(0.96, 0.94))
	for x: float in [-0.4, 0.4]:
		s.box(Vector3(0.06, 0.79, 0.9), Vector3(x, 0.38, 0), ROPE.darkened(0.35))
	for i in 10:
		s.box(Vector3(0.03, 0.02, 0.4), Vector3(s.rng.randf_range(-0.8, 0.8), s.rng.randf_range(0.02, 0.8), s.rng.randf_range(-0.5, 0.5)), c.lightened(0.1), Vector3(s.rng.randf_range(-30, 30), s.rng.randf() * 360, 0))
	s.end()


## A round Norse shield, facing +z. `a` and `b` are the painted quarters.
static func shield(s: Sculpt, at: Vector3, r: float, a: Color, b: Color, turn: Vector3 = Vector3.ZERO) -> void:
	var basis := Basis.from_euler(turn * (PI / 180.0))
	for i in 12:
		var a0 := TAU * i / 12.0
		var a1 := TAU * (i + 1) / 12.0
		var c := a if (i / 3) % 2 == 0 else b
		var p0 := at + basis * Vector3(cos(a0) * r, sin(a0) * r, 0)
		var p1 := at + basis * Vector3(cos(a1) * r, sin(a1) * r, 0)
		var q0 := at + basis * Vector3(cos(a0) * r * 0.9, sin(a0) * r * 0.9, 0.06)
		var q1 := at + basis * Vector3(cos(a1) * r * 0.9, sin(a1) * r * 0.9, 0.06)
		s.tri(at + basis * Vector3(0, 0, 0.1), q0, q1, s.vary(c, 0.05))
		s.quad(q0, p0, p1, q1, IRON)
		s.tri(at, p1, p0, DARK_WOOD)
	s.lathe([Vector2(r * 0.26, 0), Vector2(r * 0.2, 0.1), Vector2(0.0, 0.18)], at + basis * Vector3(0, 0, 0.08), IRON.lightened(0.15), 8, Vector3(90, 0, 0) + turn)


static func sword(s: Sculpt, at: Vector3, length: float, turn: Vector3) -> void:
	var b := Basis.from_euler(turn * (PI / 180.0))
	s.box(Vector3(0.09, length * 0.78, 0.025), at + b * Vector3(0, length * 0.61, 0), Color(0.6, 0.63, 0.67), turn, Vector2(0.6, 1))
	s.box(Vector3(0.3, 0.05, 0.07), at + b * Vector3(0, length * 0.21, 0), BRONZE, turn)
	s.box(Vector3(0.05, length * 0.2, 0.05), at + b * Vector3(0, length * 0.1, 0), DARK_WOOD, turn)


static func spear(s: Sculpt, at: Vector3, length: float, turn: Vector3) -> void:
	var b := Basis.from_euler(turn * (PI / 180.0))
	s.cyl(0.035, 0.03, length, at, PALE_WOOD, 5, turn)
	s.lathe([Vector2(0.02, 0), Vector2(0.075, 0.12), Vector2(0.0, 0.42)], at + b * Vector3(0, length, 0), IRON.lightened(0.25), 4, turn)


static func axe(s: Sculpt, at: Vector3, length: float, turn: Vector3) -> void:
	var b := Basis.from_euler(turn * (PI / 180.0))
	s.cyl(0.04, 0.035, length, at, DARK_WOOD, 5, turn)
	s.box(Vector3(0.36, 0.3, 0.05), at + b * Vector3(0.18, length * 0.88, 0), IRON.lightened(0.2), turn, Vector2(0.6, 1))


static func weapon_rack(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	for x: float in [-1.2, 1.2]:
		s.box(Vector3(0.14, 1.7, 0.14), Vector3(x, 0.85, 0), DARK_WOOD)
		s.box(Vector3(0.16, 0.12, 0.8), Vector3(x, 0.06, 0), DARK_WOOD)
	for y: float in [0.4, 1.35]:
		s.box(Vector3(2.6, 0.1, 0.12), Vector3(0, y, 0), WOOD)
	spear(s, Vector3(-0.95, 0.05, 0.12), 2.1, Vector3(-4, 0, 0))
	spear(s, Vector3(-0.6, 0.05, 0.12), 2.0, Vector3(-4, 0, 3))
	axe(s, Vector3(-0.15, 0.1, 0.14), 1.5, Vector3(-4, 0, 0))
	sword(s, Vector3(0.4, 0.15, 0.14), 1.5, Vector3(-4, 0, 0))
	sword(s, Vector3(0.8, 0.15, 0.14), 1.4, Vector3(-4, 0, -4))
	s.end()


static func archery_target(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	for x: float in [-0.6, 0.6]:
		s.tube([Vector3(x, 0, 0.25), Vector3(x * 0.5, 2.1, -0.1)], 0.06, 0.05, DARK_WOOD, 5)
	s.tube([Vector3(0, 0, -0.9), Vector3(0, 1.9, -0.1)], 0.06, 0.05, DARK_WOOD, 5)
	s.cyl(0.85, 0.85, 0.25, Vector3(0, 1.25, -0.05), Color(0.78, 0.66, 0.36), 14, Vector3(83, 0, 0))
	var rings: Array[Color] = [Color(0.85, 0.82, 0.72), Color(0.25, 0.38, 0.55), Color(0.85, 0.82, 0.72), Color(0.7, 0.25, 0.2)]
	for i in 4:
		var r := 0.78 - i * 0.2
		s.cyl(r, r, 0.02, Vector3(0, 1.22, 0.2 + i * 0.012), rings[i], 14, Vector3(83, 0, 0))
	for i in 3:
		s.cyl(0.015, 0.015, 0.7, Vector3(s.rng.randf_range(-0.4, 0.4), 1.2 + s.rng.randf_range(-0.4, 0.4), 0.2), PALE_WOOD, 3, Vector3(78, s.rng.randf_range(-10, 10), 0))
	s.end()


static func cart(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	s.box(Vector3(1.5, 0.12, 2.6), Vector3(0, 0.8, 0), WOOD)
	for x: float in [-0.75, 0.75]:
		s.box(Vector3(0.08, 0.5, 2.6), Vector3(x, 1.08, 0), WOOD.darkened(0.1), Vector3(0, 0, -8 * signf(x)))
		s.box(Vector3(0.1, 0.1, 2.2), Vector3(x * 0.8, 0.75, 2.2), DARK_WOOD, Vector3(8, 0, 0))
	for x: float in [-0.95, 0.95]:
		for i in 10:
			var a := TAU * i / 10.0
			s.box(Vector3(0.12, 0.42, 0.12), Vector3(x, 0.62 + sin(a) * 0.6, cos(a) * 0.6), DARK_WOOD, Vector3(-rad_to_deg(a), 0, 0))
		for i in 3:
			s.box(Vector3(0.07, 1.15, 0.07), Vector3(x, 0.62, 0), WOOD, Vector3(i * 60.0, 0, 0))
	for i in 5:
		sack(s, Vector3(s.rng.randf_range(-0.4, 0.4), 0.85, -0.9 + i * 0.42), 0.8)
	s.end()


static func well(s: Sculpt, at: Vector3) -> void:
	s.begin(at)
	for y in 3:
		for i in 10:
			var a := TAU * (i + y * 0.5) / 10.0
			s.box(Vector3(0.72, 0.3, 0.36), Vector3(cos(a) * 1.1, 0.15 + y * 0.3, sin(a) * 1.1), s.vary(STONE, 0.12), Vector3(0, 90.0 - rad_to_deg(a), 0))
	s.cyl(0.98, 0.98, 0.02, Vector3(0, 0.55, 0), Color(0.06, 0.12, 0.16), 12)
	for x: float in [-1.15, 1.15]:
		s.box(Vector3(0.16, 2.6, 0.16), Vector3(x, 1.3, 0), DARK_WOOD)
	s.cyl(0.1, 0.1, 2.2, Vector3(-1.1, 1.85, 0), WOOD, 6, Vector3(0, 0, -90))
	s.tube([Vector3(0, 1.85, 0), Vector3(0, 1.0, 0)], 0.025, 0.025, ROPE, 3)
	s.lathe([Vector2(0.15, 0), Vector2(0.2, 0.3)], Vector3(0, 0.72, 0), WOOD, 7)
	gable_roof(s, Vector3(0, 2.45, 0), Vector3(3.1, 0.75, 2.2), DARK_WOOD.lightened(0.05), false)
	s.end()


## Cloth hanging from a cross-bar: `height` long, moving in the wind.
static func banner(s: Sculpt, at: Vector3, turn: float, width: float, height: float, color: Color, trim: Color, mark: int = -1) -> void:
	s.begin(at, turn)
	s.cyl(0.05, 0.05, width + 0.4, Vector3(-width * 0.5 - 0.2, 0, 0), DARK_WOOD, 5, Vector3(0, 0, -90))
	s.layer = Sculpt.Layer.SWAY
	s.sway(0.7, 0.0, -height)
	var rows := 6
	for i in rows:
		var y0 := -height * i / rows
		var y1 := -height * (i + 1) / rows
		var tail := 0.0 if i < rows - 1 else width * 0.35
		var h := width * 0.5
		s.quad(Vector3(-h, y1 - tail * 0.0, 0), Vector3(0, y1 + tail, 0), Vector3(0, y0, 0), Vector3(-h, y0, 0), color)
		s.quad(Vector3(0, y1 + tail, 0), Vector3(h, y1, 0), Vector3(h, y0, 0), Vector3(0, y0, 0), color)
		for x: float in [-h, h - 0.1]:
			s.quad(Vector3(x, y1, 0.01), Vector3(x + 0.1, y1, 0.01), Vector3(x + 0.1, y0, 0.01), Vector3(x, y0, 0.01), trim)
	if mark >= 0:
		RuneShapes.rune(s, mark, Vector3(0, -height * 0.62, 0.02), height * 0.42, trim, 0.14)
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID
	s.end()


static func banner_pole(s: Sculpt, at: Vector3, turn: float, color: Color, trim: Color, mark: int, height: float = 5.0) -> void:
	s.box(Vector3(0.5, 0.3, 0.5), at + Vector3(0, 0.15, 0), STONE, Vector3.ZERO, Vector2(0.8, 0.8))
	s.cyl(0.1, 0.07, height, at, DARK_WOOD, 6)
	s.lathe([Vector2(0.0, 0), Vector2(0.13, 0.12), Vector2(0.0, 0.4)], at + Vector3(0, height, 0), BRONZE, 5)
	s.begin(at, turn)
	banner(s, Vector3(0, height - 0.35, 0.14), 0, 1.1, 2.6, color, trim, mark)
	s.end()


## A wooden fence from a to b.
static func fence(s: Sculpt, a: Vector3, b: Vector3, height: float = 1.1, color: Color = WOOD) -> void:
	var length := a.distance_to(b)
	var n := maxi(1, roundi(length / 2.0))
	var turn := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x))
	for i in n + 1:
		s.box(Vector3(0.16, height * s.rng.randf_range(1.05, 1.25), 0.16), a.lerp(b, float(i) / n) + Vector3(0, height * 0.55, 0), color.darkened(0.25), Vector3(s.rng.randf_range(-4, 4), turn, s.rng.randf_range(-4, 4)), Vector2(0.7, 0.7))
		if i < n:
			for y: float in [0.45, 0.85]:
				s.box(Vector3(length / n + 0.1, 0.12, 0.07), a.lerp(b, (i + 0.5) / n) + Vector3(0, height * y, 0), color, Vector3(0, turn, s.rng.randf_range(-2.5, 2.5)))


## Sharpened logs side by side.
static func palisade(s: Sculpt, a: Vector3, b: Vector3, height: float = 3.2, color: Color = WOOD) -> void:
	var n := maxi(2, roundi(a.distance_to(b) / 0.52))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var h := height * s.rng.randf_range(0.9, 1.08)
		s.lathe([Vector2(0.28, 0), Vector2(0.27, h - 0.5), Vector2(0.0, h)], p, s.vary(color, 0.12), 6)
	var turn := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x))
	s.box(Vector3(a.distance_to(b), 0.14, 0.7), (a + b) * 0.5 + Vector3(0, height * 0.62, 0), color.darkened(0.3), Vector3(0, turn, 0))


static func signpost(s: Sculpt, at: Vector3, arms: Array) -> void:
	s.box(Vector3(0.2, 3.2, 0.2), at + Vector3(0, 1.6, 0), DARK_WOOD, Vector3.ZERO, Vector2(0.7, 0.7))
	for i in arms.size():
		s.begin(at + Vector3(0, 2.75 - i * 0.4, 0), arms[i])
		s.cutout(PackedVector2Array([Vector2(0.05, -0.14), Vector2(1.1, -0.14), Vector2(1.35, 0.0), Vector2(1.1, 0.14), Vector2(0.05, 0.14)]), 0.07, PALE_WOOD)
		s.end()


static func tent(s: Sculpt, at: Vector3, turn: float, cloth: Color, trim: Color, size: Vector3 = Vector3(3.0, 2.4, 3.6)) -> void:
	s.begin(at, turn)
	var w := size.x * 0.5
	var h := size.y
	var d := size.z * 0.5
	for z: float in [-d, d]:
		for x: float in [-1.0, 1.0]:
			s.tube([Vector3(x * w * 1.05, 0, z), Vector3(-x * 0.25, h + 0.45, z)], 0.07, 0.05, DARK_WOOD, 5)
	s.cyl(0.06, 0.06, size.z + 0.5, Vector3(0, h, -d - 0.25), DARK_WOOD, 5, Vector3(90, 0, 0))
	for i in 4:
		var z0 := -d + size.z * i / 4.0
		var z1 := -d + size.z * (i + 1) / 4.0
		var c := cloth if i % 2 == 0 else trim
		for x: float in [-1.0, 1.0]:
			var lo0 := Vector3(x * w, 0.05, z0)
			var lo1 := Vector3(x * w, 0.05, z1)
			var mid0 := Vector3(x * w * 0.42, h * 0.52, z0)
			var mid1 := Vector3(x * w * 0.42, h * 0.52, z1)
			var hi0 := Vector3(0, h, z0)
			var hi1 := Vector3(0, h, z1)
			for part: Array in [[lo0, lo1, mid1, mid0], [mid0, mid1, hi1, hi0]]:
				s.quad(part[0], part[1], part[2], part[3], c)
				s.quad(part[3], part[2], part[1], part[0], c.darkened(0.35))
	s.end()


# ------------------------------------------------------------ buildings

## A thick pitched roof around `at` (the eaves' middle). `turf` grows grass on it.
static func gable_roof(s: Sculpt, at: Vector3, size: Vector3, color: Color, turf: bool) -> void:
	s.begin(at)
	var nx := maxi(2, roundi(size.x / 1.3))
	var nz := 4
	for side: float in [-1.0, 1.0]:
		var grid: Array = []
		for ix in nx + 1:
			var row: Array[Vector3] = []
			for iz in nz + 1:
				var t := float(iz) / nz
				# A slight hollow in the slope, and a ridge that rises toward the gables.
				var x := -size.x * 0.5 + size.x * ix / nx
				var lift := absf(x) / size.x * 0.5 * size.y * 0.18
				var y := size.y * pow(t, 0.92) + lift * t + (s.rng.randf_range(-0.05, 0.05) if turf else 0.0)
				row.append(Vector3(x, y, side * size.z * 0.5 * (1.0 - t)))
			grid.append(row)
		for ix in nx:
			for iz in nz:
				var p0: Vector3 = grid[ix][iz]
				var p1: Vector3 = grid[ix + 1][iz]
				var p2: Vector3 = grid[ix + 1][iz + 1]
				var p3: Vector3 = grid[ix][iz + 1]
				var c := s.vary(color, 0.1)
				if side > 0.0:
					s.quad(p0, p1, p2, p3, c)
				else:
					s.quad(p1, p0, p3, p2, c)
			# Underside and the thick edge at the eaves.
			var e0: Vector3 = grid[ix][0]
			var e1: Vector3 = grid[ix + 1][0]
			var down := Vector3(0, -0.24, -side * 0.06)
			if side > 0.0:
				s.quad(e0 + down, e1 + down, e1, e0, DARK_WOOD)
			else:
				s.quad(e1 + down, e0 + down, e0, e1, DARK_WOOD)
			var r0: Vector3 = grid[ix][nz]
			var r1: Vector3 = grid[ix + 1][nz]
			if side > 0.0:
				s.quad(e1 + down, e0 + down, r0 + Vector3(0, -0.24, 0), r1 + Vector3(0, -0.24, 0), DARK_WOOD.darkened(0.3))
			else:
				s.quad(e0 + down, e1 + down, r1 + Vector3(0, -0.24, 0), r0 + Vector3(0, -0.24, 0), DARK_WOOD.darkened(0.3))
	s.cyl(0.13, 0.13, size.x + 0.3, Vector3(-size.x * 0.5 - 0.15, size.y + 0.02, 0), DARK_WOOD, 6, Vector3(0, 0, -90))
	if turf:
		s.layer = Sculpt.Layer.SWAY
		for i in int(size.x * size.z * 1.6):
			var x := s.rng.randf_range(-0.48, 0.48) * size.x
			var t := s.rng.randf_range(0.02, 0.95)
			var side := 1.0 if s.rng.randf() > 0.5 else -1.0
			grass_tuft(s, Vector3(x, size.y * pow(t, 0.92), side * size.z * 0.5 * (1.0 - t)), s.rng.randf_range(0.2, 0.42), color.lightened(0.12))
		s.layer = Sculpt.Layer.SOLID
	s.end()


## A crossed pair of gable boards ending in dragon heads, at the end of a roof.
static func gable_boards(s: Sculpt, at: Vector3, half_width: float, rise: float, color: Color) -> void:
	var slope := Vector2(half_width, rise).normalized()
	var length := Vector2(half_width, rise).length()
	for side: float in [-1.0, 1.0]:
		s.begin(at)
		var foot := Vector2(-side * half_width, 0)
		var dir := Vector2(side * slope.x, slope.y)
		var n := Vector2(-dir.y, dir.x) * 0.14 * side
		var tip := foot + dir * (length + 0.35)
		s.cutout(PackedVector2Array([foot - n, tip - n, tip + n, foot + n]), 0.12, color)
		dragon_head(s, Vector3(tip.x, tip.y, 0), side, 0.75, color)
		s.end()


## A carved dragon's head in profile, looking toward `side` along x.
static func dragon_head(s: Sculpt, at: Vector3, side: float, size: float, color: Color) -> void:
	var o: Array[Vector2] = [Vector2(-0.18, -0.25), Vector2(0.14, -0.2), Vector2(0.24, 0.18), Vector2(0.4, 0.3), Vector2(0.8, 0.26), Vector2(0.62, 0.36), Vector2(0.86, 0.5),
		Vector2(0.62, 0.66), Vector2(0.4, 0.72), Vector2(0.3, 0.98), Vector2(0.14, 0.72), Vector2(-0.12, 0.92), Vector2(-0.04, 0.6), Vector2(-0.3, 0.62), Vector2(-0.14, 0.3)]
	var pts := PackedVector2Array()
	for p in o:
		pts.push_back(Vector2(p.x * side, p.y) * size)
	s.begin(at)
	s.cutout(pts, 0.16 * size, color)
	s.layer = Sculpt.Layer.GLOW
	for z: float in [-0.09, 0.09]:
		s.ball(Vector3.ONE * 0.045 * size, Vector3(0.36 * side, 0.54, z) * size, LANTERN, 0.0, 0)
	s.layer = Sculpt.Layer.SOLID
	s.end()


## A turf-roofed longhouse with its door on +z. `size` is the wall box (the collision box).
static func longhouse(s: Sculpt, at: Vector3, turn: float, size: Vector3, shield_color: Color, wall: Color = WOOD) -> void:
	s.begin(at, turn)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var wall_h := size.y * 0.82
	# Stone footing.
	for side: float in [-1.0, 1.0]:
		var x := -hx
		while x < hx:
			rock(s, Vector3(x, 0.08, side * (hz + 0.02)), 0.36, STONE)
			x += 0.62
		var z := -hz
		while z < hz:
			rock(s, Vector3(side * (hx + 0.02), 0.08, z), 0.36, STONE)
			z += 0.62
	# Upright wall planks.
	var n := roundi(size.x / 0.45)
	for i in n:
		var x := -hx + (i + 0.5) * size.x / n
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and absf(x) < 0.85:
				continue
			s.box(Vector3(size.x / n - 0.03, wall_h, 0.16), Vector3(x, wall_h * 0.5, side * (hz - 0.04)), s.vary(wall, 0.16))
	var m := roundi(size.z / 0.45)
	var rise := size.y * 0.78
	for i in m:
		var z := -hz + (i + 0.5) * size.z / m
		var h := wall_h + rise * (1.0 - absf(z) / hz) * 0.86
		for side: float in [-1.0, 1.0]:
			s.box(Vector3(0.16, h, size.z / m - 0.03), Vector3(side * (hx - 0.04), h * 0.5, z), s.vary(wall, 0.16))
	# Corner posts, the beam under the eaves, and a painted band.
	for x: float in [-hx, hx]:
		for z: float in [-hz, hz]:
			s.cyl(0.2, 0.17, wall_h + 0.2, Vector3(x, 0, z), DARK_WOOD, 7)
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(size.x + 0.5, 0.22, 0.24), Vector3(0, wall_h, side * hz), DARK_WOOD)
	gable_roof(s, Vector3(0, wall_h - 0.18, 0), Vector3(size.x + 1.3, rise + 0.45, size.z + 1.9), Color(0.33, 0.41, 0.2), true)
	for side: float in [-1.0, 1.0]:
		s.begin(Vector3(side * (hx + 0.72), wall_h - 0.12, 0), 90.0 * side)
		gable_boards(s, Vector3.ZERO, hz + 0.9, rise + 0.62, DARK_WOOD.lightened(0.05))
		s.end()
	# The doorway: carved frame, a door standing ajar, warm light inside.
	for x: float in [-0.85, 0.85]:
		s.box(Vector3(0.24, 2.3, 0.4), Vector3(x, 1.15, hz + 0.08), DARK_WOOD)
	s.box(Vector3(2.2, 0.28, 0.46), Vector3(0, 2.36, hz + 0.08), DARK_WOOD)
	s.box(Vector3(1.6, 0.12, 0.8), Vector3(0, 0.06, hz + 0.35), STONE)
	s.box(Vector3(0.75, 2.1, 0.1), Vector3(-0.62, 1.08, hz + 0.42), wall.lightened(0.05), Vector3(0, -62, 0))
	s.layer = Sculpt.Layer.GLOW
	s.quad(Vector3(-0.75, 0.05, hz - 0.02), Vector3(0.75, 0.05, hz - 0.02), Vector3(0.75, 2.2, hz - 0.02), Vector3(-0.75, 2.2, hz - 0.02), Color(0.85, 0.42, 0.14))
	RuneShapes.row(s, s.rng.randi_range(0, 11), 5, Vector3(0, 2.27, hz + 0.33), 0.18, 0.32, LANTERN)
	# Two small windows.
	for x: float in [-hx * 0.62, hx * 0.62]:
		s.quad(Vector3(x - 0.3, 1.25, hz + 0.06), Vector3(x + 0.3, 1.25, hz + 0.06), Vector3(x + 0.3, 1.8, hz + 0.06), Vector3(x - 0.3, 1.8, hz + 0.06), Color(0.95, 0.55, 0.2))
	s.layer = Sculpt.Layer.SOLID
	for x: float in [-hx * 0.62, hx * 0.62]:
		s.box(Vector3(0.8, 0.1, 0.14), Vector3(x, 1.2, hz + 0.1), DARK_WOOD)
		s.box(Vector3(0.8, 0.1, 0.14), Vector3(x, 1.86, hz + 0.1), DARK_WOOD)
		s.box(Vector3(0.05, 0.6, 0.1), Vector3(x, 1.52, hz + 0.1), DARK_WOOD)
		s.box(Vector3(0.05, 0.64, 0.34), Vector3(x - 0.42, 1.52, hz + 0.2), wall, Vector3(0, 20, 0))
		s.box(Vector3(0.05, 0.64, 0.34), Vector3(x + 0.42, 1.52, hz + 0.2), wall, Vector3(0, -20, 0))
	shield(s, Vector3(1.45, 1.75, hz + 0.1), 0.38, shield_color, Color(0.82, 0.76, 0.62))
	shield(s, Vector3(-1.75, 1.75, hz + 0.1), 0.38, Color(0.82, 0.76, 0.62), shield_color)
	_lantern_body(s, Vector3(0, 1.88, hz + 0.6), LANTERN, 0.9)
	s.end()


## A stone arch over a passage: two pillars of blocks and a carved lintel.
static func gateway(s: Sculpt, at: Vector3, gap: float, height: float, color: Color, glow: Color, thick: float = 1.5) -> void:
	s.begin(at)
	for side: float in [-1.0, 1.0]:
		var y := 0.0
		while y < height:
			var h := minf(s.rng.randf_range(0.7, 1.0), height - y + 0.05)
			s.box(Vector3(1.25 * s.rng.randf_range(0.92, 1.06), h - 0.04, thick * s.rng.randf_range(0.94, 1.06)), Vector3(side * (gap * 0.5 + 0.55), y + h * 0.5, 0), s.vary(color, 0.1))
			y += h
		s.layer = Sculpt.Layer.GLOW
		for f: float in [0.0, 180.0]:
			s.begin(Vector3(side * (gap * 0.5 + 0.55), 0, 0), f)
			RuneShapes.ogham(s, Vector3(0, height * 0.2, thick * 0.54), height * 0.6, glow, 0.2)
			s.end()
		s.layer = Sculpt.Layer.SOLID
	s.box(Vector3(gap + 3.2, 1.0, thick * 1.15), Vector3(0, height + 0.5, 0), color.lightened(0.04), Vector3(0, 0, 0.6), Vector2(0.96, 0.9))
	s.layer = Sculpt.Layer.GLOW
	for f: float in [0.0, 180.0]:
		s.begin(Vector3.ZERO, f)
		RuneShapes.row(s, 3, maxi(3, int(gap / 1.3)), Vector3(0, height + 0.22, thick * 0.585), 0.55, 1.1, glow)
		s.end()
	s.layer = Sculpt.Layer.SOLID
	s.end()


# ------------------------------------------------------------ ships and shore

## A clinker-built longship, bow toward +z. `sail` alpha 0 leaves the sail off.
static func longship(s: Sculpt, at: Vector3, turn: float, length: float, sail: Color, stripe: Color, wreck: bool = false, tilt: Vector2 = Vector2.ZERO) -> void:
	s.begin(at, turn, 1.0, tilt)
	var half := length * 0.5
	var beam := length * 0.13
	var stations := 14
	var strakes := 4
	var hull: Array = []
	for i in stations + 1:
		var t := -1.0 + 2.0 * i / stations
		var w := beam * pow(maxf(1.0 - pow(absf(t), 2.4), 0.0), 0.8) + 0.06
		var lift := pow(absf(t), 3.2) * length * 0.09
		var deep := 0.9 * (1.0 - pow(absf(t), 4.0) * 0.7)
		var ring: Array[Vector3] = []
		for k in strakes + 1:
			var v := float(k) / strakes
			ring.append(Vector3(w * sin(v * PI * 0.5), lift - 0.35 + v * v * (deep + 0.35), t * half))
		hull.append(ring)
	var paint: Array[Color] = [DARK_WOOD, WOOD.darkened(0.15), DARK_WOOD.lightened(0.05), WOOD]
	for i in stations:
		if wreck and i in [4, 5, 9]:
			continue
		for k in strakes:
			if wreck and s.rng.randf() < 0.22:
				continue
			var a: Vector3 = hull[i][k]
			var b: Vector3 = hull[i + 1][k]
			var c: Vector3 = hull[i + 1][k + 1]
			var d: Vector3 = hull[i][k + 1]
			var out := Vector3(0.05 * k, 0, 0)
			var m := Vector3(-1, 1, 1)
			var col := s.vary(paint[k], 0.1)
			s.quad(b + out, a + out, d + out, c + out, col)
			s.quad(a + out, b + out, c + out, d + out, col.darkened(0.25))
			s.quad((a + out) * m, (b + out) * m, (c + out) * m, (d + out) * m, col)
			s.quad((b + out) * m, (a + out) * m, (d + out) * m, (c + out) * m, col.darkened(0.25))
	# Gunwales, ribs and rowing benches.
	for side: float in [-1.0, 1.0]:
		var rail: Array = []
		for i in stations + 1:
			var p: Vector3 = hull[i][strakes]
			rail.append(Vector3((p.x + 0.16) * side, p.y + 0.04, p.z))
		if not wreck:
			s.tube(rail, 0.09, 0.09, PALE_WOOD.darkened(0.15), 4)
	for i in range(2, stations - 1, 1 if wreck else 2):
		var p: Vector3 = hull[i][strakes]
		if wreck:
			var rib: Array = []
			for k in range(-strakes, strakes + 1):
				var q: Vector3 = hull[i][absi(k)]
				rib.append(Vector3(q.x * signf(k), q.y + (0.25 * s.rng.randf() if absi(k) == strakes else 0.0), q.z))
			s.tube(rib, 0.08, 0.08, DARK_WOOD, 4)
		else:
			s.box(Vector3(p.x * 2.0, 0.08, 0.35), Vector3(0, p.y - 0.28, p.z), WOOD)
	if not wreck:
		s.box(Vector3(beam * 1.5, 0.06, length * 0.62), Vector3(0, 0.12, 0), WOOD.darkened(0.1))
	# Curved stem and stern posts; a dragon at the bow.
	var end_y: float = (hull[stations][strakes] as Vector3).y
	for side: float in [1.0, -1.0]:
		if wreck and side < 0.0:
			continue
		var z := side * half
		s.tube([Vector3(0, end_y - 1.5, z - side * 0.6), Vector3(0, end_y - 0.4, z), Vector3(0, end_y + 0.9, z + side * 0.35), Vector3(0, end_y + 1.9, z + side * 0.1), Vector3(0, end_y + 2.4, z + side * 0.3)], 0.2, 0.13, DARK_WOOD.lightened(0.06), 6)
		s.begin(Vector3(0, end_y + 2.3, z + side * 0.25), -90.0)
		if side > 0.0:
			dragon_head(s, Vector3.ZERO, 1.0, 1.15, DARK_WOOD.lightened(0.1))
		s.end()
	# Shields along the rails.
	if not wreck:
		for i in range(3, stations - 2):
			for side: float in [-1.0, 1.0]:
				var p: Vector3 = hull[i][strakes].lerp(hull[i + 1][strakes], 0.5)
				var c := sail if i % 2 == 0 else stripe
				shield(s, Vector3((p.x + 0.24) * side, p.y - 0.08, p.z), 0.38, c, c.darkened(0.45), Vector3(0, 90.0 * side, 0))
	# Mast, yard, rigging and sail.
	var mast_h := length * 0.62
	if wreck:
		s.tube([Vector3(0, 0, 0), Vector3(0.3, mast_h * 0.45, 0.3)], 0.17, 0.13, WOOD, 6)
		s.tube([Vector3(1.2, 0.3, -1.0), Vector3(2.6, 0.6, 3.0)], 0.12, 0.08, WOOD, 6)
	else:
		s.cyl(0.17, 0.1, mast_h, Vector3(0, 0, 0), PALE_WOOD, 7)
		s.cyl(0.08, 0.08, length * 0.42, Vector3(-length * 0.21, mast_h * 0.9, 0.18), PALE_WOOD, 5, Vector3(0, 0, -90))
		for z: float in [-half * 0.85, half * 0.85]:
			s.tube([Vector3(0, mast_h * 0.98, 0), Vector3(0, end_y + 0.6, z)], 0.02, 0.02, ROPE, 3)
		for side: float in [-1.0, 1.0]:
			s.tube([Vector3(0, mast_h * 0.94, 0), Vector3(side * beam, 0.75, -1.2)], 0.02, 0.02, ROPE, 3)
			s.tube([Vector3(side * length * 0.2, mast_h * 0.9, 0.2), Vector3(side * beam, 0.7, -half * 0.5)], 0.015, 0.015, ROPE, 3)
	if sail.a > 0.0 and not wreck:
		s.layer = Sculpt.Layer.SWAY
		s.sway(0.45, mast_h * 0.9, -mast_h * 0.6)
		var cols := 8
		var rows := 5
		var sw := length * 0.4
		var sh := mast_h * 0.58
		var at_sail := func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * sw * (1.0 - v * 0.08), mast_h * 0.9 - v * sh, 0.25 + sin(u * PI) * sin(clampf(v * 1.1, 0.0, 1.0) * PI) * length * 0.09)
		for i in cols:
			for j in rows:
				var c := sail if i % 2 == 0 else stripe
				s.quad(at_sail.call(float(i) / cols, float(j + 1) / rows), at_sail.call(float(i + 1) / cols, float(j + 1) / rows), at_sail.call(float(i + 1) / cols, float(j) / rows), at_sail.call(float(i) / cols, float(j) / rows), s.vary(c, 0.03))
		s.sway(0.0)
		s.layer = Sculpt.Layer.SOLID
	s.end()


## A small rowing boat, pulled up on the shore.
static func rowboat(s: Sculpt, at: Vector3, turn: float, color: Color = WOOD) -> void:
	s.begin(at, turn)
	var prev: Array[Vector3] = []
	for i in 9:
		var t := -1.0 + i / 4.0
		var w := 0.72 * sqrt(maxf(1.0 - t * t * 0.94, 0.0))
		var ring: Array[Vector3] = [Vector3(-w, 0.62 + t * t * 0.22, t * 1.9), Vector3(-w * 0.72, 0.2, t * 1.8), Vector3(0, 0.05 + t * t * 0.18, t * 1.75), Vector3(w * 0.72, 0.2, t * 1.8), Vector3(w, 0.62 + t * t * 0.22, t * 1.9)]
		if i > 0:
			for k in 4:
				var c := s.vary(color, 0.08)
				s.quad(prev[k], prev[k + 1], ring[k + 1], ring[k], c.darkened(0.2))
				s.quad(prev[k + 1], prev[k], ring[k], ring[k + 1], c)
		prev = ring
	for z: float in [-0.7, 0.5]:
		s.box(Vector3(1.25, 0.06, 0.3), Vector3(0, 0.46, z), PALE_WOOD)
	s.tube([Vector3(-0.9, 0.7, -1.2), Vector3(0.5, 0.62, 1.3)], 0.035, 0.05, PALE_WOOD, 4)
	s.end()


## Split fish drying on a frame.
static func fish_rack(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	for x: float in [-1.6, 1.6]:
		s.tube([Vector3(x, 0, -0.5), Vector3(x, 2.3, 0.1)], 0.07, 0.05, DARK_WOOD, 5)
		s.tube([Vector3(x, 0, 0.5), Vector3(x, 2.3, -0.1)], 0.07, 0.05, DARK_WOOD, 5)
	for y: float in [1.35, 2.1]:
		s.cyl(0.05, 0.05, 3.6, Vector3(-1.8, y, 0), WOOD, 5, Vector3(0, 0, -90))
		s.layer = Sculpt.Layer.SWAY
		s.sway(0.25, y, -0.6)
		for i in 8:
			var x := -1.45 + i * 0.41
			var c := s.vary(Color(0.66, 0.6, 0.5), 0.15)
			s.quad(Vector3(x - 0.02, y - 0.62, 0.03), Vector3(x + 0.02, y - 0.62, 0.03), Vector3(x + 0.12, y - 0.3, 0.03), Vector3(x - 0.12, y - 0.3, 0.03), c)
			s.quad(Vector3(x - 0.12, y - 0.3, 0.03), Vector3(x + 0.12, y - 0.3, 0.03), Vector3(x + 0.04, y, 0.03), Vector3(x - 0.04, y, 0.03), c)
		s.sway(0.0)
		s.layer = Sculpt.Layer.SOLID
	s.end()


static func anchor(s: Sculpt, at: Vector3, turn: float, size: float = 1.0, tilt: Vector2 = Vector2.ZERO) -> void:
	s.begin(at, turn, size, tilt)
	s.box(Vector3(0.16, 2.0, 0.16), Vector3(0, 1.1, 0), IRON)
	s.box(Vector3(1.0, 0.12, 0.12), Vector3(0, 1.85, 0), DARK_WOOD)
	s.tube([Vector3(-0.8, 0.65, 0), Vector3(-0.55, 0.2, 0), Vector3(0, 0.05, 0), Vector3(0.55, 0.2, 0), Vector3(0.8, 0.65, 0)], 0.1, 0.1, IRON, 5)
	for x: float in [-0.8, 0.8]:
		s.box(Vector3(0.36, 0.3, 0.1), Vector3(x, 0.68, 0), IRON, Vector3(0, 0, 45))
	s.end()


## The ribs of a whale standing out of the sand.
static func whale_ribs(s: Sculpt, at: Vector3, turn: float, count: int = 6, size: float = 1.0) -> void:
	s.begin(at, turn, size)
	for i in count:
		var z := (i - (count - 1) * 0.5) * 1.15
		var k := 1.0 - absf(i - (count - 1) * 0.5) / count * 0.7
		for side: float in [-1.0, 1.0]:
			if s.rng.randf() < 0.12:
				continue
			s.tube([Vector3(side * 0.3, -0.1, z), Vector3(side * 1.5 * k, 0.8 * k, z), Vector3(side * 1.55 * k, 2.1 * k, z + 0.1), Vector3(side * 0.7 * k, 3.1 * k, z + 0.25)], 0.15, 0.05, BONE, 5)
		s.ball(Vector3(0.3, 0.2, 0.42), Vector3(0, 0.08, z), BONE, 0.15, 0)
	s.end()


static func skull(s: Sculpt, at: Vector3, turn: float, size: float = 1.0) -> void:
	s.begin(at, turn, size)
	s.ball(Vector3(0.13, 0.14, 0.16), Vector3(0, 0.17, -0.01), BONE, 0.04, 1)
	s.box(Vector3(0.14, 0.1, 0.1), Vector3(0, 0.06, 0.09), BONE, Vector3.ZERO, Vector2(1.15, 1.0))
	for x: float in [-0.055, 0.055]:
		s.ball(Vector3(0.036, 0.042, 0.03), Vector3(x, 0.16, 0.13), Color(0.08, 0.07, 0.07), 0.0, 0)
	s.end()


static func bones(s: Sculpt, at: Vector3, count: int = 5, spread: float = 0.7) -> void:
	for i in count:
		var a := s.rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf() * spread
		var d := Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * s.rng.randf_range(0.18, 0.32)
		s.tube([p - d + Vector3(0, 0.05, 0), p + d + Vector3(0, 0.07, 0)], 0.035, 0.03, BONE, 4)
	skull(s, at + Vector3(0.1, 0, 0.1), s.rng.randf() * 360.0)


static func urn(s: Sculpt, at: Vector3, size: float = 1.0, color: Color = Color(0.5, 0.33, 0.24)) -> void:
	s.lathe([Vector2(0.14 * size, 0), Vector2(0.3 * size, 0.25 * size), Vector2(0.3 * size, 0.45 * size), Vector2(0.13 * size, 0.68 * size), Vector2(0.18 * size, 0.78 * size), Vector2(0.12 * size, 0.78 * size)], at, color, 9)


## A stone coffin with its lid pushed aside.
static func sarcophagus(s: Sculpt, at: Vector3, turn: float, color: Color, glow: Color = Color(0, 0, 0, 0), open: bool = true) -> void:
	s.begin(at, turn)
	s.box(Vector3(1.5, 0.2, 3.0), Vector3(0, 0.1, 0), color.darkened(0.15))
	for x: float in [-0.6, 0.6]:
		s.box(Vector3(0.18, 0.75, 2.6), Vector3(x, 0.55, 0), color)
	for z: float in [-1.25, 1.25]:
		s.box(Vector3(1.38, 0.75, 0.18), Vector3(0, 0.55, z), color)
	s.box(Vector3(1.0, 0.05, 2.3), Vector3(0, 0.5, 0), Color(0.07, 0.07, 0.08))
	s.box(Vector3(1.5, 0.18, 2.8), Vector3(0.35 if open else 0.0, 1.02, 0.1 if open else 0.0), color.lightened(0.06), Vector3(0, 9 if open else 0, -3 if open else 0), Vector2(0.86, 0.93))
	if glow.a > 0.0:
		s.layer = Sculpt.Layer.GLOW
		for side: float in [-90.0, 90.0]:
			s.begin(Vector3.ZERO, side)
			RuneShapes.row(s, 2, 5, Vector3(0, 0.36, 0.7), 0.38, 0.45, glow)
			s.end()
		s.layer = Sculpt.Layer.SOLID
	s.end()


static func chain(s: Sculpt, from: Vector3, to: Vector3, sag: float = 0.0) -> void:
	var n := maxi(3, int(from.distance_to(to) / 0.24))
	for i in n:
		var t := (i + 0.5) / n
		var p := from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		s.box(Vector3(0.11, 0.24, 0.035) if i % 2 == 0 else Vector3(0.035, 0.24, 0.11), p, IRON, Vector3(0, 0, 0) if absf((to - from).normalized().y) > 0.7 else Vector3(0, rad_to_deg(atan2(-(to.z - from.z), to.x - from.x)), 90))


# ------------------------------------------------------------ plants

static func grass_tuft(s: Sculpt, at: Vector3, height: float, color: Color, blades: int = 3) -> void:
	s.sway(0.7, at.y, height)
	for i in blades:
		var a := s.rng.randf() * TAU
		var lean := Vector3(cos(a), 0, sin(a)) * height * 0.35
		var side := Vector3(-sin(a), 0, cos(a)) * height * 0.11
		var c := s.vary(color, 0.14)
		s.tri(at - side, at + side, at + lean + Vector3(0, height * s.rng.randf_range(0.8, 1.1), 0), c)
	s.sway(0.0)


static func reeds(s: Sculpt, at: Vector3, height: float, count: int, spread: float = 0.5, color: Color = Color(0.45, 0.47, 0.25)) -> void:
	var was := s.layer
	s.layer = Sculpt.Layer.SWAY
	for i in count:
		var a := s.rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf() * spread
		var h := height * s.rng.randf_range(0.65, 1.1)
		var lean := Vector3(s.rng.randf_range(-0.15, 0.15), 0, s.rng.randf_range(-0.15, 0.15)) * h
		s.sway(0.6, p.y, h)
		s.tri(p + Vector3(-0.035, 0, 0), p + Vector3(0.035, 0, 0), p + lean + Vector3(0, h, 0), s.vary(color, 0.15))
		if i % 3 == 0:
			s.lathe([Vector2(0.0, 0), Vector2(0.05, 0.04), Vector2(0.05, 0.26), Vector2(0.0, 0.32)], p + lean * 0.9 + Vector3(0, h * 0.86, 0), Color(0.36, 0.22, 0.12), 4)
	s.sway(0.0)
	s.layer = was


static func bush(s: Sculpt, at: Vector3, r: float, color: Color) -> void:
	var was := s.layer
	s.layer = Sculpt.Layer.SWAY
	s.sway(0.15, at.y, r)
	for i in 3:
		var a := TAU * i / 3.0 + s.rng.randf()
		s.ball(Vector3(r, r * 0.75, r) * s.rng.randf_range(0.6, 0.85), at + Vector3(cos(a) * r * 0.45, r * 0.45, sin(a) * r * 0.45), s.vary(color, 0.12), 0.22, 1)
	s.sway(0.0)
	s.layer = was


static func pine(s: Sculpt, at: Vector3, height: float, color: Color = Color(0.2, 0.32, 0.22)) -> void:
	s.cyl(height * 0.035, height * 0.02, height * 0.4, at, DARK_WOOD, 5)
	var tiers := 4
	for i in tiers:
		var t := float(i) / tiers
		var r := height * 0.24 * (1.0 - t * 0.72)
		var c := color.lightened(t * 0.12)
		s.lathe([Vector2(r * 0.3, height * 0.05), Vector2(r, 0), Vector2(0.0, height * 0.38 * (1.0 - t * 0.25))], at + Vector3(0, height * (0.2 + t * 0.55), 0), c, 7, Vector3(s.rng.randf_range(-3, 3), s.rng.randf() * 60.0, s.rng.randf_range(-3, 3)))


static func birch(s: Sculpt, at: Vector3, height: float, leaf: Color = Color(0.72, 0.6, 0.25)) -> void:
	var lean := Vector3(s.rng.randf_range(-0.12, 0.12), 0, s.rng.randf_range(-0.12, 0.12)) * height
	var trunk := Color(0.82, 0.8, 0.74)
	s.tube([at, at + lean * 0.3 + Vector3(0, height * 0.4, 0), at + lean + Vector3(0, height * 0.85, 0)], height * 0.03, height * 0.012, trunk, 6)
	for i in 5:
		s.box(Vector3(height * 0.055, 0.05, height * 0.055), at + lean * (i * 0.05) + Vector3(0, height * (0.08 + i * 0.075), 0), Color(0.2, 0.18, 0.17), Vector3(0, i * 40.0, 0))
	s.layer = Sculpt.Layer.SWAY
	s.sway(0.3, at.y + height * 0.4, height * 0.5)
	for i in 6:
		var a := TAU * i / 6.0 + s.rng.randf()
		var y := height * s.rng.randf_range(0.55, 0.95)
		var d := height * 0.16 * (1.2 - y / height)  * 1.8
		s.ball(Vector3(0.16, 0.12, 0.16) * height * s.rng.randf_range(0.7, 1.1), at + lean * 0.8 + Vector3(cos(a) * d, y, sin(a) * d), s.vary(leaf, 0.15), 0.25, 1)
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID


## A bare twisted tree. `leaf` alpha above 0 adds sparse leaf clumps.
static func gnarled_tree(s: Sculpt, at: Vector3, height: float, bark: Color = DARK_WOOD, leaf: Color = Color(0, 0, 0, 0), spread: float = 1.0) -> void:
	var bend := Vector3(s.rng.randf_range(-0.2, 0.2), 0, s.rng.randf_range(-0.2, 0.2)) * height
	var fork := at + bend + Vector3(0, height * 0.45, 0)
	s.tube([at + Vector3(0, -0.2, 0), at + bend * 0.2 + Vector3(0, height * 0.15, 0), at + bend * 1.2 + Vector3(0, height * 0.32, 0), fork], height * 0.075, height * 0.045, bark, 6)
	for i in 5:
		var a := TAU * i / 5.0
		s.tube([at + Vector3(0, height * 0.08, 0), at + Vector3(cos(a), 0, sin(a)) * height * 0.13 + Vector3(0, 0.05, 0), at + Vector3(cos(a + 0.3), -0.05, sin(a + 0.3)) * height * 0.22], height * 0.035, height * 0.012, bark, 4)
	var n := 5
	for i in n:
		var a := TAU * i / n + s.rng.randf()
		var d := Vector3(cos(a), 0, sin(a)) * spread
		var mid := fork + d * height * 0.17 + Vector3(0, height * s.rng.randf_range(0.1, 0.2), 0)
		var tip := mid + d.rotated(Vector3.UP, s.rng.randf_range(-0.7, 0.7)) * height * 0.2 + Vector3(0, height * s.rng.randf_range(0.02, 0.2), 0)
		s.tube([fork, mid, tip], height * 0.032, height * 0.006, bark, 4)
		var twig := tip + d.rotated(Vector3.UP, 0.9) * height * 0.1 + Vector3(0, height * 0.08, 0)
		s.tube([mid.lerp(tip, 0.4), twig], height * 0.012, height * 0.003, bark, 3)
		if leaf.a > 0.0:
			s.layer = Sculpt.Layer.SWAY
			s.sway(0.3, at.y + height * 0.4, height * 0.5)
			s.ball(Vector3(0.15, 0.1, 0.15) * height, tip, s.vary(leaf, 0.12), 0.3, 1)
			s.ball(Vector3(0.12, 0.08, 0.12) * height, twig, s.vary(leaf, 0.12), 0.3, 1)
			s.sway(0.0)
			s.layer = Sculpt.Layer.SOLID


static func mushroom(s: Sculpt, at: Vector3, size: float, cap: Color, glow: Color = Color(0, 0, 0, 0)) -> void:
	s.cyl(0.09 * size, 0.06 * size, 0.32 * size, at, Color(0.82, 0.77, 0.66), 5)
	s.lathe([Vector2(0.05 * size, 0), Vector2(0.27 * size, 0.0), Vector2(0.2 * size, 0.14 * size), Vector2(0.0, 0.22 * size)], at + Vector3(0, 0.28 * size, 0), cap, 7)
	if glow.a > 0.0:
		var was := s.layer
		s.layer = Sculpt.Layer.GLOW
		for i in 5:
			var a := TAU * i / 5.0
			s.ball(Vector3.ONE * 0.03 * size, at + Vector3(cos(a) * 0.17 * size, 0.41 * size, sin(a) * 0.17 * size), glow, 0.0, 0)
		s.layer = was


static func lily_pads(s: Sculpt, at: Vector3, count: int, spread: float) -> void:
	for i in count:
		var a := s.rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf() * spread
		var r := s.rng.randf_range(0.18, 0.4)
		s.cyl(r, r * 0.96, 0.02, p, s.vary(Color(0.27, 0.4, 0.2), 0.15), 8)
		if i % 4 == 0:
			s.lathe([Vector2(0.02, 0), Vector2(0.12, 0.1), Vector2(0.05, 0.16)], p + Vector3(0, 0.02, 0), Color(0.9, 0.85, 0.9), 6)


## Strands of kelp or hanging moss, `length` long, fixed at the top.
static func hanging(s: Sculpt, at: Vector3, length: float, count: int, spread: float, color: Color) -> void:
	var was := s.layer
	s.layer = Sculpt.Layer.SWAY
	for i in count:
		var p := at + Vector3(s.rng.randf_range(-spread, spread), 0, s.rng.randf_range(-0.1, 0.1))
		var l := length * s.rng.randf_range(0.5, 1.1)
		s.sway(0.35, p.y, -l)
		var c := s.vary(color, 0.18)
		s.quad(p + Vector3(-0.05, -l * 0.55, 0), p + Vector3(0.07, -l * 0.55, 0), p + Vector3(0.05, 0, 0), p + Vector3(-0.05, 0, 0), c)
		s.tri(p + Vector3(-0.05, -l * 0.55, 0), p + Vector3(0.02, -l, 0.03), p + Vector3(0.07, -l * 0.55, 0), c)
	s.sway(0.0)
	s.layer = was
