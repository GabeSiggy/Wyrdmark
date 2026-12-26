class_name Props
extends RefCounted
## The prop library: every barrel, longship, rune-stone and brazier in the game, drawn into a
## Sculpt. Nothing here collides; levels add plain collision shapes where something should block.
## All props stand on y = 0 and face +z. Some are photo-scanned models (Sculpt.place), the rest are
## shapes that wear a scan. The alpha of a colour here names its material (see Sculpt.Stuff).

const WOOD := Color(0.46, 0.33, 0.21, 2.0 + Sculpt.Stuff.WOOD)
const DARK_WOOD := Color(0.30, 0.21, 0.14, 2.0 + Sculpt.Stuff.WOOD)
const PALE_WOOD := Color(0.62, 0.5, 0.35, 2.0 + Sculpt.Stuff.WOOD)
const IRON := Color(0.27, 0.28, 0.31, 2.0 + Sculpt.Stuff.IRON)
const BRONZE := Color(0.62, 0.45, 0.22, 2.0 + Sculpt.Stuff.BRONZE)
const ROPE := Color(0.62, 0.53, 0.37, 2.0 + Sculpt.Stuff.ROPE)
const STONE := Color(0.5, 0.51, 0.53)
const MOSS := Color(0.34, 0.42, 0.22, 2.0 + Sculpt.Stuff.LAND)
const BONE := Color(0.8, 0.76, 0.64, 2.0 + Sculpt.Stuff.BONE)
const CLOTH := Color(0.64, 0.55, 0.4, 2.0 + Sculpt.Stuff.CLOTH)
const HAY := Color(0.78, 0.65, 0.33, 2.0 + Sculpt.Stuff.HAY)
const CLAY := Color(0.5, 0.33, 0.24, 2.0 + Sculpt.Stuff.BONE)
const WAX := Color(0.85, 0.78, 0.6, 2.0 + Sculpt.Stuff.WAX)
const GOLD := Color(0.95, 0.72, 0.3, 2.0 + Sculpt.Stuff.GOLD)
const RUNE_BLUE := Color(0.35, 0.85, 1.0)
const FIRE := Color(1.0, 0.55, 0.18)
const FIRE_CORE := Color(1.0, 0.85, 0.45)
const LANTERN := Color(1.0, 0.72, 0.34)


# ------------------------------------------------------------ stone

## A scanned boulder; pebbles and footings are small enough to be shaped in code.
static func rock(s: Sculpt, at: Vector3, r: float, color: Color = STONE, squash: float = 0.7) -> void:
	var turn := s.rng.randf() * 360.0
	if r < 0.55:
		s.ball(Vector3(r * s.rng.randf_range(0.85, 1.2), r * squash, r * s.rng.randf_range(0.85, 1.2)), at + Vector3(0, r * squash * 0.45, 0), color, 0.16, 1, Vector3(0, turn, s.rng.randf_range(-12, 12)))
		return
	boulder(s, at, Vector3(r * 2.2, r * squash * 1.75, r * 2.0), turn, color)


## A scanned rock stretched to `size` metres (wide, high, deep), sunk a little into the ground.
static func boulder(s: Sculpt, at: Vector3, size: Vector3, turn: float, color: Color = STONE) -> void:
	var set_name: StringName = &"boulders" if s.rng.randf() < 0.65 else &"crags"
	var part := s.rng.randi_range(0, 6)
	var box: Vector3 = (Sculpt.parts(set_name)[part % Sculpt.parts(set_name).size()] as Mesh).get_aabb().size
	var b := Basis(Vector3.UP, deg_to_rad(turn)) * Basis.from_scale(Vector3(size.x / box.x, size.y / box.y, size.z / box.z))
	s.place(set_name, part, Transform3D(b, at - Vector3(0, size.y * 0.1, 0)), Color(color, 0.8))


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
	_weathered_stone(s, height, width, depth, Color(color, 2.0 + Sculpt.Stuff.ROCK))
	# Moss skirt.
	for i in 5:
		var a := TAU * i / 5.0 + s.rng.randf()
		s.ball(Vector3(0.3, 0.12, 0.3) * width, Vector3(cos(a) * width * 0.5, 0.06, sin(a) * depth * 0.55), MOSS, 0.2, 0)
		s.card(Sculpt.Leaf.GRASS, Vector3(cos(a) * width * 0.6, 0, sin(a) * depth * 0.7), Vector3(cos(a) * 0.1, 0.45, sin(a) * 0.1), Vector3(-sin(a), 0, cos(a)) * 0.3, MOSS, Vector3.UP)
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


