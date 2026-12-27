class_name LayoutKit
extends RefCounted
## Building blocks for rough walkable layouts: floors at any height and shape, stairs, rings,
## walls, towers. Every floor you see is a floor you can stand on. Prototype only, not used by
## the game (see README.md in this folder).

const PAVE := Color(0.36, 0.39, 0.42, 2.0 + Sculpt.Stuff.FLAGS)
const STREET := Color(0.35, 0.36, 0.38, 2.0 + Sculpt.Stuff.COBBLES)
const SAND := Color(0.5, 0.46, 0.38, 2.0 + Sculpt.Stuff.SAND)
const WOOD := Color(0.3, 0.24, 0.18, 2.0 + Sculpt.Stuff.PLANKS)
const STONE := Color(0.36, 0.38, 0.42)
const WEED := Color(0.2, 0.3, 0.17)
const LAMP := Color(0.55, 0.85, 1.0)
const FALL := preload("res://prototypes/saltgrave_layouts/waterfall.gdshader")

var root: Node3D
var s: Sculpt
## True in the real dungeon: the grey figures are left out, because real ones stand there.
var real: bool = false
## Every floor's outline, for drawing maps: [x, y, z] corners.
var floors: Array[Array] = []


func _init(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "Layout"
	parent.add_child(root)
	s = Sculpt.new(11)
	s.floor_dark = 0.0


## The solid under a floor, from its corners down `thick` metres.
func _solid(top: Array[Vector3], thick: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for p in top:
		points.append(p)
		points.append(p - Vector3(0, thick, 0))
	hull.points = points
	shape.shape = hull
	body.add_child(shape)
	root.add_child(body)


## A floor with straight edges. `top` goes round it in either direction.
func slab(top: Array[Vector3], thick: float = 1.0, color: Color = PAVE, solid: bool = true, fancy: bool = true) -> void:
	var t: Array[Vector3] = top.duplicate()
	if (t[1] - t[0]).cross(t[2] - t[0]).y < 0.0:
		t.reverse()
	floors.append(t.map(func(p: Vector3) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]))
	if solid:
		_solid(t, thick)
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP]
	for i in range(1, t.size() - 1):
		var tint := s.vary(color, 0.03)
		s.smooth_tri([t[0], t[i], t[i + 1]], up, [tint, tint, tint])
	var down := Vector3(0, thick, 0)
	for i in t.size():
		var a: Vector3 = t[i]
		var b: Vector3 = t[(i + 1) % t.size()]
		var out: Vector3 = (b - a).cross(Vector3.UP).normalized()
		s.quad(a - down, b - down, b, a, STONE)
		if fancy and thick >= 2.5 and is_equal_approx(a.y, b.y) and a.distance_to(b) > 3.0:
			Props.block_wall(s, a - down + out * 0.03, b - down + out * 0.03, thick, out, STONE, 0.0)


func deck(center: Vector3, size: Vector2, turn: float = 0.0, thick: float = 1.0, color: Color = PAVE) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(turn))
	var c: Array[Vector3] = []
	for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		c.append(center + b * Vector3(k.x * size.x * 0.5, 0, k.y * size.y * 0.5))
	slab(c, thick, color)


## A round floor.
func disc(center: Vector3, r: float, thick: float = 1.0, color: Color = PAVE, sides: int = 28) -> void:
	var c: Array[Vector3] = []
	for i in sides:
		var a := TAU * i / sides
		c.append(center + Vector3(cos(a) * r, 0, sin(a) * r))
	slab(c, thick, color)


static func on_ring(center: Vector3, r: float, deg: float, y: float) -> Vector3:
	return Vector3(center.x + cos(deg_to_rad(deg)) * r, y, center.z + sin(deg_to_rad(deg)) * r)


## Part of a ring from one angle to another, flat or sloping, with steps on it if it slopes.
func ring(center: Vector3, r0: float, r1: float, from_deg: float, to_deg: float, y0: float, y1: float, thick: float = 1.0, color: Color = PAVE) -> void:
	var n := maxi(1, ceili(absf(to_deg - from_deg) / 9.0))
	for i in n:
		var a0 := lerpf(from_deg, to_deg, float(i) / n)
		var a1 := lerpf(from_deg, to_deg, float(i + 1) / n)
		var ya := lerpf(y0, y1, float(i) / n)
		var yb := lerpf(y0, y1, float(i + 1) / n)
		var c: Array[Vector3] = [on_ring(center, r0, a0, ya), on_ring(center, r0, a1, yb), on_ring(center, r1, a1, yb), on_ring(center, r1, a0, ya)]
		if is_equal_approx(ya, yb):
			slab(c, thick, color)
		else:
			_steps(c[0], c[3], c[1], c[2], thick, color)


