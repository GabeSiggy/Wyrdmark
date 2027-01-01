class_name Sculpt
extends RefCounted
## Builds the scenery of one area: shapes made in code that wear photo scans, scanned props, scanned
## walls and fire. Everything of one material in a Sculpt becomes one mesh, so a whole street of
## props costs the graphics card a handful of draw calls (environment-art spec E2, E20).
##
## How to use it: make a Sculpt, add shapes (box, cyl, ball...), then commit() it to a parent.
## begin(position, turn) moves the "pen" so a prop can be built around its own centre; end() goes back.
## Shapes go into the current layer: SOLID (stone, wood), SWAY (cloth), GLOW (lit) or LEAF (cards).
##
## Materials: a colour's alpha can name its material, so Props.WOOD.darkened(0.2) is still wood.
## Alpha 1 means "whatever `stuff` says", which is stone unless changed. See Stuff.

enum Layer { SOLID, SWAY, GLOW, LEAF }
## What something is made of. Each has a file in data/scenery/stuff/. As a colour's alpha: 2 + number.
enum Stuff { STONE, ROCK, LAND, FLAGS, TILES, COBBLES, WOOD, PLANKS, BARK, IRON, BRONZE, GOLD, ROPE, CLOTH, BONE, SAND, HAY, WAX, SHINGLES, PEBBLES, PEAT }
const STUFF_FILES: Array[String] = ["stone", "rock", "", "flags", "tiles", "cobbles", "wood", "planks", "bark", "iron", "bronze", "gold", "rope", "cloth", "bone", "sand", "hay", "wax", "shingles", "pebbles", "peat"]
## Pictures in assets/scans/leaves/color.png: 4 across, one kind per row (the last row is mixed).
enum Leaf { FIR, CLUMP, GRASS, HEATHER, SPIKE, NETTLE }

class Buffer:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	## Where a point is on its face in metres, and how big the face is. The size's x tells the shader
	## what to do: above 0 = a flat face with rounded edges, below 0 = laid on but no edges,
	## 0 = cover it from three sides (then the first number is 1 + how much of a ragged sheet is left).
	var spots := PackedVector2Array()
	var sizes := PackedVector2Array()

	func take(from: Buffer, first: int, last: int) -> void:
		points.append_array(from.points.slice(first, last))
		normals.append_array(from.normals.slice(first, last))
		colors.append_array(from.colors.slice(first, last))
		spots.append_array(from.spots.slice(first, last))
		sizes.append_array(from.sizes.slice(first, last))

const SHADERS: Array[String] = ["res://assets/scenery/solid.gdshader", "res://assets/scenery/sway.gdshader", "res://assets/scenery/glow.gdshader", "res://assets/scenery/leaf.gdshader"]
const LAND := preload("res://assets/scenery/land.gdshader")
const WALL := preload("res://assets/scenery/wall.gdshader")
const MODEL := preload("res://assets/scenery/model.gdshader")
const FIRE := preload("res://assets/scenery/fire.gdshader")
const GRAIN := "res://assets/scenery/grain.png"
const SCANS := "res://assets/scans/"
## A Sculpt with more triangles than this is cut into blocks this many metres wide, in runs of this many points.
const BLOCK_TRIANGLES := 6000
const BLOCK_SIZE := 22.0
const BLOCK_RUN := 96
## The camera looks over walls lower than this, in metres.
const BLIND_HEIGHT := 3.5
## Things made of many small parts have a plainer twin that takes over this far from the camera, in metres.
const PLAIN_FROM := 26.0
const PANEL_STEP_PLAIN := 0.3
## The visual layer of things that move in the wind. Only the sun gives them shadows: a lamp redraws all its
## shadows whenever something in its light moves, and otherwise draws them once (environment-art E26).
const MOVING := 2
const LAID := Vector2(-1.0, 0.0)
## Scanned walls are built from pieces this long, with a point every so many metres.
const PANEL_LENGTH := 6.0
const PANEL_STEP := 0.1

## Where the pen is: every shape is placed relative to this.
var pen := Transform3D.IDENTITY
var layer: Layer = Layer.SOLID
## The material of colours that don't name one.
var stuff: Stuff = Stuff.STONE
## Each face's colour varies by this much, so flat areas don't look like plastic.
var jitter: float = 0.07
## Faces near this height get darker: dirt and soft shadow where things meet the floor.
var floor_y: float = 0.0
var floor_dark: float = 0.22
var floor_fade: float = 0.6
## SWAY and LEAF: a point moves more the further it is from `sway_base`, up to `sway_amount` at `sway_reach`.
var sway_amount: float = 0.0
var sway_base: float = 0.0
var sway_reach: float = 1.0
## Whether four-sided faces get rounded, worn edges. Off for rounded things built of many faces.
var worn_edges: bool = true
var rng := RandomNumberGenerator.new()
## A second dice, so a new look never moves where props stand.
var _dice := RandomNumberGenerator.new()
## Slides the picture along, so two planks side by side never look the same.
var _shift: float = 0.0
## Parallel transport for close-up bent wire and guards.
var continuous_tubes := false
## SOLID shapes by Stuff, then the other layers.
var _solids: Dictionary[int, Buffer] = {}
var _buffers: Array[Buffer] = [null, Buffer.new(), Buffer.new(), Buffer.new()]
var _stack: Array[Transform3D] = []
## Waiting for commit(): [set, part, Transform3D, colour with dye strength in alpha].
var _models: Array[Array] = []
## [Transform3D, width, height, place x, place y, material key, colour].
var _panels: Array[Array] = []
## [Transform3D, Color, slim].
var _fires: Array[Array] = []
var _coins: Array[Transform3D] = []
## What casts the shadow of each still mesh: its points without those of the glow layer.
var _shades: Dictionary[ArrayMesh, PackedVector3Array] = {}
## Walls that hide what is behind them, as triangles.
var _blind_points := PackedVector3Array()
var _blind_order := PackedInt32Array()


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value
	_dice.seed = seed_value + 9000