## The stone's body: a slab with rounded corners, chipped sides and a slanting, broken top.
static func _weathered_stone(s: Sculpt, height: float, width: float, depth: float, color: Color) -> void:
	var rows := 12
	var sides := 20
	var noise := FastNoiseLite.new()
	noise.seed = s.rng.randi() % 10000
	noise.frequency = 0.9 / maxf(width, 0.4)
	noise.fractal_octaves = 3
	var slant := s.rng.randf_range(-0.12, 0.12) * height
	var grid: Array[Array] = []
	for iy in rows + 1:
		var ring: Array[Vector3] = []
		var t := float(iy) / rows
		# The last rows close over the top.
		var close := 1.0 - pow(maxf(t - 0.86, 0.0) / 0.14, 2.0) * 0.93
		for k in sides:
			var a := TAU * k / sides
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.42) * width * 0.5 * (1.0 - 0.24 * t * t) * close
			var z := signf(sin(a)) * pow(absf(sin(a)), 0.42) * depth * 0.5 * (1.0 - 0.18 * t) * lerpf(close, 1.0, 0.35)
			var y := t * height + slant * t * t * x / width
			var rough := noise.get_noise_3d(x * 1.4, y, z * 1.4)
			# The carved face stays nearly flat; the sides are chipped.
			var chip := rough * width * (0.03 if z > depth * 0.36 and absf(x) < width * 0.36 else 0.16)
			ring.append(Vector3(x, y, z) + Vector3(cos(a), 0, sin(a)) * chip)
		grid.append(ring)
	rounded(s, grid, color)


## Skins a stack of rings (each an array of points round the shape, bottom to top) with soft normals.
static func rounded(s: Sculpt, grid: Array[Array], color: Color, closed: bool = true) -> void:
	var rows := grid.size()
	var sides := grid[0].size()
	var ways: Array[Array] = []
	for iy in rows:
		var line: Array[Vector3] = []
		for k in sides:
			var before := posmod(k - 1, sides) if closed else maxi(k - 1, 0)
			var after := (k + 1) % sides if closed else mini(k + 1, sides - 1)
			var across: Vector3 = grid[iy][after] - grid[iy][before]
			var along: Vector3 = grid[mini(iy + 1, rows - 1)][k] - grid[maxi(iy - 1, 0)][k]
			var n := along.cross(across).normalized()
			line.append(n if n != Vector3.ZERO else Vector3.UP)
		ways.append(line)
	var c := s.vary(color)
	for iy in rows - 1:
		for k in sides if closed else sides - 1:
			var j := (k + 1) % sides
			s.smooth_tri([grid[iy][j], grid[iy][k], grid[iy + 1][k]], [ways[iy][j], ways[iy][k], ways[iy + 1][k]], [c, c, c])
			s.smooth_tri([grid[iy][j], grid[iy + 1][k], grid[iy + 1][j]], [ways[iy][j], ways[iy + 1][k], ways[iy + 1][j]], [c, c, c])
	if closed:
		var top := Vector3.ZERO
		for p: Vector3 in grid[rows - 1]:
			top += p / sides
		for k in sides:
			s.tri(top, grid[rows - 1][(k + 1) % sides], grid[rows - 1][k], c)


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


## A run of scanned stone wall from a to b, up to `height`, with stones jutting out toward `toward`.
## `ragged` metres of its top are broken away. `kind` is a wall in data/scenery/stuff/.
static func block_wall(s: Sculpt, a: Vector3, b: Vector3, height: float, toward: Vector3, color: Color, ragged: float = 0.6, kind: String = "wall_blocks") -> void:
	s.panel(a, b, height, toward, color, kind, ragged)