## A straight flight between two middles. The slope is smooth to walk on; the steps are looks.
func stairs(from: Vector3, to: Vector3, width: float, thick: float = 1.2, color: Color = PAVE) -> void:
	var side := (to - from).cross(Vector3.UP).normalized() * width * 0.5
	# The slope reaches the top a little early and ends level, so nobody trips over the last edge.
	var high := to if to.y > from.y else from
	var low := from if to.y > from.y else to
	var run := Vector3(high.x - low.x, 0, high.z - low.z)
	var lip := high - run.normalized() * minf(1.6, run.length() * 0.25)
	_solid([low - side, low + side, lip + side, lip - side] as Array[Vector3], thick)
	_solid([lip - side, lip + side, high + side, high - side] as Array[Vector3], thick)
	_steps(from - side, from + side, to - side, to + side, thick, color, false)


## A flight from edge a-b to edge c-d.
func _steps(a: Vector3, b: Vector3, c: Vector3, d: Vector3, thick: float, color: Color, solid: bool = true) -> void:
	if solid:
		_solid([a, b, d, c] as Array[Vector3], thick)
	var n := maxi(1, ceili(absf(c.y - a.y) / 0.28))
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var y := lerpf(a.y, c.y, (i + 0.5) / n)
		var q: Array[Vector3] = [a.lerp(c, t0), b.lerp(d, t0), b.lerp(d, t1), a.lerp(c, t1)]
		for k in 4:
			q[k].y = y
		slab(q, thick, color, false, false)


## A path along points: level parts are floor, sloping parts are stairs, corners are round.
func lane(points: Array[Vector3], width: float, thick: float = 1.0, color: Color = STREET) -> void:
	for i in points.size() - 1:
		stairs(points[i], points[i + 1], width, thick, color) if not is_equal_approx(points[i].y, points[i + 1].y) else _level_lane(points[i], points[i + 1], width, thick, color)
	for i in range(1, points.size() - 1):
		disc(points[i] + Vector3(0, 0.01, 0), width * 0.5, thick, color, 14)


func _level_lane(a: Vector3, b: Vector3, width: float, thick: float, color: Color) -> void:
	var side := (b - a).cross(Vector3.UP).normalized() * width * 0.5
	slab([a - side, a + side, b + side, b - side] as Array[Vector3], thick, color)


## A wall you can't walk through, blocks on both faces.
func wall(a: Vector3, b: Vector3, height: float, thick: float = 0.8, faces: int = 3) -> void:
	var way := (b - a).normalized()
	var out := way.cross(Vector3.UP)
	var h := Vector3(0, height, 0)
	var k := out * thick * 0.5
	_solid([a - k + h, a + k + h, b + k + h, b - k + h] as Array[Vector3], height)
	s.box(Vector3(a.distance_to(b), height, thick * 0.9), (a + b) * 0.5 + h * 0.5, STONE.darkened(0.15), Vector3(0, -rad_to_deg(atan2(way.z, way.x)), 0))
	if faces & 1:
		Props.block_wall(s, a + k, b + k, height, out, STONE, 0.3)
	if faces & 2:
		Props.block_wall(s, a - k, b - k, height, -out, STONE, 0.3)


## A round wall. `inward` true shows its blocks to someone inside the ring.
func ring_wall(center: Vector3, r: float, from_deg: float, to_deg: float, bottom: float, top: float, inward: bool = true, chunk: float = 9.0) -> void:
	var n := maxi(1, ceili(absf(to_deg - from_deg) / 12.0))
	var rows := maxi(1, roundi((top - bottom) / chunk))
	for i in n:
		var a := on_ring(center, r, lerpf(from_deg, to_deg, float(i) / n), bottom)
		var b := on_ring(center, r, lerpf(from_deg, to_deg, float(i + 1) / n), bottom)
		var out := ((a + b) * 0.5 - Vector3(center.x, bottom, center.z)).normalized()
		var back := out * 1.0
		var h := Vector3(0, top - bottom, 0)
		_solid([a + h, b + h, b + back + h, a + back + h] as Array[Vector3], top - bottom)
		var face := -out if inward else out
		var tint := STONE.darkened(0.1 + 0.05 * (i % 3))
		var rise := (top - bottom) / rows
		s.quad(b, a, a + h, b + h, STONE.darkened(0.4)) if inward else s.quad(a, b, b + h, a + h, STONE.darkened(0.4))
		for k in rows:
			var y := Vector3(0, k * rise, 0)
			Props.block_wall(s, a + y + face * 0.05, b + y + face * 0.05, rise, face, tint, 0.0)