func begin(at: Vector3, turn_degrees: float = 0.0, size: float = 1.0, tilt_degrees: Vector2 = Vector2.ZERO) -> Sculpt:
	_stack.append(pen)
	var b := Basis(Vector3.UP, deg_to_rad(turn_degrees))
	if tilt_degrees != Vector2.ZERO:
		b = b * Basis(Vector3.RIGHT, deg_to_rad(tilt_degrees.x)) * Basis(Vector3.BACK, deg_to_rad(tilt_degrees.y))
	pen = pen * Transform3D(b.scaled(Vector3.ONE * size), at)
	return self


func end() -> void:
	pen = _stack.pop_back()


## Wind for the shapes that follow. A negative reach means the shape hangs down from `base`.
func sway(amount: float, base: float = 0.0, reach: float = 1.0) -> void:
	sway_amount = amount
	sway_base = base
	sway_reach = reach


func vary(c: Color, amount: float = -1.0) -> Color:
	var j := jitter if amount < 0.0 else amount
	var k := 1.0 + rng.randf_range(-j, j)
	return Color(c.r * k, c.g * k, c.b * k, c.a)


# ------------------------------------------------------------ faces

## Opt-in for Forge trees. Keep authored alpha and wind weights.
var crown_contrast := false

## Expand a baked tree into the current batch so mesh(), commit() and Forge agree.
func tree(model: ArrayMesh, at: Vector3, height: float, bark: Color, leaf: Color, spread: float = 1.0) -> void:
	var size := height / model.get_aabb().size.y
	var rotation := pen.basis * Basis(Vector3.UP, rng.randf()*TAU)
	var pose := Transform3D(rotation.scaled_local(Vector3(spread, 1, spread)*size), pen*at)
	var normal_basis := pose.basis.inverse().transposed()
	var previous := layer
	for surface in (2 if leaf.a > 0 else 1):
		layer = Layer.SOLID if surface == 0 else Layer.LEAF
		var buf := _bucket(Color(bark, 2.0+Stuff.BARK))
		var arrays := model.surface_get_arrays(surface)
		var points: PackedVector3Array = pose * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var wind: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for j in points.size():
			normals[j] = (normal_basis*normals[j]).normalized()
			colors[j] = Color(bark, 0.0) if surface == 0 else Color(leaf.lightened(.06*sin(float(j >> 2))), colors[j].a)
			if crown_contrast and surface == 1:
				var relative_height := (points[j].y - pose.origin.y) / height
				var tone := smoothstep(0.38, 0.96, relative_height)
				var tint := leaf.darkened(0.21).lerp(leaf.lightened(0.13), tone)
				colors[j] = Color(tint.lightened(0.04 * sin(float(j >> 2))), colors[j].a)
		for i in arrays[Mesh.ARRAY_INDEX]:
			buf.points.append(points[i])
			buf.normals.append(normals[i])
			buf.colors.append(colors[i])
			buf.spots.append(uv[i])
			buf.sizes.append(wind[i])
	layer = previous


## The buffer for a colour: its alpha may name a material (2 + Stuff).
func _bucket(color: Color) -> Buffer:
	if layer != Layer.SOLID:
		return _buffers[layer]
	var kind := int(stuff)
	if color.a >= 2.0 and is_equal_approx(color.a, roundf(color.a)):
		kind = int(roundf(color.a)) - 2
	if not _solids.has(kind):
		_solids[kind] = Buffer.new()
	return _solids[kind]


func _put(buf: Buffer, p: Vector3, n: Vector3, color: Color, y: float, spot: Vector2, size: Vector2) -> void:
	buf.points.push_back(p)
	buf.normals.push_back(n)
	buf.colors.push_back(_shade(color, p.y) if layer == Layer.SOLID else Color(color, _weight(y)))
	buf.spots.push_back(spot)
	buf.sizes.push_back(size)


## One triangle, corners counter-clockwise as seen from outside.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	blend_tri(a, b, c, color, color, color)


## A triangle with its own colour at each corner, so ground can fade softly from one to the next.
func blend_tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var pa := pen * a
	var pb := pen * b
	var pc := pen * c
	var n := (pb - pa).cross(pc - pa).normalized()
	var buf := _bucket(ca)
	_put(buf, pa, n, ca, a.y, Vector2.ZERO, Vector2.ZERO)
	_put(buf, pc, n, cc, c.y, Vector2.ZERO, Vector2.ZERO)
	_put(buf, pb, n, cb, b.y, Vector2.ZERO, Vector2.ZERO)


## A triangle of a rounded thing: its own normal at each corner (in the pen's space) and a place on
## the picture in metres. Without `spots` it is covered from three sides.
func smooth_tri(p: Array[Vector3], n: Array[Vector3], colors: Array[Color], spots: Array[Vector2] = []) -> void:
	var buf := _bucket(colors[0])
	for i: int in [0, 2, 1]:
		_put(buf, pen * p[i], (pen.basis * n[i]).normalized(), colors[i], p[i].y, spots[i] if not spots.is_empty() else Vector2.ZERO, LAID if not spots.is_empty() else Vector2.ZERO)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var pa := pen * a
	var pb := pen * b
	var pc := pen * c
	var pd := pen * d
	var n := (pc - pa).cross(pd - pb).normalized()
	var size := Vector2((pa.distance_to(pb) + pc.distance_to(pd)) * 0.5, (pa.distance_to(pd) + pb.distance_to(pc)) * 0.5)
	var kind := size if worn_edges else LAID
	var buf := _bucket(color)
	_put(buf, pa, n, color, a.y, Vector2.ZERO, kind)
	_put(buf, pc, n, color, c.y, size, kind)
	_put(buf, pb, n, color, b.y, Vector2(size.x, 0), kind)
	_put(buf, pa, n, color, a.y, Vector2.ZERO, kind)
	_put(buf, pd, n, color, d.y, Vector2(0, size.y), kind)
	_put(buf, pc, n, color, c.y, size, kind)


func _shade(c: Color, y: float) -> Color:
	var k := 1.0 - floor_dark * (1.0 - clampf((y - floor_y) / floor_fade, 0.0, 1.0))
	return Color(c.r * k, c.g * k, c.b * k, _shift)