## A natural cliff from a to b, leaning back from `toward` and ending in a broken top. High cliffs
## get whole scanned rock faces set into them.
static func cliff(s: Sculpt, a: Vector3, b: Vector3, height: float, toward: Vector3, color: Color, top_color: Color, depth: float = 1.6, cap_depth: float = 5.5) -> void:
	var along := b - a
	var length := along.length()
	if along.cross(Vector3.UP).dot(toward) < 0.0:
		var swap := a
		a = b
		b = swap
		along = -along
	along /= length
	var nx := maxi(3, ceili(length / 0.9))
	var ny := maxi(4, ceili(height / 0.8))
	var noise := FastNoiseLite.new()
	noise.seed = s.rng.randi() % 10000
	noise.frequency = 0.16
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 3
	var thin := cap_depth < 2.0
	var cap_rows := 2 if thin else 4
	var rows := ny + cap_rows + (1 if thin else 0)
	var grid: Array[Array] = []
	var tints: Array[Array] = []
	for iy in rows + 1:
		var row: Array[Vector3] = []
		var line: Array[Color] = []
		for ix in nx + 1:
			var x := length * ix / nx
			var v := minf(float(iy) / ny, 1.0)
			var y := v * height
			var end := minf(minf(x, length - x) / 2.5, 1.0)
			# Ledges: the rock steps back in shelves, never forward past the line it stands on.
			var rough := noise.get_noise_2d(x + a.x + a.z, y * 1.7 + a.x) * 0.5 + 0.5
			var shelf := floorf(v * 4.0 + rough * 1.2) / 5.0
			var back := lerpf(v * v, shelf, 0.45) * depth + (1.0 - rough) * minf(depth, 1.6) * (0.35 if iy == 0 else 0.9)
			var crown := (noise.get_noise_2d(x * 0.9 + 70.0, a.z) * 0.22 + 0.02) * height * minf(v * 1.4, 1.0) * v * (0.25 + 0.75 * end)
			# Behind the scanned faces, which stand on the line itself.
			back += 1.5 if height >= 7.0 else 0.9 if height >= 3.0 else 0.0
			var p := a + along * x - toward * back + Vector3(0, y + crown, 0)
			var tint := color.lerp(top_color, 0.35 * v * rough)
			if iy > ny:
				var k := minf(float(iy - ny) / cap_rows, 1.0)
				p -= toward * cap_depth * k * (0.8 + 0.4 * rough)
				p.y += k * cap_depth * 0.16 * rough * end - (1.0 - end) * height * 0.4 * k
				tint = top_color
				if iy > ny + cap_rows:
					p.y = a.y
					tint = color
			row.append(p)
			line.append(Color(tint, 2.0 + Sculpt.Stuff.LAND))
		grid.append(row)
		tints.append(line)
	land_grid(s, grid, tints)
	# Close both ends, so a cliff seen from the side is a hill and not a sheet of paper.
	for ix: int in [0, nx]:
		var last: Vector3 = grid[rows][ix]
		var base := Vector3(last.x, a.y, last.z)
		for iy in rows:
			var c := Color(color.lerp(top_color, 0.3), 2.0 + Sculpt.Stuff.LAND)
			s.tri(base, grid[iy][ix], grid[iy + 1][ix], c)
			s.tri(base, grid[iy + 1][ix], grid[iy][ix], c)
	if height >= 3.0:
		# A rock stands over each cut end.
		for side: float in [0.0, 1.0]:
			var end_at := a + along * length * side - toward * (1.9 + minf(cap_depth, 3.0) * 0.4)
			var lump := (Sculpt.parts(&"boulders")[0] as Mesh).get_aabb().size
			var set_to := Basis(Vector3.UP, atan2(toward.x, toward.z)) * Basis.from_scale(Vector3(3.0, height * 1.02, 3.0 + minf(cap_depth, 3.0)) / lump)
			s.place(&"boulders", 0, Transform3D(set_to, end_at), Color(color, 0.85))
		_rock_faces(s, a, along, length, height, toward, color)


## Scanned rock faces standing side by side along a cliff, with fallen boulders at their feet.
static func _rock_faces(s: Sculpt, a: Vector3, along: Vector3, length: float, height: float, toward: Vector3, color: Color) -> void:
	var x := 0.0
	var tall_one := height >= 7.0
	# The scans' real sizes (wide, high, deep); their fronts look along +z.
	var real := Vector3(10.21, 10.52, 5.25) if tall_one else Vector3(8.28, 4.96, 4.39)
	while x < length - 1.0:
		var wide := minf(s.rng.randf_range(7.0, 10.0) if tall_one else s.rng.randf_range(4.5, 7.0), length - x)
		var tall := height * s.rng.randf_range(0.85, 1.1)
		var deep := 3.4 if tall_one else 2.6
		var b := Basis(Vector3.UP.cross(toward), Vector3.UP, toward) * Basis.from_euler(Vector3(0, s.rng.randf_range(-0.16, 0.16), 0)) * Basis.from_scale(Vector3(wide * 1.3, tall, deep) / real)
		s.place(&"cliff_tall" if tall_one else &"cliff_ledge", 0, Transform3D(b, a + along * (x + wide * 0.5) - toward * (deep * 0.5 + 0.15) - Vector3(0, tall * 0.04, 0)), Color(color, 0.88))
		x += wide * 0.9
	if tall_one:
		for i in int(length / 3.2):
			var k := s.rng.randf_range(0.4, 1.3)
			boulder(s, a + along * s.rng.randf_range(0.5, length - 0.5) - toward * k * 0.35, Vector3(k * 1.4, k, k * 1.1), s.rng.randf() * 360.0, color)


## Skins a grid of land points (rows from the bottom up) with soft normals and a colour per point.
static func land_grid(s: Sculpt, grid: Array[Array], tints: Array[Array]) -> void:
	var rows := grid.size()
	var wide := grid[0].size()
	var ways: Array[Array] = []
	for iy in rows:
		var line: Array[Vector3] = []
		for ix in wide:
			var across: Vector3 = grid[iy][mini(ix + 1, wide - 1)] - grid[iy][maxi(ix - 1, 0)]
			var along: Vector3 = grid[mini(iy + 1, rows - 1)][ix] - grid[maxi(iy - 1, 0)][ix]
			line.append(across.cross(along).normalized())
		ways.append(line)
	for iy in rows - 1:
		for ix in wide - 1:
			s.smooth_tri([grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1]], [ways[iy][ix], ways[iy][ix + 1], ways[iy + 1][ix + 1]], [tints[iy][ix], tints[iy][ix + 1], tints[iy + 1][ix + 1]])
			s.smooth_tri([grid[iy][ix], grid[iy + 1][ix + 1], grid[iy + 1][ix]], [ways[iy][ix], ways[iy + 1][ix + 1], ways[iy + 1][ix]], [tints[iy][ix], tints[iy + 1][ix + 1], tints[iy + 1][ix]])


