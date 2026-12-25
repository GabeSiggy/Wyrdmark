class_name Sculpt
extends RefCounted
## Builds one big low-poly mesh out of many small shapes, so a whole street of props costs the
## graphics card two or three draw calls instead of hundreds (environment-art spec E2).
##
## How to use it: make a Sculpt, add shapes (box, cyl, ball...), then commit() it to a parent.
## begin(position, turn) moves the "pen" so a prop can be built around its own centre; end() goes back.
## Shapes go into the current layer: SOLID (stone, wood), SWAY (moves in the wind) or GLOW (lit).

enum Layer { SOLID, SWAY, GLOW }

class Buffer:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	## For four-sided faces: where a point is on the face and how big the face is, both in metres.
	## The stone shader uses them to draw worn, lighter edges. Zero size means no edges.
	var spots := PackedVector2Array()
	var sizes := PackedVector2Array()

const SHADERS: Array[String] = ["res://assets/scenery/solid.gdshader", "res://assets/scenery/sway.gdshader", "res://assets/scenery/glow.gdshader"]
const GRAIN := "res://assets/scenery/grain.png"

## Where the pen is: every shape is placed relative to this.
var pen := Transform3D.IDENTITY
var layer: Layer = Layer.SOLID
## Each face's colour varies by this much, so flat areas don't look like plastic.
var jitter: float = 0.07
## Faces near this height get darker, a cheap stand-in for soft shadows where things meet the floor.
var floor_y: float = 0.0
var floor_dark: float = 0.35
var floor_fade: float = 0.8
## SWAY and GLOW: a point moves more the further it is from `sway_base`, up to `sway_amount` at `sway_reach`.
var sway_amount: float = 0.0
var sway_base: float = 0.0
var sway_reach: float = 1.0
## Whether four-sided faces get worn, lighter edges. Off for rounded things built of many faces.
var worn_edges: bool = true
var rng := RandomNumberGenerator.new()
var _buffers: Array[Buffer] = [Buffer.new(), Buffer.new(), Buffer.new()]
var _stack: Array[Transform3D] = []


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value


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

## One triangle, corners counter-clockwise as seen from outside.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	blend_tri(a, b, c, color, color, color)


## A triangle with its own colour at each corner, so ground can fade softly from one to the next.
func blend_tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var pa := pen * a
	var pb := pen * b
	var pc := pen * c
	var n := (pb - pa).cross(pc - pa).normalized()
	var buf := _buffers[layer]
	buf.points.push_back(pa)
	buf.points.push_back(pc)
	buf.points.push_back(pb)
	for i in 3:
		buf.normals.push_back(n)
	if layer == Layer.SOLID:
		buf.colors.push_back(_shade(ca, pa.y))
		buf.colors.push_back(_shade(cc, pc.y))
		buf.colors.push_back(_shade(cb, pb.y))
		for i in 3:
			buf.spots.push_back(Vector2.ZERO)
			buf.sizes.push_back(Vector2.ZERO)
	else:
		buf.colors.push_back(Color(ca, _weight(a.y)))
		buf.colors.push_back(Color(cc, _weight(c.y)))
		buf.colors.push_back(Color(cb, _weight(b.y)))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a, b, c, color)
	tri(a, c, d, color)
	if layer != Layer.SOLID or not worn_edges:
		return
	var buf := _buffers[layer]
	var size := Vector2(((b - a).length() + (c - d).length()) * 0.5, ((d - a).length() + (c - b).length()) * 0.5)
	size *= pen.basis.get_scale().x
	# Points are stored a, c, b and a, d, c (see blend_tri).
	var at := buf.spots.size() - 6
	var corners: Array[Vector2] = [Vector2.ZERO, size, Vector2(size.x, 0), Vector2.ZERO, Vector2(0, size.y), size]
	for i in 6:
		buf.spots[at + i] = corners[i]
		buf.sizes[at + i] = size


func _shade(c: Color, y: float) -> Color:
	var k := 1.0 - floor_dark * (1.0 - clampf((y - floor_y) / floor_fade, 0.0, 1.0))
	return Color(c.r * k, c.g * k, c.b * k, 1.0)


func _weight(y: float) -> float:
	if sway_amount == 0.0:
		return 0.0
	return clampf((y - sway_base) / sway_reach, 0.0, 1.0) * sway_amount


# ------------------------------------------------------------ shapes

## A box around `center`. `top` shrinks the upper face (0.8 = 80% as wide), for tapered posts.
func box(size: Vector3, center: Vector3, color: Color, turn: Vector3 = Vector3.ZERO, top: Vector2 = Vector2.ONE) -> void:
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
	var b := Basis.from_euler(turn * (PI / 180.0)) if turn != Vector3.ZERO else Basis.IDENTITY
	for s in sides:
		var a0 := TAU * s / sides
		var a1 := TAU * (s + 1) / sides
		var d0 := Vector3(cos(a0), 0, -sin(a0))
		var d1 := Vector3(cos(a1), 0, -sin(a1))
		var c := vary(color, 0.05)
		for i in profile.size() - 1:
			var lo: Vector2 = profile[i]
			var hi: Vector2 = profile[i + 1]
			var p0 := base + b * (d0 * lo.x + Vector3(0, lo.y, 0))
			var p1 := base + b * (d1 * lo.x + Vector3(0, lo.y, 0))
			var p2 := base + b * (d1 * hi.x + Vector3(0, hi.y, 0))
			var p3 := base + b * (d0 * hi.x + Vector3(0, hi.y, 0))
			if lo.x > 0.001:
				tri(p0, p1, p2, c)
			if hi.x > 0.001:
				tri(p0, p2, p3, c)
		var last: Vector2 = profile[profile.size() - 1]
		if last.x > 0.001:
			var m := base + b * Vector3(0, last.y, 0)
			tri(m, base + b * (d0 * last.x + Vector3(0, last.y, 0)), base + b * (d1 * last.x + Vector3(0, last.y, 0)), c)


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