func _weight(y: float) -> float:
	if sway_amount == 0.0:
		return 0.0
	return clampf((y - sway_base) / sway_reach, 0.0, 1.0) * sway_amount


# ------------------------------------------------------------ shapes

## A box around `center`. `top` shrinks the upper face (0.8 = 80% as wide), for tapered posts.
func box(size: Vector3, center: Vector3, color: Color, turn: Vector3 = Vector3.ZERO, top: Vector2 = Vector2.ONE) -> void:
	_shift = _dice.randf()
	var h := size * 0.5
	var b := Basis.from_euler(turn * (PI / 180.0)) if turn != Vector3.ZERO else Basis.IDENTITY
	var p: Array[Vector3] = [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z),
		Vector3(-h.x * top.x, h.y, -h.z * top.y), Vector3(h.x * top.x, h.y, -h.z * top.y),
		Vector3(h.x * top.x, h.y, h.z * top.y), Vector3(-h.x * top.x, h.y, h.z * top.y)]
	for i in 8:
		p[i] = b * p[i] + center
	var c := vary(color)
	quad(p[3], p[2], p[6], p[7], c)
	quad(p[1], p[0], p[4], p[5], c)
	quad(p[2], p[1], p[5], p[6], vary(c, 0.03))
	quad(p[0], p[3], p[7], p[4], vary(c, 0.03))
	quad(p[7], p[6], p[5], p[4], vary(c, 0.04))
	quad(p[0], p[1], p[2], p[3], c)


## An upright cylinder or cone standing on `base`.
func cyl(bottom: float, top: float, height: float, base: Vector3, color: Color, sides: int = 8, turn: Vector3 = Vector3.ZERO) -> void:
	lathe([Vector2(bottom, 0.0), Vector2(top, height)], base, color, sides, turn)


## A turned shape (barrel, urn, bowl): `profile` lists (radius, height) from bottom to top.
func lathe(profile: Array, base: Vector3, color: Color, sides: int = 8, turn: Vector3 = Vector3.ZERO) -> void:
	_shift = _dice.randf()
	var b := Basis.from_euler(turn * (PI / 180.0)) if turn != Vector3.ZERO else Basis.IDENTITY
	var widest := 0.0
	for p: Vector2 in profile:
		widest = maxf(widest, p.x)
	if layer == Layer.SOLID and widest * pen.basis.get_scale().x > 0.08:
		sides = clampi(sides * 2, 12, 28)
	# Each band's outward slope, shared with its neighbour where the bend between them is gentle.
	var slopes: Array[Vector2] = []
	for i in profile.size() - 1:
		var d: Vector2 = profile[i + 1] - profile[i]
		slopes.append(Vector2(d.y, -d.x).normalized())
	var c := vary(color, 0.05)
	var up := 0.0
	for i in profile.size() - 1:
		var lo: Vector2 = profile[i]
		var hi: Vector2 = profile[i + 1]
		var n0 := slopes[i]
		var n1 := slopes[i]
		if i > 0 and slopes[i - 1].dot(slopes[i]) > 0.7:
			n0 = (slopes[i - 1] + slopes[i]).normalized()
		if i < slopes.size() - 1 and slopes[i + 1].dot(slopes[i]) > 0.7:
			n1 = (slopes[i + 1] + slopes[i]).normalized()
		var length := lo.distance_to(hi)
		var round_by := maxf(lo.x, hi.x) * TAU
		for s in sides:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			var d0 := Vector3(cos(a0), 0, -sin(a0))
			var d1 := Vector3(cos(a1), 0, -sin(a1))
			var y := Vector3.UP
			var p: Array[Vector3] = [base + b * (d0 * lo.x + y * lo.y), base + b * (d1 * lo.x + y * lo.y), base + b * (d1 * hi.x + y * hi.y), base + b * (d0 * hi.x + y * hi.y)]
			var n: Array[Vector3] = [b * (d0 * n0.x + y * n0.y), b * (d1 * n0.x + y * n0.y), b * (d1 * n1.x + y * n1.y), b * (d0 * n1.x + y * n1.y)]
			var u0 := round_by * s / sides
			var u1 := round_by * (s + 1) / sides
			var w: Array[Vector2] = [Vector2(u0, -up), Vector2(u1, -up), Vector2(u1, -up - length), Vector2(u0, -up - length)]
			if lo.x > 0.001:
				smooth_tri([p[0], p[1], p[2]], [n[0], n[1], n[2]], [c, c, c], [w[0], w[1], w[2]])
			if hi.x > 0.001:
				smooth_tri([p[0], p[2], p[3]], [n[0], n[2], n[3]], [c, c, c], [w[0], w[2], w[3]])
		up += length
	var last: Vector2 = profile[profile.size() - 1]
	if last.x > 0.001:
		var m := base + b * Vector3(0, last.y, 0)
		for s in sides:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			tri(m, m + b * (Vector3(cos(a0), 0, -sin(a0)) * last.x), m + b * (Vector3(cos(a1), 0, -sin(a1)) * last.x), c)


static var _ico_cache: Dictionary = {}