## A low wall that keeps you from walking off an edge.
func rail(a: Vector3, b: Vector3, height: float = 1.0) -> void:
	var way := (b - a).normalized()
	var k := way.cross(Vector3.UP) * 0.2
	var h := Vector3(0, height, 0)
	_solid([a - k + h, a + k + h, b + k + h, b - k + h] as Array[Vector3], height)
	var n := maxi(1, roundi(a.distance_to(b) / 2.2))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		s.box(Vector3(a.distance_to(b) / n - 0.06, height * s.rng.randf_range(0.8, 1.08), 0.42), p + h * 0.45, s.vary(STONE.lightened(0.06), 0.1), Vector3(0, -rad_to_deg(atan2(way.z, way.x)), rad_to_deg(asin(clampf(way.y, -1, 1)))))


func ring_rail(center: Vector3, r: float, from_deg: float, to_deg: float, y0: float, y1: float) -> void:
	var n := maxi(1, ceili(absf(to_deg - from_deg) / 9.0))
	for i in n:
		rail(on_ring(center, r, lerpf(from_deg, to_deg, float(i) / n), lerpf(y0, y1, float(i) / n)), on_ring(center, r, lerpf(from_deg, to_deg, float(i + 1) / n), lerpf(y0, y1, float(i + 1) / n)))


## A drowned building with a flat roof you can walk over. `base` is the street, `roof` its height.
## `seen` = the sides that get doors and windows (0 = +Z, 1 = +X, 2 = -Z, 3 = -X).
func house(center: Vector3, size: Vector2, turn: float, roof: float, lit: bool = true, peak: float = 0.0, seen: Array[int] = [0, 1, 2, 3]) -> void:
	deck(Vector3(center.x, roof, center.z), size, turn, roof - center.y + 0.6)
	s.begin(center, turn)
	var high := roof - center.y
	if peak > 0.0:
		Props.gable_roof(s, Vector3(0, high, 0), Vector3(size.x + 0.8, peak, size.y + 0.8), Color(0.24, 0.28, 0.32), false)
	for f in seen:
		var wide := size.x if f % 2 == 0 else size.y
		var deep := size.y if f % 2 == 0 else size.x
		s.begin(Vector3.ZERO, f * 90.0)
		var count := maxi(1, int(wide / 3.4))
		for i in count:
			var x := (i - (count - 1) * 0.5) * 3.4
			var y := 0.0
			while y < high - 2.6:
				var door := y == 0.0 and i == count / 2
				var w := 1.3 if door else 0.9
				var hh := 2.3 if door else 1.4
				var foot := y if door else y + 1.0
				s.box(Vector3(w, hh, 0.2), Vector3(x, foot + hh * 0.5, deep * 0.5), Color(0.03, 0.04, 0.05))
				s.box(Vector3(w + 0.6, 0.35, 0.5), Vector3(x, foot + hh + 0.15, deep * 0.5 + 0.02), STONE.lightened(0.05))
				if lit and not door and s.rng.randf() < 0.3:
					s.layer = Sculpt.Layer.GLOW
					s.box(Vector3(w * 0.8, hh * 0.85, 0.05), Vector3(x, foot + hh * 0.5, deep * 0.5 + 0.1), Color(0.3, 0.55, 0.62))
					s.layer = Sculpt.Layer.SOLID
				y += 3.6
		if s.rng.randf() < 0.7:
			Props.hanging(s, Vector3(s.rng.randf_range(-wide, wide) * 0.25, high, deep * 0.5 + 0.12), minf(high, 3.0), 9, wide * 0.3, WEED)
		s.end()
	s.end()


func arch(at: Vector3, turn: float, gap: float, height: float, thick: float = 1.2) -> void:
	s.begin(at, turn)
	var r := gap * 0.5 + 0.5
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(1.2, height, thick), Vector3(side * r, height * 0.5, 0), STONE.lightened(0.04), Vector3.ZERO, Vector2(0.9, 0.95))
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		s.box(Vector3(1.15, PI * r / 11.0 + 0.1, thick * 0.95), Vector3(cos(a) * r, height + sin(a) * r, 0), s.vary(STONE, 0.1), Vector3(0, 0, rad_to_deg(a)))
	Props.hanging(s, Vector3(0, height + r - 0.7, 0), 2.6, 12, gap * 0.35, WEED)
	s.end()
	for side: float in [-1.0, 1.0]:
		Scenery.block_round(root, 0.7, height, at + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(side * r, 0, 0))


## A cold lamp on a post, with real light.
func lamp(at: Vector3, color: Color = LAMP, energy: float = 4.5, reach: float = 17.0) -> void:
	s.cyl(0.09, 0.06, 2.6, at, STONE.darkened(0.4), 6)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(0.2, 0.28, 0.2), at + Vector3(0, 2.8, 0), color, 0.0, 2)
	s.layer = Sculpt.Layer.SOLID
	Scenery.lamp(root, at + Vector3(0, 2.8, 0), color, energy, reach, 0.6)