## Scanned flagstones filling a rectangle. `keep(x, z)` can leave gaps.
static func flagstones(s: Sculpt, area: Rect2, height: float, color: Color, keep: Callable = Callable(), kind: Sculpt.Stuff = Sculpt.Stuff.FLAGS, ragged: float = 0.0) -> void:
	s.sheet(area, height, kind, color, keep, ragged, 0.5 if ragged > 0.0 or keep.is_valid() else 1.0)


## A worn cobbled street. It breaks up into loose stones along its edges.
static func cobbles(s: Sculpt, area: Rect2, height: float, color: Color, keep: Callable = Callable()) -> void:
	s.sheet(area, height, Sculpt.Stuff.COBBLES, color, keep, 1.1, 0.5)


static func stalactite(s: Sculpt, at: Vector3, length: float, r: float, color: Color) -> void:
	s.lathe([Vector2(0.0, -length), Vector2(r * 0.45, -length * 0.5), Vector2(r, 0)], at, color, 5)


# ------------------------------------------------------------ light

static func flame(s: Sculpt, at: Vector3, size: float, outer: Color = FIRE, _core: Color = FIRE_CORE) -> void:
	s.fire(at, size, outer, 1.0 if size < 0.25 else 0.0)


## An iron fire bowl on three legs.
static func brazier(s: Sculpt, at: Vector3, height: float = 1.2, outer: Color = FIRE, core: Color = FIRE_CORE) -> void:
	s.begin(at)
	for i in 3:
		var a := TAU * i / 3.0
		s.tube([Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), Vector3(cos(a) * 0.18, height * 0.5, sin(a) * 0.18), Vector3(cos(a) * 0.4, height, sin(a) * 0.4)], 0.045, 0.045, IRON, 4)
	s.lathe([Vector2(0.12, 0), Vector2(0.42, 0.16), Vector2(0.5, 0.34), Vector2(0.44, 0.34), Vector2(0.3, 0.22)], Vector3(0, height - 0.15, 0), IRON, 8)
	_coals(s, Vector3(0, height + 0.06, 0), 0.34, outer)
	flame(s, Vector3(0, height + 0.08, 0), 0.95, outer, core)
	s.end()


## A bed of glowing coals.
static func _coals(s: Sculpt, at: Vector3, r: float, glow: Color) -> void:
	for i in 14:
		var a := TAU * i * 0.382
		var d := r * sqrt(i / 14.0)
		s.layer = Sculpt.Layer.GLOW if i % 3 == 0 else Sculpt.Layer.SOLID
		var c := glow.darkened(0.55) if i % 3 == 0 else Color(0.07, 0.06, 0.06)
		s.ball(Vector3(0.07, 0.05, 0.07), at + Vector3(cos(a) * d, (r - d) * 0.2, sin(a) * d), c, 0.2, 0)
	s.layer = Sculpt.Layer.SOLID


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


static func candles(s: Sculpt, at: Vector3, count: int = 4, color: Color = Color(1.0, 0.68, 0.32)) -> void:
	for i in count:
		var a := TAU * i / count + s.rng.randf()
		var p := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf_range(0.08, 0.28)
		var h := s.rng.randf_range(0.12, 0.35)
		s.cyl(0.05, 0.045, h, p, WAX, 7)
		flame(s, p + Vector3(0, h - 0.01, 0), 0.15, color, color.lightened(0.4))


static func campfire(s: Sculpt, at: Vector3) -> void:
	s.begin(at)
	s.place(&"fire_pit", 0, Transform3D(Basis.from_scale(Vector3(1.45, 1.1, 1.45)), Vector3.ZERO))
	_coals(s, Vector3(0, 0.12, 0), 0.5, FIRE)
	for i in 5:
		var a := TAU * i / 5.0
		s.tube([Vector3(cos(a) * 0.6, 0.08, sin(a) * 0.6), Vector3(cos(a + 0.3) * 0.05, 0.6, sin(a + 0.3) * 0.05)], 0.09, 0.07, DARK_WOOD, 5)
	flame(s, Vector3(0, 0.15, 0), 1.25)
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