## A ball made of triangles; detail 0 = 20 faces, 1 = 80, 2 = 320.
static func ico(detail: int) -> PackedVector3Array:
	if _ico_cache.has(detail):
		return _ico_cache[detail]
	var out := PackedVector3Array()
	if detail == 0:
		var t := (1.0 + sqrt(5.0)) / 2.0
		var v := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
		for i: int in [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
				3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]:
			out.push_back((v[i] as Vector3).normalized())
	else:
		var low := ico(detail - 1)
		for i in range(0, low.size(), 3):
			var a := low[i]
			var b := low[i + 1]
			var c := low[i + 2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			out.append_array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
	_ico_cache[detail] = out
	return out


## A lumpy ball: rocks, gold heaps, sacks. `rough` 0 is smooth, 0.4 is craggy.
func ball(radius: Vector3, center: Vector3, color: Color, rough: float = 0.0, detail: int = 1, turn: Vector3 = Vector3.ZERO) -> void:
	_shift = _dice.randf()
	var b := Basis.from_euler(turn * (PI / 180.0)) if turn != Vector3.ZERO else Basis.IDENTITY
	var big := maxf(radius.x, radius.y) * pen.basis.get_scale().x
	if layer == Layer.SOLID and big > 0.09:
		detail = clampi(detail + 1, 1, 2)
	var src := ico(detail)
	var k := Vector3(rng.randf_range(1.5, 3.0), rng.randf_range(1.5, 3.0), rng.randf_range(1.5, 3.0))
	var o := rng.randf() * 20.0
	var p: Array[Vector3] = []
	var n: Array[Vector3] = []
	p.resize(src.size())
	n.resize(src.size())
	for i in src.size():
		var d := src[i]
		var r := 1.0
		if rough > 0.0:
			r += rough * (sin(d.x * k.x * 2.0 + o) * sin(d.y * k.y * 2.0 + o * 1.7) * 0.7 + sin(d.z * k.z * 3.0 + d.x * 2.0 + o * 0.6) * 0.45)
		p[i] = center + b * (d * radius * r)
		n[i] = b * (d / radius).normalized()
	var c := vary(color)
	for i in range(0, p.size(), 3):
		if rough > 0.0:
			# Half the real slope of the face, half the round shape: lumpy but not faceted.
			var face := (p[i + 1] - p[i]).cross(p[i + 2] - p[i]).normalized() * 0.55
			smooth_tri([p[i], p[i + 1], p[i + 2]], [n[i] + face, n[i + 1] + face, n[i + 2] + face], [c, c, c])
		else:
			smooth_tri([p[i], p[i + 1], p[i + 2]], [n[i], n[i + 1], n[i + 2]], [c, c, c])


## A rope, root, horn or bent beam through `path`. `radii` runs from the first to the last point.
func tube(path: Array, from_radius: float, to_radius: float, color: Color, sides: int = 5) -> void:
	_shift = _dice.randf()
	var thick := maxf(from_radius, to_radius)
	if layer == Layer.SOLID and thick > 0.05:
		sides = clampi(sides * 2, 8, 14)
	# Thick bends get in-between points, so horns and roots curve instead of kinking.
	if layer == Layer.SOLID and thick > 0.05 and path.size() > 2:
		var fine: Array = [path[0]]
		for i in path.size() - 1:
			var before: Vector3 = path[maxi(i - 1, 0)]
			var after: Vector3 = path[mini(i + 2, path.size() - 1)]
			for k in range(1, 4):
				fine.append((path[i] as Vector3).cubic_interpolate(path[i + 1], before, after, k / 3.0))
		path = fine
	var rings: Array[Array] = []
	var ways: Array[Array] = []
	var reach: Array[float] = [0.0]
	var previous_side := Vector3.ZERO
	for i in path.size():
		var here: Vector3 = path[i]
		var ahead: Vector3 = path[mini(i + 1, path.size() - 1)]
		var behind: Vector3 = path[maxi(i - 1, 0)]
		var dir := (ahead - behind).normalized()
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		if continuous_tubes:
			var candidate := previous_side.slide(dir)
			if candidate.length_squared()>.0001:
				side = candidate.normalized()
			previous_side = side
		var up := side.cross(dir).normalized()
		var r := lerpf(from_radius, to_radius, float(i) / maxi(path.size() - 1, 1))
		var ring: Array[Vector3] = []
		var way: Array[Vector3] = []
		for s in sides:
			var a := TAU * s / sides
			var out := side * cos(a) + up * sin(a)
			ring.append(here + out * r)
			way.append(out)
		rings.append(ring)
		ways.append(way)
		if i > 0:
			reach.append(reach[i - 1] + here.distance_to(behind))
	var c := vary(color, 0.05)
	var round_by := thick * TAU
	for i in rings.size() - 1:
		for s in sides:
			var t := (s + 1) % sides
			var u0 := round_by * s / sides
			var u1 := round_by * (s + 1) / sides
			var p: Array[Vector3] = [rings[i][t], rings[i][s], rings[i + 1][s], rings[i + 1][t]]
			var n: Array[Vector3] = [ways[i][t], ways[i][s], ways[i + 1][s], ways[i + 1][t]]
			var w: Array[Vector2] = [Vector2(u1, reach[i]), Vector2(u0, reach[i]), Vector2(u0, reach[i + 1]), Vector2(u1, reach[i + 1])]
			smooth_tri([p[0], p[1], p[2]], [n[0], n[1], n[2]], [c, c, c], [w[0], w[1], w[2]])
			smooth_tri([p[0], p[2], p[3]], [n[0], n[2], n[3]], [c, c, c], [w[0], w[2], w[3]])
	var first: Vector3 = path[0]
	var last: Vector3 = path[path.size() - 1]
	for s in sides:
		var t := (s + 1) % sides
		tri(first, rings[0][s], rings[0][t], color)
		tri(last, rings[rings.size() - 1][t], rings[rings.size() - 1][s], color)


## A flat outline given thickness (dragon heads, gable boards). Drawn in x and y, `thick` along z.
func cutout(outline: PackedVector2Array, thick: float, color: Color) -> void:
	var pts := outline
	if Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var idx := Geometry2D.triangulate_polygon(pts)
	var h := thick * 0.5
	for i in range(0, idx.size(), 3):
		var a := pts[idx[i]]
		var b := pts[idx[i + 1]]
		var c := pts[idx[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var swap := b
			b = c
			c = swap
		tri(Vector3(a.x, a.y, h), Vector3(b.x, b.y, h), Vector3(c.x, c.y, h), color)
		tri(Vector3(a.x, a.y, -h), Vector3(c.x, c.y, -h), Vector3(b.x, b.y, -h), color)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		quad(Vector3(a.x, a.y, h), Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), vary(color, 0.05))


## A flat-topped paving stone with a worn edge. `corners` are x,z points around `at`.
func paver(at: Vector3, corners: PackedVector2Array, height: float, color: Color) -> void:
	var c := vary(color, 0.13)
	var n := corners.size()
	var top := at + Vector3(0, height, 0)
	for i in n:
		var a := corners[i]
		var b := corners[(i + 1) % n]
		var ai := a * 0.84
		var bi := b * 0.84
		var ta := top + Vector3(ai.x, 0, ai.y)
		var tb := top + Vector3(bi.x, 0, bi.y)
		tri(top, tb, ta, c)
		quad(at + Vector3(a.x, 0, a.y), ta, tb, at + Vector3(b.x, 0, b.y), c.darkened(0.2))


## A sheet of ground. height(x, z) and color(x, z) are functions; `skip` leaves out a rectangle.
## Colours are mixed at the corners, so mud fades into grass. Green becomes scanned grass, brown
## earth and blue-grey rock (see land.gdshader), unless `kind` asks for one material.
func ground(area: Rect2, step: float, height: Callable, color: Callable, skip: Rect2 = Rect2(), kind: Stuff = Stuff.LAND) -> void:
	_shift = 0.0
	var nx := ceili(area.size.x / step)
	var nz := ceili(area.size.y / step)
	var sx := area.size.x / nx
	var sz := area.size.y / nz
	var grid: Array[Vector3] = []
	var tints: Array[Color] = []
	var ways: Array[Vector3] = []
	grid.resize((nx + 1) * (nz + 1))
	tints.resize(grid.size())
	ways.resize(grid.size())
	for iz in nz + 1:
		for ix in nx + 1:
			var x := area.position.x + ix * sx
			var z := area.position.y + iz * sz
			var at := iz * (nx + 1) + ix
			grid[at] = Vector3(x, height.call(x, z), z)
			tints[at] = Color(vary(color.call(x, z), 0.04), 2.0 + kind)
			ways[at] = Vector3((height.call(x - 0.4, z) as float) - (height.call(x + 0.4, z) as float), 0.8, (height.call(x, z - 0.4) as float) - (height.call(x, z + 0.4) as float)).normalized()
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			var b := a + 1
			var c := a + nx + 1
			var d := c + 1
			if skip.has_area() and skip.grow(-0.01).has_point(Vector2((grid[a].x + grid[d].x) * 0.5, (grid[a].z + grid[d].z) * 0.5)):
				continue
			for t: Array in ([[a, c, d], [a, d, b]] if (ix + iz) % 2 == 0 else [[a, c, b], [b, c, d]]):
				smooth_tri([grid[t[0]], grid[t[1]], grid[t[2]]], [ways[t[0]], ways[t[1]], ways[t[2]]], [tints[t[0]], tints[t[1]], tints[t[2]]])


## A flat scanned floor. `keep(x, z)` leaves holes, and `ragged` lets the outer metres break up stone
## by stone, so a street ends in loose cobbles instead of a ruled line.
func sheet(area: Rect2, y: float, kind: Stuff, color: Color, keep: Callable = Callable(), ragged: float = 0.0, step: float = 1.0) -> void:
	var nx := ceili(area.size.x / step)
	var nz := ceili(area.size.y / step)
	var c := Color(color, 2.0 + kind)
	var buf := _bucket(c)
	_shift = 0.0
	var up := (pen.basis * Vector3.UP).normalized()
	var points: Array[Vector3] = []
	var left: Array[float] = []
	for iz in nz + 1:
		for ix in nx + 1:
			var x := area.position.x + area.size.x * ix / nx
			var z := area.position.y + area.size.y * iz / nz
			var k := 1.0
			if ragged > 0.0:
				k = clampf(minf(minf(x - area.position.x, area.end.x - x), minf(z - area.position.y, area.end.y - z)) / ragged, 0.0, 1.0)
			if keep.is_valid() and not keep.call(x, z):
				k = 0.0
			points.append(Vector3(x, y, z))
			left.append(k)
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			var ids: Array[int] = [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]
			if left[ids[0]] + left[ids[1]] + left[ids[2]] + left[ids[5]] <= 0.0:
				continue
			for i in ids:
				_put(buf, pen * points[i], up, c, y, Vector2(1.0 + left[i], 0.0), Vector2.ZERO)


# ------------------------------------------------------------ scanned pieces

## Puts a scanned prop (a folder in assets/scans/models/) into the scene. Sets with several parts
## pick by `part`. `color`'s alpha is how strongly it dyes the scan: leave it out for the real thing.
func place(set_name: StringName, part: int, at: Transform3D, color: Color = Color(1, 1, 1, 0)) -> void:
	_models.append([set_name, part, pen * at, color])


## A scanned wall from a to b, its stones standing out toward `toward`. `ragged` metres of the top
## are broken away.
func panel(a: Vector3, b: Vector3, height: float, toward: Vector3, color: Color, kind: String = "wall_dry", ragged: float = 0.0) -> void:
	var right := Vector3.UP.cross(toward).normalized()
	if (b - a).dot(right) < 0.0:
		var swap := a
		a = b
		b = swap
	var length := a.distance_to(b)
	_hides(a, right, toward, length, height - ragged - 0.1)
	var n := maxi(1, roundi(length / PANEL_LENGTH))
	for i in n:
		var from := a.lerp(b, float(i) / n)
		var middle := a.lerp(b, (i + 0.5) / n) + Vector3(0, height * 0.5, 0)
		_panels.append([pen * Transform3D(Basis(right, Vector3.UP, toward), middle), length / n, height, from.dot(right) + a.dot(toward) * 3.7, a.y, kind, Color(color, ragged)])


## What stands behind a high wall isn't drawn (E28). The broken top is left out, because you can see past it.
func _hides(a: Vector3, right: Vector3, toward: Vector3, length: float, height: float) -> void:
	if height < BLIND_HEIGHT:
		return
	var from := _blind_points.size()
	for corner: Vector2 in [Vector2(0.1, 0.0), Vector2(length - 0.1, 0.0), Vector2(length - 0.1, height), Vector2(0.1, height)]:
		_blind_points.append(pen * (a + right * corner.x + Vector3.UP * corner.y - toward * 0.05))
	for i: int in [0, 1, 2, 0, 2, 3]:
		_blind_order.append(from + i)


## One loose gold coin.
func coin(at: Transform3D) -> void:
	_coins.append(pen * at)


## A living flame `size` metres high. `slim` 1 is a quiet candle, 0 a wild fire.
func fire(at: Vector3, size: float, color: Color, slim: float = 0.0) -> void:
	_fires.append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size * pen.basis.get_scale().x), pen * at), color, slim])