## Water falling from `at` (top middle), `high` metres down.
func waterfall(at: Vector3, wide: float, high: float, facing: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(wide, high)
	q.subdivide_depth = 12
	q.subdivide_width = 8
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = FALL
	m.set_shader_parameter("grain", load(Scenery.GRAIN))
	m.set_shader_parameter("size", Vector2(wide, high))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.look_at_from_position(at + facing * 0.7 - Vector3(0, high * 0.5, 0), at - facing * 5.0 - Vector3(0, high * 0.5, 0))
	Scenery.mist(root, at + facing * 2.0 - Vector3(0, high - 1.5, 0), Vector3(wide, 2.0, 3.0), 7, Color(0.7, 0.8, 0.85, 0.16), Vector2(4, 7))


## Open sea with a round hole in it, for the sunken city. `pit` is one more hole, seen from above (x, z).
func sea_round(center: Vector3, hole: float, reach: float, ripple: float = 1.6, pit: Rect2 = Rect2(), pit_two: Rect2 = Rect2()) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[float] = [hole, lerpf(hole, reach, 0.03), lerpf(hole, reach, 0.1), lerpf(hole, reach, 0.3), reach]
	var parts := 96
	if pit.has_area():
		rings = [hole, hole + 7.0, hole + 24.0, hole + 31.0, hole + 40.0, hole + 59.0, hole + 179.0, reach]
		parts = 240
	for k in rings.size() - 1:
		for i in parts:
			var a := TAU * i / parts
			var b := TAU * (i + 1) / parts
			var mid := Vector2(cos((a + b) * 0.5), sin((a + b) * 0.5)) * (rings[k] + rings[k + 1]) * 0.5
			if pit.grow(2.0).has_point(mid) or (pit_two.has_area() and pit_two.has_point(mid)):
				continue
			var q: Array[Vector3] = [Vector3(cos(a), 0, sin(a)) * rings[k], Vector3(cos(b), 0, sin(b)) * rings[k], Vector3(cos(b), 0, sin(b)) * rings[k + 1], Vector3(cos(a), 0, sin(a)) * rings[k + 1]]
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.add_vertex(q[5 - j] if j > 3 else q[j])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Scenery.water_material(Vector2(reach, reach) * 2.0, Color(0.04, 0.1, 0.15), Color(0.2, 0.31, 0.36), 0.8, 0.95 if reach > 200.0 else 0.8, ripple)
	m.set_shader_parameter("shoreline", 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = center


func pool(center: Vector3, size: Vector2, shoreline: bool = true) -> void:
	Scenery.sea(root, center, size, Color(0.04, 0.12, 0.17), Color(0.15, 0.3, 0.35), shoreline)


## Grey stand-ins for enemies, for size and place. A pack is a small group; a boss is a giant.
func foe(at: Vector3, high: float = 1.9, eyes: Color = Color(1.0, 0.45, 0.25)) -> void:
	if real:
		return
	var k := high / 1.9
	s.begin(at, s.rng.randf() * 360.0, k)
	var skin := Color(0.2, 0.23, 0.27)
	s.lathe([Vector2(0.34, 0), Vector2(0.3, 0.5), Vector2(0.22, 0.95), Vector2(0.36, 1.4), Vector2(0.12, 1.56), Vector2(0.1, 1.6)], Vector3.ZERO, skin, 10)
	s.ball(Vector3(0.15, 0.19, 0.16), Vector3(0, 1.74, 0), skin, 0.0, 2)
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.34, 1.36, 0), Vector3(side * 0.44, 1.0, 0.06), Vector3(side * 0.4, 0.68, 0.24)], 0.08, 0.06, skin, 6)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3(0.11, 0.035, 0.03), Vector3(0, 1.77, 0.15), eyes, 0.0, 1)
	s.layer = Sculpt.Layer.SOLID
	s.end()


func pack(at: Vector3, count: int = 3) -> void:
	for i in count:
		var a := TAU * i / count + at.x
		foe(at + Vector3(cos(a), 0, sin(a)) * 1.7)


## A boss and the ring of floor the fight needs.
func boss(at: Vector3, r: float, high: float, color: Color) -> void:
	if real:
		return
	foe(at, high, color)
	s.layer = Sculpt.Layer.GLOW
	for i in 72:
		if i % 3 == 2:
			continue
		var a := TAU * i / 72.0
		var b := TAU * (i + 1) / 72.0
		var y := Vector3(0, 0.05, 0)
		var p := at + y
		s.quad(p + Vector3(cos(b), 0, sin(b)) * (r - 0.18), p + Vector3(cos(a), 0, sin(a)) * (r - 0.18), p + Vector3(cos(a), 0, sin(a)) * r, p + Vector3(cos(b), 0, sin(b)) * r, color.darkened(0.3))
	s.layer = Sculpt.Layer.SOLID


func commit(wet: float = 0.35) -> void:
	s.commit(root, wet)
	s = Sculpt.new(12)
	s.floor_dark = 0.0