static func barrel(s: Sculpt, at: Vector3, size: float = 1.0, lying: float = -1.0, color: Color = Color(1, 1, 1, 0)) -> void:
	var k := size * 1.22
	var turn := lying if lying >= 0.0 else s.rng.randf() * 360.0
	var b := Basis(Vector3.UP, deg_to_rad(turn))
	if lying >= 0.0:
		b = b * Basis(Vector3.RIGHT, PI * 0.5)
		s.place(&"barrel", 0, Transform3D(b.scaled(Vector3.ONE * k), at + b * Vector3(0, -0.43, 0) * k + Vector3(0, 0.36 * k, 0)), color)
	else:
		s.place(&"barrel", 0, Transform3D(b.scaled(Vector3.ONE * k), at), color)


## A sailor's wooden chest, or a banded treasure chest with `rich`.
static func chest(s: Sculpt, at: Vector3, turn: float, size: float = 1.0, rich: bool = false) -> void:
	s.place(&"treasure_chest" if rich else &"chest_wood", 0, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * size * (1.0 if rich else 1.3)), at))


## Fallen wood from the scan library: &"log", &"stump", &"roots" or &"driftwood".
static func deadwood(s: Sculpt, kind: StringName, at: Vector3, turn: float, size: float = 1.0) -> void:
	s.place(kind, 0, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * size), at - Vector3(0, 0.05 * size, 0)))


## A weathered figure of stone, `height` metres tall.
static func statue(s: Sculpt, at: Vector3, turn: float, height: float, color: Color = STONE) -> void:
	var box := (Sculpt.parts(&"statue")[0] as Mesh).get_aabb()
	var k := height / box.size.y
	s.place(&"statue", 0, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * k), at - Vector3(0, box.position.y * k, 0)), Color(color, 0.7))


static func bucket(s: Sculpt, at: Vector3, size: float = 1.0) -> void:
	s.place(&"bucket", 0, Transform3D(Basis(Vector3.UP, s.rng.randf() * TAU).scaled(Vector3.ONE * size * 1.1), at))


static func sack(s: Sculpt, at: Vector3, size: float = 1.0, color: Color = CLOTH) -> void:
	s.begin(at, s.rng.randf() * 360.0, size)
	s.ball(Vector3(0.36, 0.34, 0.3), Vector3(0, 0.3, 0), color, 0.08, 1)
	s.lathe([Vector2(0.14, 0), Vector2(0.08, 0.1), Vector2(0.17, 0.24)], Vector3(0, 0.56, 0), color, 6)
	s.cyl(0.095, 0.095, 0.05, Vector3(0, 0.64, 0), ROPE, 6)
	s.end()


## A wicker basket heaped with something (fish, apples, runestones).
static func basket(s: Sculpt, at: Vector3, fill: Color, size: float = 1.0) -> void:
	s.begin(at, 0.0, size)
	s.place(&"basket", 0, Transform3D(Basis.from_scale(Vector3(1.9, 2.2, 1.9)), Vector3.ZERO))
	for i in 12:
		var a := s.rng.randf() * TAU
		var d := s.rng.randf_range(0.0, 0.24)
		s.ball(Vector3.ONE * 0.1, Vector3(cos(a) * d, 0.2 + (0.24 - d) * 0.4, sin(a) * d), s.vary(fill, 0.2), 0.0, 1)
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
	var c := HAY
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
		var c := Color(a if (i / 3) % 2 == 0 else b, WOOD.a)
		var p0 := at + basis * Vector3(cos(a0) * r, sin(a0) * r, 0)
		var p1 := at + basis * Vector3(cos(a1) * r, sin(a1) * r, 0)
		var q0 := at + basis * Vector3(cos(a0) * r * 0.9, sin(a0) * r * 0.9, 0.06)
		var q1 := at + basis * Vector3(cos(a1) * r * 0.9, sin(a1) * r * 0.9, 0.06)
		s.tri(at + basis * Vector3(0, 0, 0.1), q0, q1, s.vary(c, 0.05))
		s.quad(q0, p0, p1, q1, IRON)
		s.tri(at, p1, p0, DARK_WOOD)
	s.lathe([Vector2(r * 0.26, 0), Vector2(r * 0.2, 0.1), Vector2(0.0, 0.18)], at + basis * Vector3(0, 0, 0.08), IRON.lightened(0.15), 8, Vector3(90, 0, 0) + turn)


static func sword(s: Sculpt, at: Vector3, length: float, turn: Vector3) -> void:
	s.place(&"sword", 0, Transform3D(Basis.from_euler(turn * (PI / 180.0)).scaled(Vector3.ONE * length / 1.49), at))


static func spear(s: Sculpt, at: Vector3, length: float, turn: Vector3) -> void:
	var b := Basis.from_euler(turn * (PI / 180.0))
	s.cyl(0.035, 0.03, length, at, PALE_WOOD, 5, turn)
	s.lathe([Vector2(0.02, 0), Vector2(0.075, 0.12), Vector2(0.0, 0.42)], at + b * Vector3(0, length, 0), IRON.lightened(0.25), 4, turn)