## A flat card of leaves cut from the leaf picture. `root` is the middle of its foot, `up` runs to
## the tip and `side` to the right edge. `way` is where the leaves seem to face, for soft light.
func card(kind: Leaf, root: Vector3, up: Vector3, side: Vector3, color: Color, way: Vector3, bend: float = 0.0) -> void:
	var was := layer
	layer = Layer.LEAF
	var column := _dice.randi_range(0, 3)
	var row := int(kind)
	match kind:
		Leaf.HEATHER:
			row = 3
			column = _dice.randi_range(0, 1)
		Leaf.SPIKE, Leaf.NETTLE:
			row = 3
			column = 2 if kind == Leaf.SPIKE else 3
	var flip := _dice.randf() < 0.5
	var c := vary(color, 0.12)
	var n := (pen.basis * way).normalized()
	var buf := _buffers[Layer.LEAF]
	var steps := 2 if bend != 0.0 else 1
	for k in steps:
		var t0 := float(k) / steps
		var t1 := float(k + 1) / steps
		var foot := root + up * t0 - Vector3(0, bend * t0 * t0, 0)
		var tip := root + up * t1 - Vector3(0, bend * t1 * t1, 0)
		var p: Array[Vector3] = [foot - side, foot + side, tip + side, tip - side]
		for i: int in [0, 2, 1, 0, 3, 2]:
			var u := 0.0 if i == 0 or i == 3 else 1.0
			var v := t0 if i < 2 else t1
			_put(buf, pen * p[i], n, c, p[i].y, Vector2((column + (1.0 - u if flip else u) * 0.98 + 0.01) / 4.0, (row + 1.0 - v * 0.98 - 0.01) / 4.0), Vector2(0.0, v))
	layer = was