## A lumpy ball: rocks, bushes, tree crowns. `rough` 0 is smooth, 0.4 is craggy.
func ball(radius: Vector3, center: Vector3, color: Color, rough: float = 0.0, detail: int = 1, turn: Vector3 = Vector3.ZERO) -> void:
	var b := Basis.from_euler(turn * (PI / 180.0)) if turn != Vector3.ZERO else Basis.IDENTITY
	var src := ico(detail)
	var k := Vector3(rng.randf_range(1.5, 3.0), rng.randf_range(1.5, 3.0), rng.randf_range(1.5, 3.0))
	var o := rng.randf() * 20.0
	var p := PackedVector3Array()
	p.resize(src.size())
	for i in src.size():
		var d := src[i]
		var r := 1.0
		if rough > 0.0:
			r += rough * (sin(d.x * k.x * 2.0 + o) * sin(d.y * k.y * 2.0 + o * 1.7) * 0.7 + sin(d.z * k.z * 3.0 + d.x * 2.0 + o * 0.6) * 0.45)
		p[i] = center + b * (d * radius * r)
	for i in range(0, p.size(), 3):
		tri(p[i], p[i + 1], p[i + 2], vary(color))


## A rope, root, horn or bent beam through `path`. `radii` runs from the first to the last point.
func tube(path: Array, from_radius: float, to_radius: float, color: Color, sides: int = 5) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in path.size():
		var here: Vector3 = path[i]
		var ahead: Vector3 = path[mini(i + 1, path.size() - 1)]
		var behind: Vector3 = path[maxi(i - 1, 0)]
		var dir := (ahead - behind).normalized()
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := side.cross(dir).normalized()
		var r := lerpf(from_radius, to_radius, float(i) / maxi(path.size() - 1, 1))
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			ring.push_back(here + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	var had_edges := worn_edges
	worn_edges = false
	for i in rings.size() - 1:
		var c := vary(color, 0.05)
		for s in sides:
			var t := (s + 1) % sides
			quad(rings[i][t], rings[i][s], rings[i + 1][s], rings[i + 1][t], c)
	worn_edges = had_edges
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
## Colours are mixed at the corners, so mud fades into grass without hard triangles.
func ground(area: Rect2, step: float, height: Callable, color: Callable, skip: Rect2 = Rect2()) -> void:
	var nx := ceili(area.size.x / step)
	var nz := ceili(area.size.y / step)
	var sx := area.size.x / nx
	var sz := area.size.y / nz
	var grid := PackedVector3Array()
	var tints := PackedColorArray()
	grid.resize((nx + 1) * (nz + 1))
	tints.resize(grid.size())
	for iz in nz + 1:
		for ix in nx + 1:
			var x := area.position.x + ix * sx
			var z := area.position.y + iz * sz
			var at := iz * (nx + 1) + ix
			grid[at] = Vector3(x, height.call(x, z), z)
			tints[at] = vary(color.call(x, z))
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			var b := a + 1
			var c := a + nx + 1
			var d := c + 1
			if skip.has_area() and skip.grow(-0.01).has_point(Vector2((grid[a].x + grid[d].x) * 0.5, (grid[a].z + grid[d].z) * 0.5)):
				continue
			if (ix + iz) % 2 == 0:
				blend_tri(grid[a], grid[c], grid[d], tints[a], tints[c], tints[d])
				blend_tri(grid[a], grid[d], grid[b], tints[a], tints[d], tints[b])
			else:
				blend_tri(grid[a], grid[c], grid[b], tints[a], tints[c], tints[b])
				blend_tri(grid[b], grid[c], grid[d], tints[b], tints[c], tints[d])


# ------------------------------------------------------------ finishing

func triangle_count() -> int:
	var n := 0
	for b in _buffers:
		n += b.points.size() / 3
	return n


static var _materials: Dictionary = {}

## Shared materials, so everything of one kind can be drawn together.
static func material(kind: Layer, setting: float = -1.0) -> ShaderMaterial:
	var key := "%d:%.2f" % [kind, setting]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SHADERS[kind])
		if kind == Layer.SOLID:
			m.set_shader_parameter("grain", load(GRAIN))
			m.set_shader_parameter("wet", maxf(setting, 0.0))
		elif kind == Layer.SWAY:
			m.set_shader_parameter("grain", load(GRAIN))
			m.set_shader_parameter("grass", maxf(setting, 0.0))
		elif kind == Layer.GLOW and setting >= 0.0:
			m.set_shader_parameter("energy", setting)
		_materials[key] = m
	return _materials[key]


## The finished mesh, or null when nothing was added. `wet` 0 to 1 makes flat tops shine;
## `energy` is how bright the GLOW layer is.
func mesh(wet: float = 0.0, energy: float = 1.8) -> ArrayMesh:
	var m := ArrayMesh.new()
	for i in 3:
		var buf := _buffers[i]
		if buf.points.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = buf.points
		arrays[Mesh.ARRAY_NORMAL] = buf.normals
		arrays[Mesh.ARRAY_COLOR] = buf.colors
		if i == Layer.SOLID:
			arrays[Mesh.ARRAY_TEX_UV] = buf.spots
			arrays[Mesh.ARRAY_TEX_UV2] = buf.sizes
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(m.get_surface_count() - 1, material(i as Layer, wet if i == Layer.SOLID else (energy if i == Layer.GLOW else -1.0)))
	return m


## Adds the finished mesh to the level.
func commit(parent: Node, wet: float = 0.0, energy: float = 1.8, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(wet, energy)
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