static func axe(s: Sculpt, at: Vector3, length: float, turn: Vector3) -> void:
	s.place(&"axe", 0, Transform3D(Basis.from_euler(turn * (PI / 180.0)).scaled(Vector3.ONE * length / 0.63), at))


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
	s.cyl(0.85, 0.85, 0.25, Vector3(0, 1.25, -0.05), HAY, 14, Vector3(83, 0, 0))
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
		var c := Color(cloth if i % 2 == 0 else trim, CLOTH.a)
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
				var c := Color(s.vary(color, 0.1), 2.0 + Sculpt.Stuff.LAND) if turf else s.vary(color, 0.1)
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
				s.quad(e1 + down, e0 + down, r0 + Vector3(0, -0.24, 0), r1 + Vector3(0, -0.24, 0), DARK_WOOD)
			else:
				s.quad(e0 + down, e1 + down, r1 + Vector3(0, -0.24, 0), r0 + Vector3(0, -0.24, 0), DARK_WOOD)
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
	s.quad(Vector3(-0.75, 0.05, hz - 0.02), Vector3(0.75, 0.05, hz - 0.02), Vector3(0.75, 2.2, hz - 0.02), Vector3(-0.75, 2.2, hz - 0.02), Color(0.3, 0.13, 0.04))
	RuneShapes.row(s, s.rng.randi_range(0, 11), 5, Vector3(0, 2.27, hz + 0.33), 0.18, 0.32, LANTERN)
	# Two small windows.
	for x: float in [-hx * 0.62, hx * 0.62]:
		s.quad(Vector3(x - 0.3, 1.25, hz + 0.06), Vector3(x + 0.3, 1.25, hz + 0.06), Vector3(x + 0.3, 1.8, hz + 0.06), Vector3(x - 0.3, 1.8, hz + 0.06), Color(0.8, 0.44, 0.16))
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


static func urn(s: Sculpt, at: Vector3, size: float = 1.0, color: Color = CLAY) -> void:
	s.lathe([Vector2(0.14 * size, 0), Vector2(0.3 * size, 0.25 * size), Vector2(0.3 * size, 0.45 * size), Vector2(0.13 * size, 0.68 * size), Vector2(0.18 * size, 0.78 * size), Vector2(0.12 * size, 0.78 * size)], at, Color(color, 2.0 + Sculpt.Stuff.BONE), 9)


## A dragon's hoard in small: heaped coins with cups, a chest and weapons sunk into it.
static func hoard(s: Sculpt, at: Vector3, size: Vector3, coins: int = 700) -> void:
	s.ball(size * Vector3(1, 0.86, 1), at, GOLD.darkened(0.35), 0.08, 2)
	for i in coins:
		var a := s.rng.randf() * TAU
		var d := sqrt(s.rng.randf()) * 1.18
		var y := size.y * 0.9 * sqrt(maxf(1.0 - d * d, 0.0))
		var p := at + Vector3(cos(a) * d * size.x, y + 0.01, sin(a) * d * size.z)
		var lean := 25.0 if d < 1.0 else 6.0
		s.coin(Transform3D(Basis.from_euler(Vector3(deg_to_rad(s.rng.randf_range(-lean, lean)), a, deg_to_rad(s.rng.randf_range(-lean, lean)))).scaled(Vector3.ONE * s.rng.randf_range(0.85, 1.3)), p))
	s.place(&"vase", 0, Transform3D(Basis.from_euler(Vector3(0.3, 1.0, 0.2)).scaled(Vector3.ONE * 1.3), at + Vector3(size.x * 0.55, size.y * 0.45, size.z * 0.4)))
	s.place(&"vase", 0, Transform3D(Basis.from_euler(Vector3(1.3, 2.0, 0.2)).scaled(Vector3.ONE * 1.1), at + Vector3(-size.x * 0.7, size.y * 0.4, size.z * 0.6)))
	s.place(&"candlestick", 0, Transform3D(Basis.from_euler(Vector3(0.1, 0.5, 0.15)).scaled(Vector3.ONE * 1.2), at + Vector3(-size.x * 0.3, size.y * 0.75, 0)))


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

## A tuft of grass, blade by blade. It is lit as if it faced up, so it blends with the ground.
static func grass_tuft(s: Sculpt, at: Vector3, height: float, color: Color, blades: int = 9) -> void:
	s.sway(0.7, at.y, height)
	for i in blades:
		var out := Vector3(s.rng.randfn(), 0, s.rng.randfn())
		var h := height * s.rng.randf_range(0.6, 1.15)
		s.blade(at + out * height * 0.18 - Vector3(0, 0.02, 0), h, s.rng.randf_range(0.014, 0.026), out.normalized() * h * s.rng.randf_range(0.2, 0.7), color)
	s.sway(0.0)