## One blade of grass or reed: it tapers and arches over. `lean` is how far its tip hangs out.
func blade(root: Vector3, height: float, width: float, lean: Vector3, color: Color, steps: int = 2) -> void:
	var was := layer
	layer = Layer.LEAF
	var buf := _buffers[Layer.LEAF]
	var c := vary(color, 0.16)
	# Broad side across the lean, so it bends the way a real blade does.
	var side := lean.cross(Vector3.UP).normalized() * width * 0.5 if lean.length() > 0.001 else Vector3(width * 0.5, 0, 0)
	var n := (pen.basis * (Vector3.UP + lean.normalized() * 0.25)).normalized()
	for k in steps:
		var t0 := float(k) / steps
		var t1 := float(k + 1) / steps
		var foot := root + Vector3(0, height * (t0 - 0.18 * t0 * t0), 0) + lean * t0 * t0
		var tip := root + Vector3(0, height * (t1 - 0.18 * t1 * t1), 0) + lean * t1 * t1
		var wide0 := side * (1.0 - t0 * t0)
		var wide1 := side * (1.0 - t1 * t1)
		_put(buf, pen * (foot - wide0), n, c, foot.y, Vector2(-1.0, 0.0), Vector2(1.0, t0))
		_put(buf, pen * (tip + wide1), n, c, tip.y, Vector2(1.0, 0.0), Vector2(1.0, t1))
		_put(buf, pen * (foot + wide0), n, c, foot.y, Vector2(1.0, 0.0), Vector2(1.0, t0))
		if k < steps - 1:
			_put(buf, pen * (foot - wide0), n, c, foot.y, Vector2(-1.0, 0.0), Vector2(1.0, t0))
			_put(buf, pen * (tip - wide1), n, c, tip.y, Vector2(-1.0, 0.0), Vector2(1.0, t1))
			_put(buf, pen * (tip + wide1), n, c, tip.y, Vector2(1.0, 0.0), Vector2(1.0, t1))
	layer = was


# ------------------------------------------------------------ finishing

func triangle_count() -> int:
	var n := 0
	for kind: int in _solids:
		n += _solids[kind].points.size() / 3
	for i in range(1, 4):
		n += _buffers[i].points.size() / 3
	return n


static var _materials: Dictionary = {}

## Shared materials, so everything of one kind can be drawn together.
static func material(kind: Layer, setting: float = -1.0) -> ShaderMaterial:
	var key := "%d:%.2f" % [kind, setting]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SHADERS[kind])
		if kind == Layer.SWAY:
			m.set_shader_parameter("grain", load(GRAIN))
			_wear(m, stuff_look("cloth"))
		elif kind == Layer.LEAF:
			m.set_shader_parameter("grain", load(GRAIN))
			m.set_shader_parameter("picture", load(SCANS + "leaves/color.png"))
		elif kind == Layer.GLOW and setting >= 0.0:
			m.set_shader_parameter("energy", setting)
		_materials[key] = m
	return _materials[key]


static func stuff_look(file: String) -> SceneryStuff:
	return load("res://data/scenery/stuff/%s.tres" % file) as SceneryStuff


## Gives a material the pictures and settings of one scan.
static func _wear(m: ShaderMaterial, look: SceneryStuff) -> void:
	var folder := SCANS + look.scan + "/"
	m.set_shader_parameter("grain", load(GRAIN))
	m.set_shader_parameter("picture", load(folder + "color.jpg"))
	m.set_shader_parameter("bumps", load(folder + "normal.jpg"))
	m.set_shader_parameter("orm", load(folder + "orm.jpg"))
	if ResourceLoader.exists(folder + "height.jpg"):
		m.set_shader_parameter("relief", load(folder + "height.jpg"))
	for setting: String in ["average", "metres", "gray", "dyed", "bump", "rough_add", "moss", "damp", "rounding"]:
		m.set_shader_parameter(setting, look.get(setting))


static func solid_material(kind: Stuff, wet: float) -> ShaderMaterial:
	var key := "solid:%d:%.2f" % [kind, wet]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		if kind == Stuff.LAND:
			m.shader = LAND
			m.set_shader_parameter("grain", load(GRAIN))
			for part: Array in [["grass", "grass"], ["earth", "peat"], ["rock", "rock"]]:
				var look := stuff_look({"grass": "land_grass", "earth": "peat", "rock": "rock"}[part[0]])
				m.set_shader_parameter(part[0] + "_c", load(SCANS + part[1] + "/color.jpg"))
				m.set_shader_parameter(part[0] + "_n", load(SCANS + part[1] + "/normal.jpg"))
				m.set_shader_parameter(part[0] + "_h", load(SCANS + part[1] + "/height.jpg"))
				m.set_shader_parameter(part[0] + "_average", look.average)
		else:
			m.shader = load(SHADERS[Layer.SOLID])
			_wear(m, stuff_look(STUFF_FILES[kind]))
		m.set_shader_parameter("wet", wet)
		_materials[key] = m
	return _materials[key]


static func wall_material(kind: String, wet: float) -> ShaderMaterial:
	var key := "wall:%s:%.2f" % [kind, wet]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = WALL
		_wear(m, stuff_look(kind))
		m.set_shader_parameter("wet", wet)
		_materials[key] = m
	return _materials[key]


static func model_material(set_name: StringName, wet: float) -> ShaderMaterial:
	var key := "model:%s:%.2f" % [set_name, wet]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = MODEL
		_wear(m, load("res://data/scenery/models/%s.tres" % set_name) as SceneryStuff)
		m.set_shader_parameter("wet", wet)
		m.set_shader_parameter("leafy", 1.0 if set_name == &"fern" else 0.0)
		_materials[key] = m
	return _materials[key]


static var _parts: Dictionary[StringName, Array] = {}

## The meshes of a scanned set, in order.
static func parts(set_name: StringName) -> Array:
	if not _parts.has(set_name):
		var scene := (load(SCANS + "models/%s/mesh.glb" % set_name) as PackedScene).instantiate()
		var found := scene.find_children("*", "MeshInstance3D", true, false)
		found.sort_custom(func(a: Node, b: Node) -> bool: return String(a.name) < String(b.name))
		_parts[set_name] = found.map(func(n: Node) -> Mesh: return (n as MeshInstance3D).mesh)
		scene.free()
	return _parts[set_name]


## The finished mesh of all shapes made in code. `wet` 0 to 1 makes flat tops shine;
## `energy` is how bright the GLOW layer is. Scanned props, walls and fire only come with commit().
func mesh(wet: float = 0.0, energy: float = 1.8) -> ArrayMesh:
	var m := _still_mesh(wet, energy)
	_add_moving(m)
	return m


func _still_mesh(wet: float, energy: float) -> ArrayMesh:
	var m := ArrayMesh.new()
	_shades[m] = PackedVector3Array()
	for kind: int in _solids:
		_shades[m].append_array(_solids[kind].points)
		_surface(m, _solids[kind], solid_material(kind as Stuff, wet))
	_surface(m, _buffers[Layer.GLOW], material(Layer.GLOW, energy))
	return m


## A big Sculpt cut into blocks of ground, so the camera, the sun's shadow and every lamp's shadow only
## draw the blocks they reach (E27). Shapes are drawn one after the other, so a short run of triangles
## lies together: whole runs go to the block where they start.
func _blocks(wet: float, energy: float) -> Array[ArrayMesh]:
	var found: Dictionary[Vector2i, ArrayMesh] = {}
	for kind: int in _solids.keys() + [-1]:
		var buf := _buffers[Layer.GLOW] if kind < 0 else _solids[kind]
		var parts: Dictionary[Vector2i, Buffer] = {}
		var size := buf.points.size()
		for from in range(0, size, BLOCK_RUN):
			var at := buf.points[from]
			var key := Vector2i(floori(at.x / BLOCK_SIZE), floori(at.z / BLOCK_SIZE))
			if not parts.has(key):
				parts[key] = Buffer.new()
			parts[key].take(buf, from, mini(from + BLOCK_RUN, size))
		for key in parts:
			if not found.has(key):
				found[key] = ArrayMesh.new()
				_shades[found[key]] = PackedVector3Array()
			if kind >= 0:
				_shades[found[key]].append_array(parts[key].points)
			_surface(found[key], parts[key], material(Layer.GLOW, energy) if kind < 0 else solid_material(kind as Stuff, wet))
	return found.values()


## Cloth and leaves.
func _add_moving(m: ArrayMesh) -> void:
	_surface(m, _buffers[Layer.SWAY], material(Layer.SWAY))
	_surface(m, _buffers[Layer.LEAF], material(Layer.LEAF))


static func _surface(m: ArrayMesh, buf: Buffer, look: Material) -> void:
	if buf.points.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = buf.points
	arrays[Mesh.ARRAY_NORMAL] = buf.normals
	arrays[Mesh.ARRAY_COLOR] = buf.colors
	arrays[Mesh.ARRAY_TEX_UV] = buf.spots
	arrays[Mesh.ARRAY_TEX_UV2] = buf.sizes
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(m.get_surface_count() - 1, look)