## Bulrushes: long arching leaves, thin stems and brown velvet heads.
static func reeds(s: Sculpt, at: Vector3, height: float, count: int, spread: float = 0.5, color: Color = Color(0.45, 0.47, 0.25)) -> void:
	var was := s.layer
	var green := Color(color.r * 0.72, color.g * 0.78, color.b * 0.7)
	for i in count * 3:
		var a := s.rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf() * spread
		var h := height * s.rng.randf_range(0.5, 1.05)
		var lean := Vector3(s.rng.randfn(), 0, s.rng.randfn()) * h * 0.16
		s.sway(0.6, p.y, h)
		if i % 6 > 0:
			s.blade(p, h, s.rng.randf_range(0.025, 0.045), lean, green.lerp(Color(0.46, 0.37, 0.2), s.rng.randf() * 0.5), 3)
			continue
		s.layer = Sculpt.Layer.SWAY
		var tip := p + lean * 0.4 + Vector3(0, h, 0)
		s.tube([p, p + lean * 0.12 + Vector3(0, h * 0.5, 0), tip], 0.011, 0.007, green, 4)
		s.tube([tip, tip + Vector3(0, 0.02, 0), tip + Vector3(0, 0.2, 0), tip + Vector3(0, 0.22, 0)], 0.026, 0.024, Color(0.2, 0.11, 0.06), 7)
		s.layer = was
	s.sway(0.0)
	s.layer = was


static func bush(s: Sculpt, at: Vector3, r: float, color: Color) -> void:
	s.sway(0.15, at.y, r)
	for i in 3:
		var a := TAU * i / 3.0 + s.rng.randf()
		leaves(s, at + Vector3(cos(a) * r * 0.4, r * 0.5, sin(a) * r * 0.4), r * s.rng.randf_range(0.75, 1.0), color, at)
	s.sway(0.0)


## A ball of leaf cards round `center`. `heart` is the middle of the whole plant: leaves face away from it.
static func leaves(s: Sculpt, center: Vector3, r: float, color: Color, heart: Vector3, cards: int = 7) -> void:
	for i in cards:
		var up := Vector3(s.rng.randf_range(-0.7, 0.7), 1.0, s.rng.randf_range(-0.7, 0.7)).normalized()
		var side := up.cross(Vector3.FORWARD.rotated(Vector3.UP, PI * i / cards + s.rng.randf_range(-0.3, 0.3))).normalized()
		var off := Vector3(s.rng.randf_range(-0.3, 0.3), s.rng.randf_range(-0.2, 0.2), s.rng.randf_range(-0.3, 0.3)) * r
		var way := (center + off - heart).normalized() + Vector3(0, 0.6, 0)
		s.card(Sculpt.Leaf.CLUMP, center + off - up * r * 1.05, up * r * 2.1, side * r * 1.05, s.vary(color, 0.1), way)


static func heather(s: Sculpt, at: Vector3, size: float, color: Color = Color(0.42, 0.3, 0.36)) -> void:
	s.sway(0.2, at.y, size)
	for i in 3:
		var a := PI * i / 3.0 + s.rng.randf_range(-0.3, 0.3)
		s.card(Sculpt.Leaf.HEATHER, at - Vector3(0, 0.05, 0), Vector3(0, size, 0), Vector3(cos(a), 0, sin(a)) * size * 0.55, color, Vector3.UP)
	s.sway(0.0)


static func fern(s: Sculpt, at: Vector3, size: float, color: Color = Color(1, 1, 1, 0)) -> void:
	s.place(&"fern", s.rng.randi_range(0, 3), Transform3D(Basis(Vector3.UP, s.rng.randf() * TAU).scaled(Vector3.ONE * size), at), color)


## A fir: a bark trunk with rings of scanned branches, long and drooping below, short and raised on top.
static func pine(s: Sculpt, at: Vector3, height: float, color: Color = Color(0.2, 0.32, 0.22)) -> void:
	var trunk := Color(DARK_WOOD, 2.0 + Sculpt.Stuff.BARK)
	s.tube([at - Vector3(0, 0.2, 0), at + Vector3(0, height * 0.5, 0), at + Vector3(0, height * 0.98, 0)], height * 0.028, height * 0.004, trunk, 7)
	var rings := clampi(int(height * 1.7), 9, 20)
	s.sway(0.16, at.y, height)
	for i in rings:
		var t := (i + s.rng.randf_range(-0.2, 0.2)) / rings
		var y := height * lerpf(0.1, 0.97, t)
		var long := height * lerpf(0.3, 0.05, pow(t, 0.85)) * s.rng.randf_range(0.85, 1.1)
		var n := 7 if t < 0.75 else 5
		var turn := s.rng.randf() * TAU
		for k in n:
			var a := turn + TAU * k / n + s.rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), lerpf(-0.12, 0.75, t * t), sin(a)).normalized()
			var side := out.cross(Vector3.UP).normalized().rotated(out, s.rng.randf_range(-0.65, 0.65))
			s.card(Sculpt.Leaf.FIR, at + Vector3(0, y, 0), out * long * s.rng.randf_range(0.8, 1.1), side * long * 0.5, color.lightened(t * 0.12), out + Vector3(0, 0.7, 0), long * 0.16)
	s.card(Sculpt.Leaf.FIR, at + Vector3(0, height * 0.9, 0), Vector3(0, height * 0.12, 0), Vector3(height * 0.04, 0, 0), color.lightened(0.12), Vector3.UP)
	s.sway(0.0)