## Adds everything to the level: the mesh, and under it the scanned props, walls and flames.
func commit(parent: Node, wet: float = 0.0, energy: float = 1.8, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var blocks: Array[ArrayMesh] = []
	if shadows and triangle_count() > BLOCK_TRIANGLES:
		blocks = _blocks(wet, energy)
	if blocks.is_empty():
		blocks.append(_still_mesh(wet, energy))
	mi.mesh = blocks[0]
	var casts := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.cast_shadow = casts
	parent.add_child(mi)
	if shadows:
		ShadowTwin.simplify(mi, _shades[blocks[0]])
	for i in range(1, blocks.size()):
		var block := MeshInstance3D.new()
		block.mesh = blocks[i]
		block.cast_shadow = casts
		mi.add_child(block)
		if shadows:
			ShadowTwin.simplify(block, _shades[blocks[i]])
	# What moves in the wind is a mesh of its own, so that lamps can leave it out of their shadows.
	var moving := ArrayMesh.new()
	_add_moving(moving)
	if moving.get_surface_count() > 0:
		var flags := MeshInstance3D.new()
		flags.mesh = moving
		flags.cast_shadow = casts
		flags.layers = MOVING
		mi.add_child(flags)
	for p in _panels:
		for plain: bool in [false, true]:
			var wall := MeshInstance3D.new()
			wall.mesh = _panel_mesh(p[1], p[2], PANEL_STEP_PLAIN if plain else PANEL_STEP)
			wall.material_override = wall_material(p[5], wet)
			wall.set_instance_shader_parameter(&"place", Vector4(p[3], p[4], p[1], p[2]))
			wall.set_instance_shader_parameter(&"colour", p[6])
			wall.extra_cull_margin = 0.5
			# Something solid always stands behind a panel and casts the wall's shadow.
			wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if plain:
				wall.visibility_range_begin = PLAIN_FROM
			else:
				wall.visibility_range_end = PLAIN_FROM
			mi.add_child(wall)
			wall.transform = p[0]
	# Batch repeated scans with identical material, dye and distance class.
	var batches := {}
	for p in _models:
		var variants := parts(p[0])
		var source: Mesh = variants[posmod(p[1], variants.size())]
		var pose: Transform3D = p[2]
		var metres := source.get_aabb().get_longest_axis_size()*pose.basis.get_scale().x
		var key := [p[0], source, p[3], floori(metres*2) if metres < 1.6 else -1]
		if not batches.has(key):
			batches[key] = []
		batches[key].append(p)
	for key in batches:
		var group: Array = batches[key]
		if group.size() > 1:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = key[1]
			mm.instance_count = group.size()
			for i in group.size():
				mm.set_instance_transform(i, group[i][2])
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = mm
			batch.material_override = model_material(key[0], wet)
			batch.set_instance_shader_parameter(&"colour", key[2])
			batch.cast_shadow = casts
			if key[3] >= 0:
				batch.visibility_range_end = 45.0 + (key[3]+1)*20.0
			mi.add_child(batch)
			continue
		var p: Array = group[0]
		var prop := MeshInstance3D.new()
		var set_name: StringName = p[0]
		var choices := parts(set_name)
		prop.mesh = choices[posmod(p[1], choices.size())]
		prop.material_override = model_material(set_name, wet)
		prop.set_instance_shader_parameter(&"colour", p[3])
		prop.cast_shadow = casts
		mi.add_child(prop)
		prop.transform = p[2]
		var size := prop.mesh.get_aabb().get_longest_axis_size() * prop.transform.basis.get_scale().x
		if size < 1.6:
			prop.visibility_range_end = 45.0 + size * 40.0
	if not _blind_order.is_empty():
		var shape := ArrayOccluder3D.new()
		shape.set_arrays(_blind_points, _blind_order)
		var blind := OccluderInstance3D.new()
		blind.occluder = shape
		mi.add_child(blind)
	if not _fires.is_empty():
		_light_fires(mi)
	if not _coins.is_empty():
		_strew_coins(mi)
	return mi


static var _panel_meshes: Dictionary[Vector3i, PlaneMesh] = {}

static func _panel_mesh(width: float, height: float, step: float) -> PlaneMesh:
	var key := Vector3i(roundi(width * 100.0), roundi(height * 100.0), roundi(step * 100.0))
	if not _panel_meshes.has(key):
		var m := PlaneMesh.new()
		m.orientation = PlaneMesh.FACE_Z
		m.size = Vector2(width, height)
		m.subdivide_width = maxi(1, int(width / step))
		m.subdivide_depth = maxi(1, int(height / step))
		_panel_meshes[key] = m
	return _panel_meshes[key]


static var _fire_quad: QuadMesh = null

func _light_fires(parent: Node3D) -> void:
	if _fire_quad == null:
		_fire_quad = QuadMesh.new()
		_fire_quad.size = Vector2(0.9, 1.25)
		_fire_quad.center_offset = Vector3(0, 0.6, 0)
		var look := ShaderMaterial.new()
		look.shader = FIRE
		look.set_shader_parameter("grain", load(GRAIN))
		_fire_quad.material = look
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _fire_quad
	# A wild fire is three tongues, a candle is one.
	var tongues: Array[Array] = []
	for f in _fires:
		var slim: float = f[2]
		for i in 1 if slim > 0.5 else 3:
			var t: Transform3D = f[0]
			var size := t.basis.get_scale().x
			t.basis = t.basis.scaled(Vector3.ONE * (1.0 - 0.17 * i))
			t.origin += Vector3([0.0, 0.16, -0.17][i], 0, [0.0, -0.1, -0.07][i]) * size
			tongues.append([t, f[1], slim])
	mm.instance_count = tongues.size()
	for i in tongues.size():
		mm.set_instance_transform(i, tongues[i][0])
		mm.set_instance_color(i, Color(tongues[i][1], 1.0))
		mm.set_instance_custom_data(i, Color(_dice.randf(), tongues[i][2], 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	parent.add_child(mi)


static var _coin_mesh: ArrayMesh = null

func _strew_coins(parent: Node3D) -> void:
	if _coin_mesh == null:
		var s := Sculpt.new(8)
		s.floor_dark = 0.0
		s.lathe([Vector2(0.044, 0), Vector2(0.046, 0.002), Vector2(0.046, 0.007), Vector2(0.043, 0.009), Vector2(0.036, 0.0075)], Vector3.ZERO, Color(0.95, 0.72, 0.3, 2.0 + Stuff.GOLD), 12)
		_coin_mesh = s.mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _coin_mesh
	mm.instance_count = _coins.size()
	for i in _coins.size():
		mm.set_instance_transform(i, _coins[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_end = 60.0
	# Thousands of coins 4 cm wide: their shadows cost more than the room and can't be seen.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