static func birch(s: Sculpt, at: Vector3, height: float, leaf: Color = Color(0.72, 0.6, 0.25)) -> void:
	var lean := Vector3(s.rng.randf_range(-0.12, 0.12), 0, s.rng.randf_range(-0.12, 0.12)) * height
	var trunk := Color(0.82, 0.8, 0.74, 2.0 + Sculpt.Stuff.BARK)
	s.tube([at, at + lean * 0.3 + Vector3(0, height * 0.4, 0), at + lean + Vector3(0, height * 0.85, 0)], height * 0.03, height * 0.012, trunk, 6)
	for i in 5:
		s.box(Vector3(height * 0.055, 0.05, height * 0.055), at + lean * (i * 0.05) + Vector3(0, height * (0.08 + i * 0.075), 0), Color(0.2, 0.18, 0.17), Vector3(0, i * 40.0, 0))
	s.sway(0.3, at.y + height * 0.4, height * 0.5)
	for i in 9:
		var a := TAU * i / 4.5 + s.rng.randf()
		var y := height * s.rng.randf_range(0.55, 0.95)
		var d := height * 0.16 * (1.2 - y / height)  * 1.8
		var tip := at + lean * 0.8 + Vector3(cos(a) * d, y, sin(a) * d)
		s.tube([at + lean * (y / height) * 0.8 + Vector3(0, y * 0.82, 0), tip], height * 0.008, height * 0.002, trunk, 4)
		leaves(s, tip, height * s.rng.randf_range(0.12, 0.17), leaf, at + lean * 0.8 + Vector3(0, height * 0.6, 0), 6)
	s.sway(0.0)


## A bare twisted tree. `leaf` alpha above 0 adds sparse leaf clumps.
static func gnarled_tree(s: Sculpt, at: Vector3, height: float, bark: Color = DARK_WOOD, leaf: Color = Color(0, 0, 0, 0), spread: float = 1.0) -> void:
	bark = Color(bark, 2.0 + Sculpt.Stuff.BARK)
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
			s.sway(0.3, at.y + height * 0.4, height * 0.5)
			leaves(s, tip, height * 0.15, leaf, fork, 6)
			leaves(s, twig, height * 0.12, leaf, fork, 6)
			s.sway(0.0)


static func mushroom(s: Sculpt, at: Vector3, size: float, cap: Color, glow: Color = Color(0, 0, 0, 0)) -> void:
	var lean := Vector3(s.rng.randfn(), 0, s.rng.randfn()) * 0.03 * size
	var top := at + lean + Vector3(0, 0.3 * size, 0)
	s.tube([at, at + lean * 0.3 + Vector3(0, 0.14 * size, 0), top], 0.055 * size, 0.035 * size, Color(0.62, 0.56, 0.46, WAX.a), 10)
	var skin := Color(cap.lerp(Color(0.3, 0.2, 0.14), 0.45), WAX.a)
	# Gills underneath, then a dome with a rolled rim.
	s.lathe([Vector2(0.03 * size, 0.05 * size), Vector2(0.2 * size, 0.0)], top, Color(0.42, 0.35, 0.27, WAX.a), 18)
	s.lathe([Vector2(0.2 * size, 0.0), Vector2(0.235 * size, 0.012 * size), Vector2(0.225 * size, 0.05 * size), Vector2(0.17 * size, 0.1 * size), Vector2(0.09 * size, 0.135 * size), Vector2(0.0, 0.147 * size)], top, skin, 18, Vector3(s.rng.randf_range(-9, 9), 0, s.rng.randf_range(-9, 9)))
	if glow.a > 0.0:
		var was := s.layer
		s.layer = Sculpt.Layer.GLOW
		for i in 5:
			var a := TAU * i / 5.0
			s.ball(Vector3.ONE * 0.012 * size, top + Vector3(cos(a) * 0.14 * size, 0.118 * size, sin(a) * 0.14 * size), glow, 0.0, 1)
		s.layer = was


static func lily_pads(s: Sculpt, at: Vector3, count: int, spread: float) -> void:
	for i in count:
		var a := s.rng.randf() * TAU
		var p := at + Vector3(cos(a), 0, sin(a)) * s.rng.randf() * spread
		var r := s.rng.randf_range(0.18, 0.4)
		s.cyl(r, r * 0.96, 0.02, p, s.vary(Color(0.27, 0.4, 0.2, WAX.a), 0.15), 8)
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
