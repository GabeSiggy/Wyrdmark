class_name GlassmereDressing
extends RefCounted
## What makes each place of the rough Glassmere itself: briars, bones, a waterfall that stopped.
## Looks only, apart from a few solid things. `w` is the forest (glassmere.gd), which knows the ground.

const Actor := preload("res://tools/creative/party/actor.gd")
const Grove := preload("res://tools/creative/widow/grove.gd")
const TREES := preload("res://assets/hawmoor_trees/wood.res")
const B := Sculpt.Stuff.BARK
const WOOD := Color("4b372a")
const DARK := Color("2c211a")
const STONE := Color("77716a")
const BONE := Color("cfc2a4")
const IRON := Color("3b3a3c")
const AMBER := Color("ffb35a")
const RUST := Color("a8501f")
## Where the cellar is built: far below the burnt house, so nobody walks into it by accident.
const CELLAR := Vector3(119, -60, -27)

var w: Node3D
var rng := RandomNumberGenerator.new()


func _init(forest: Node3D) -> void:
	w = forest
	rng.seed = 77


func dress(full: bool) -> void:
	for id: String in w.places:
		var s := Sculpt.new(hash(id) % 1000)
		var p: Vector3 = w.spot(id)
		if has_method("_" + id):
			call("_" + id, s, p)
		if w.places[id].kind in ["jetty", "shore"]:
			_lakeside(s, p, w.places[id].kind == "jetty")
		s.commit(w)
	_lake()
	if full:
		_lanes()
		_banks()
		_cellar()


# ------------------------------------------------------------ helpers

## True if a path crosses this spot, so nothing big is put there.
func _on_way(at: Vector3, room: float = 1.2) -> bool:
	for way: Dictionary in w.ways:
		for q: Array in way.points:
			if Vector2(at.x - q[0], at.z - q[1]).length() < float(way.width) * 0.5 + room:
				return true
	return false


## Spots on a circle round `p`, without the ones where a path comes in.
func _ring(p: Vector3, r: float, count: int, room: float = 1.2) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for i in count:
		var a := TAU * i / count
		var at := p + Vector3(cos(a), 0, sin(a)) * r
		if not _on_way(at, room):
			found.append(Vector3(at.x, w.ground_at(at.x, at.z), at.z))
	return found


func _flat(at: Vector3, from: Vector3) -> Vector3:
	return Vector3(at.x - from.x, 0, at.z - from.z).normalized()


func _scan(s: Sculpt, what: StringName, at: Vector3, size: float, part: int = 0, color: Color = Color(1, 1, 1, 0)) -> void:
	s.place(what, part, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at), color)


## A thorny stem along a curve.
func _briar(s: Sculpt, path: Array, thick: float) -> void:
	s.stuff = B
	var curve: Array = []
	for i in path.size() - 1:
		var before: Vector3 = path[maxi(0, i - 1)]
		var after: Vector3 = path[mini(path.size() - 1, i + 2)]
		for k in 4:
			curve.append((path[i] as Vector3).cubic_interpolate(path[i + 1], before, after, k / 4.0))
	curve.append(path[-1])
	s.tube(curve, thick, 0.015, DARK, 7)
	path = curve
	for i in path.size() - 1:
		for k in 1:
			var at: Vector3 = path[i]
			thick *= 0.95
			var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 1), rng.randf_range(-1, 1)).normalized()
			s.tube([at, at + out * thick * 3.6], thick * 0.42, 0.004, Color("5e2a22"), 4)


## One of ChatGPT's practice-fight bodies, standing still, without the fight.
func _boss(kind: int, at: Vector3, face: Vector3, size: float) -> Node3D:
	var actor: Node = Actor.new()
	actor.set("kind", kind)
	actor.call("_build_body")
	var shell: Node3D = actor.get("shell")
	actor.remove_child(shell)
	w.add_child(shell)
	shell.position = at
	shell.scale = Vector3.ONE * size
	shell.rotation.y = atan2(-(face.x - at.x), -(face.z - at.z))
	actor.free()
	return shell


## A villager caught in the middle of a step.
func _stilled(s: Sculpt, at: Vector3, turn: float, robe: Color, size: float = 1.0) -> void:
	w.solids.append(Vector3(at.x, at.z, 0.9))
	s.begin(at, turn, size)
	s.stuff = Sculpt.Stuff.CLOTH
	s.lathe([Vector2(0.4, 0.12), Vector2(0.34, 0.5), Vector2(0.22, 1.0), Vector2(0.26, 1.32), Vector2(0.12, 1.5)], Vector3.ZERO, robe, 14)
	s.ball(Vector3(0.17, 0.2, 0.18), Vector3(0, 1.64, -0.04), robe.darkened(0.25), 0.03, 2)
	s.ball(Vector3(0.105, 0.14, 0.09), Vector3(0, 1.61, -0.15), Color("8f867a"), 0.02, 2)
	s.tube([Vector3(-0.22, 1.34, 0), Vector3(-0.42, 1.08, -0.2), Vector3(-0.36, 1.2, -0.55)], 0.085, 0.04, robe, 7)
	s.tube([Vector3(0.22, 1.34, 0), Vector3(0.36, 1.02, 0.05), Vector3(0.38, 0.78, -0.14)], 0.085, 0.04, robe, 7)
	s.stuff = Sculpt.Stuff.STONE
	s.tube([Vector3(0.12, 0.4, -0.1), Vector3(0.14, 0.1, -0.42), Vector3(0.14, 0.05, -0.6)], 0.08, 0.06, Color("5a5048"), 6)
	s.end()


func _hound(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn, 1.15)
	s.stuff = B
	s.tube([Vector3(0, 0.95, 0.75), Vector3(0, 1.02, 0.1), Vector3(0, 1.1, -0.55)], 0.2, 0.3, DARK, 9)
	s.tube([Vector3(0, 1.15, -0.55), Vector3(0, 1.3, -0.95), Vector3(0, 1.16, -1.4)], 0.2, 0.06, DARK, 8)
	s.tube([Vector3(0, 0.98, 0.75), Vector3(0.05, 1.1, 1.15), Vector3(0, 1.45, 1.4)], 0.07, 0.01, DARK, 5)
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.16, 1.0, -0.5), Vector3(side * 0.22, 0.5, -0.75), Vector3(side * 0.2, 0, -0.62 - side * 0.25)], 0.1, 0.035, DARK, 6)
		s.tube([Vector3(side * 0.15, 0.95, 0.65), Vector3(side * 0.22, 0.5, 0.92), Vector3(side * 0.2, 0, 0.6 + side * 0.25)], 0.11, 0.035, DARK, 6)
		s.tube([Vector3(side * 0.08, 1.38, -0.9), Vector3(side * 0.13, 1.62, -0.78)], 0.06, 0.005, DARK, 4)
	for i in 9:
		var z := 0.7 - i * 0.15
		s.tube([Vector3(0, 1.15, z), Vector3(rng.randf_range(-0.12, 0.12), 1.5, z + 0.14)], 0.035, 0.003, Color("7a3324"), 4)
	s.end()
	var face := at + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(0, 1.45, -1.3)
	Scenery.halo(w, face, Color("ff8a30"), 0.35, 1.3)


func _crow(s: Sculpt, at: Vector3, turn: float, size: float = 1.0) -> void:
	s.begin(at, turn, size)
	s.stuff = Sculpt.Stuff.CLOTH
	s.ball(Vector3(0.16, 0.16, 0.42), Vector3.ZERO, Color("1c1a1e"), 0.05, 2)
	for side: float in [-1.0, 1.0]:
		for k in 6:
			s.tube([Vector3(side * 0.1, 0.05, k * 0.07 - 0.15), Vector3(side * 0.8, 0.35, k * 0.06 - 0.1), Vector3(side * (1.7 - k * 0.14), 0.1, k * 0.16)], 0.08, 0.02, Color("232026"), 4)
	s.tube([Vector3(0, 0.02, -0.38), Vector3(0, -0.04, -0.62)], 0.06, 0.01, Color("b0782f"), 5)
	s.end()


## A stilt-walker of the orchard, 3.5 m tall, with a long hook.
func _picker(s: Sculpt, at: Vector3, turn: float) -> void:
	s.begin(at, turn)
	s.stuff = B
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.5, 0, side * 0.25), Vector3(side * 0.2, 2.1, 0)], 0.045, 0.06, WOOD, 6)
		s.tube([Vector3(side * 0.24, 2.95, 0), Vector3(side * 0.6, 2.5, -0.3), Vector3(side * 0.5, 2.3, -0.9)], 0.08, 0.04, DARK, 6)
	s.stuff = Sculpt.Stuff.CLOTH
	s.lathe([Vector2(0.34, 1.9), Vector2(0.22, 2.5), Vector2(0.27, 2.95), Vector2(0.1, 3.1)], Vector3.ZERO, Color("6a5a3a"), 10)
	s.ball(Vector3(0.42, 0.1, 0.42), Vector3(0, 3.42, 0), Color("8a6c38"), 0.04, 2)
	s.ball(Vector3(0.18, 0.24, 0.18), Vector3(0, 3.28, 0), Color("57482f"), 0.03, 2)
	s.stuff = Sculpt.Stuff.IRON
	s.tube([Vector3(0.5, 1.0, -0.9), Vector3(0.5, 4.3, -1.1), Vector3(0.5, 4.7, -1.4), Vector3(0.5, 4.4, -1.75)], 0.035, 0.02, IRON, 6)
	s.end()


func _cinder(s: Sculpt, at: Vector3, turn: float) -> void:
	_stilled(s, at, turn, Color("2a211d"), 1.1)
	for k in 3:
		Scenery.halo(w, at + Vector3(rng.randf_range(-0.2, 0.2), 0.6 + k * 0.45, rng.randf_range(-0.2, 0.2)), Color("ff5a1c"), 0.5, 1.1)
	Scenery.embers(w, at + Vector3.UP)


func _sheet(s: Sculpt, a: Vector3, b: Vector3, drop: float, color: Color) -> void:
	# Cloth on a line, caught in a gust.
	s.stuff = Sculpt.Stuff.CLOTH
	var out := (b - a).cross(Vector3.UP).normalized()
	var at := func(u: float, v: float) -> Vector3:
		return a.lerp(b, u) - Vector3.UP * drop * v * (1.0 - 0.25 * v) + out * (v * v * 0.9 + sin(u * 9.0) * 0.12 * v)
	for i in 10:
		for j in 6:
			for half: Array in [[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)], [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]]:
				var p: Array[Vector3] = []
				var n: Array[Vector3] = []
				for k: Vector2i in half:
					var u := (i + k.x) / 10.0
					var v := (j + k.y) / 6.0
					p.append(at.call(u, v))
					n.append(((at.call(u, v + 0.02) as Vector3) - p[-1]).cross((at.call(u + 0.02, v) as Vector3) - p[-1]).normalized())
				s.smooth_tri(p, n, [color, color, color])
				p.reverse()
				n.reverse()
				s.smooth_tri(p, [-n[0], -n[1], -n[2]], [color, color, color])


# ------------------------------------------------------------ the west: Dawn, briars

func _gate(s: Sculpt, p: Vector3) -> void:
	var turn := Basis(Vector3.UP, -0.57)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var o := Vector3(k * 0.5 - 0.5, 0, 1.1 - k * 1.1)
			_briar(s, [p + turn * (Vector3(side * 7.2, -0.5, 0) + o), p + turn * (Vector3(side * 5.6, 5, 0) - o), p + turn * (Vector3(side * 5.2, 9, 0) + o), p + turn * Vector3(side * 1.0, 13.0 + k * 0.7, 0)], 0.3)
	s.stuff = Sculpt.Stuff.CLOTH
	for k in 11:
		var top := p + turn * Vector3(k * 0.9 - 4.5, 12.2 - absf(k - 5.0) * 0.45, 0.4)
		var long := rng.randf_range(2.0, 4.2)
		s.tube([top, top + Vector3(0.2, -long * 0.5, 0.3), top + Vector3(-0.1, -long, 0.1)], 0.07, 0.03, Color("8e2420"), 4)
	for at in _ring(p, 9.5, 11):
		_scan(s, &"boulders", at - Vector3.UP * 0.2, rng.randf_range(1.4, 2.6), rng.randi() % 7)


func _stones(s: Sculpt, p: Vector3) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		CourtProps.vow_stone(s, p + Vector3(cos(a), 0, sin(a)) * 2.4, 90.0 * k + 20.0, 4.2 + k * 0.7, AMBER)
	w.solids.append(Vector3(p.x, p.z, 4.2))


func _mile(s: Sculpt, p: Vector3) -> void:
	s.stuff = Sculpt.Stuff.STONE
	var spots := _ring(p, 5.2, 9)
	for i in spots.size():
		s.box(Vector3(0.7, 1.5 + 0.35 * sin(i * 2.1), 0.35), spots[i] + Vector3.UP * 0.6, s.vary(STONE, 0.2), Vector3(rng.randf_range(-14, 14), i * 47.0, rng.randf_range(-18, 18)), Vector2(0.75, 0.9))
	_scan(s, &"stump", p, 2.2)


func _drift(s: Sculpt, p: Vector3) -> void:
	# Drifts of leaves to the waist, with the hounds between them.
	s.stuff = Sculpt.Stuff.HAY
	for at in _ring(p, 8.6, 15, 0.9):
		s.ball(Vector3(2.4, 1.1, 1.9), at, s.vary(RUST, 0.25), 0.25, 3)
	s.ball(Vector3(1.9, 0.9, 1.6), p, RUST, 0.25, 3)
	for k in 3:
		_hound(s, p + Vector3(k * 2.4 - 1.6, 0, 2.2 - k * 2.0), 110.0 + k * 35.0)


func _thorn(s: Sculpt, p: Vector3) -> void:
	for at in _ring(p, 6.4, 20, 0.4):
		var inwards := -_flat(at, p)
		_briar(s, [at - Vector3.UP * 0.5, at + Vector3.UP * 3.2 - inwards, at + Vector3.UP * 5.2 + inwards * 2.5, at + Vector3.UP * 4.4 + inwards * 5.0], 0.2)
	_hound(s, p + Vector3(1.5, 0, -1), 200.0)


func _hart(s: Sculpt, p: Vector3) -> void:
	for at in _ring(p, 20.5, 46, 0.6):
		var inwards := -_flat(at, p)
		var side := inwards.cross(Vector3.UP)
		_briar(s, [at - Vector3.UP, at + Vector3.UP * 3.0 - inwards + side, at + Vector3.UP * rng.randf_range(4.5, 7.5) + inwards * 1.2 + side * 2.0, at + Vector3.UP * 3.0 + inwards * 2.8 + side * 3.6], rng.randf_range(0.18, 0.38))
	s.stuff = Sculpt.Stuff.BONE
	for at in _ring(p, 14.0, 9):
		CourtProps.antler(s, at - Vector3.UP * 0.2, 1.0 if rng.randf() < 0.5 else -1.0, rng.randf_range(1.1, 1.9))
	# Trampled rings in the floor.
	s.stuff = Sculpt.Stuff.PEAT
	for k in 40:
		var a := k * 2.4
		var at := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4, 15)
		s.ball(Vector3(1.1, 0.06, 0.7), at, Color("2e2419"), 0.1, 1, Vector3(0, rad_to_deg(a), 0))
	_boss(1, p, p + Vector3(8, 0, 14), 1.25)
	Scenery.lamp(w, p + Vector3(0, 7, 4), AMBER, 3.0, 20.0, 0.0)


func _ford(s: Sculpt, p: Vector3) -> void:
	s.stuff = Sculpt.Stuff.BONE
	for k in 3:
		var at := p + Vector3(k * 3.0 - 3.2, 0.25, sin(k * 2.0) * 3.0)
		s.tube([at + Vector3(0, 0.9, -1.6), at + Vector3(0, 1.1, 0), at + Vector3(0, 0.5, 1.7)], 0.14, 0.08, BONE, 7)
		for i in 8:
			for side: float in [-1.0, 1.0]:
				var z := i * 0.36 - 1.3
				s.tube([at + Vector3(0, 1.05, z), at + Vector3(side * 0.62, 0.75, z), at + Vector3(side * 0.42, 0.0, z + 0.1)], 0.06, 0.02, BONE, 5)
		CourtProps.antler(s, at + Vector3(-0.2, 1.0, -1.9), -1.0, 1.1)
		CourtProps.antler(s, at + Vector3(0.2, 1.0, -1.9), 1.0, 1.1)
	for at in _ring(p, 6.5, 12):
		_scan(s, &"boulders", at - Vector3.UP * 0.2, rng.randf_range(1.0, 2.2), rng.randi() % 7)


func _roots(s: Sculpt, p: Vector3) -> void:
	s.stuff = B
	for k in 9:
		var a := TAU * k / 9.0
		var at := p + Vector3(cos(a), 0, sin(a)) * (4.4 + 2.6 * (k % 2))
		if _on_way(at, 0.0):
			continue
		s.tube([at + _flat(at, p) * 1.2 - Vector3.UP * 0.5, at + Vector3.UP * 2.5, at - _flat(at, p) + Vector3.UP * 7.0, p + Vector3.UP * 12.5], 0.95, 0.55, s.vary(WOOD, 0.2), 11)
		for i in 3:
			s.tube([at + Vector3.UP * 1.5, at + Vector3(rng.randf_range(-1.6, 1.6), 0.4, rng.randf_range(-1.6, 1.6)), at + Vector3(rng.randf_range(-3, 3), -0.3, rng.randf_range(-3, 3))], 0.35, 0.08, WOOD, 7)
	Scenery.fireflies(w, p + Vector3.UP * 3.0, Vector3(16, 5, 16), 40, Color("ffc46a"))
	Scenery.lamp(w, p + Vector3(0, 2.6, 0), AMBER, 4.0, 18.0, 0.6)


# ------------------------------------------------------------ the north: Noon, wind

## The way the waterfall faces: across the room, away from the paths.
func _fall(s: Sculpt, p: Vector3) -> void:
	var best := Vector3.ZERO
	var far := -1.0
	for k in 24:
		var d := Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0))
		var room := 99.0
		for way: Dictionary in w.ways:
			for q: Array in way.points:
				room = minf(room, Vector2(p.x + d.x * 10.0 - q[0], p.z + d.z * 10.0 - q[1]).length())
		if room > far:
			far = room
			best = d
	var side := best.cross(Vector3.UP)
	for k in 5:
		var at := p + best * 11.5 + side * (k - 2) * 5.0
		s.place(&"cliff_tall", 0, Transform3D(Basis(Vector3.UP, atan2(-best.x, -best.z)).scaled(Vector3(0.75, 1.15, 0.9)), at - Vector3.UP * 1.0))
	var falls := SurfaceTool.new()
	falls.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in 34:
		var x := (strand - 16.5) * 0.21 + rng.randf_range(-0.2, 0.2)
		var wide := rng.randf_range(0.12, 0.42)
		var out := rng.randf_range(0.0, 0.9)
		var ends := rng.randf_range(0.3, 4.0) if strand % 3 else 0.2
		var last := PackedVector3Array()
		for i in 13:
			var t := i / 12.0
			var y := lerpf(11.0, ends, t)
			var mid := p + best * (7.9 - out * 0.5 - 2.4 * sqrt(t)) + side * (x * (1.0 + t * 0.25)) + Vector3.UP * y
			var half := side * wide * (1.0 + 0.5 * sin(t * 11.0 + strand))
			var row := PackedVector3Array([mid - half, mid + half])
			if i > 0:
				for v: Vector3 in [last[0], last[1], row[0], last[1], row[1], row[0]]:
					falls.add_vertex(v)
			last = row
	falls.generate_normals()
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.5, 0.72, 0.74, 0.3)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.roughness = 0.08
	ice.emission_enabled = true
	ice.emission = Color(0.06, 0.13, 0.14)
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	w.call("_show_mesh", falls.commit(), ice)
	# Drops that never landed. They hang where they were.
	var drop := SphereMesh.new()
	drop.radius = 0.05
	drop.height = 0.13
	drop.radial_segments = 8
	drop.rings = 4
	var drops: Array[Transform3D] = []
	for k in 420:
		drops.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.5, 1.6)), p + best * rng.randf_range(0.5, 6.8) + side * rng.randfn(0, 2.4) + Vector3.UP * rng.randf_range(0.3, 7.0)))
	drop.material = ice
	Scenery.scatter(w, drop, drops, [], 60.0, 90.0)
	for at in _ring(p, 8.5, 12):
		_scan(s, &"boulders", at - Vector3.UP * 0.2, rng.randf_range(1.2, 2.4), rng.randi() % 7, Color("56624e", 0.5))


func _nessa(s: Sculpt, p: Vector3) -> void:
	s.stuff = Sculpt.Stuff.IRON
	var vane := p + Vector3(-7, 0, -6)
	s.tube([vane, vane + Vector3.UP * 9.0], 0.28, 0.12, IRON, 10)
	var tip := vane + Vector3.UP * 8.6
	var along := Vector3(0.9, 0.05, 0.4).normalized()
	var flat := along.cross(Vector3.UP).cross(along).normalized()
	s.tube([tip - along * 4.0, tip, tip + along * 4.6], 0.16, 0.04, Color("6d6254"), 8)
	for k in 70:
		var t := k / 70.0
		var at := tip + along * (t * 7.6 - 3.4)
		for side: float in [-1.0, 1.0]:
			s.tube([at, at - along * 1.3 + flat * side * 1.25 * sqrt(1.0 - t * 0.9)], 0.1, 0.05, Color("7d6c52"), 5)
	Scenery.block_round(w, 0.5, 9.0, vane)
	for at in _ring(p, 17.5, 15):
		var lean := Vector3(1.6, 0, 0.7)
		s.stuff = B
		s.tube([at - Vector3.UP * 0.4, at + Vector3.UP * 2.6 + lean * 0.4, at + Vector3.UP * 4.0 + lean * 1.6], 0.16, 0.04, WOOD, 6)
		s.tube([at + Vector3.UP * 2.6 + lean * 0.4, at + Vector3.UP * 3.0 + lean * 1.4], 0.08, 0.02, WOOD, 5)
	for k in 7:
		_crow(s, p + Vector3(cos(k * 0.9) * (8 + k), 7.0 + k * 1.1, sin(k * 0.9) * (8 + k)), -k * 52.0, 1.3)
	_boss(2, p, p + Vector3(6, 0, 12), 1.35)
	Scenery.lamp(w, p + Vector3(0, 6, 4), AMBER, 2.5, 18.0, 0.0)


func _hut(s: Sculpt, p: Vector3) -> void:
	for at in _ring(p, 7.0, 9):
		s.stuff = B
		s.tube([at, at + Vector3.UP * 1.9], 0.07, 0.06, WOOD, 6)
		s.tube([at + Vector3(-0.7, 1.9, 0), at + Vector3(0.7, 1.9, 0)], 0.05, 0.05, WOOD, 6)
		s.stuff = Sculpt.Stuff.ROPE
		s.tube([at + Vector3(0.3, 1.9, 0), at + Vector3(0.34, 1.2, 0.1)], 0.015, 0.015, Color("9a8a68"), 4)
	_crow(s, p + Vector3(2, 6.5, 3), 40.0, 1.2)
	_stilled(s, p + Vector3(4.5, 0, 1.5), 130.0, Color("4f4a3c"))


func _tree(s: Sculpt, p: Vector3) -> void:
	var trunk := p + Vector3(0, 0, -10)
	w.solids.append(Vector3(trunk.x, trunk.z, 9.2))
	# A stair winds up to the platform, where the whole sky map can be read.
	s.stuff = Sculpt.Stuff.PLANKS
	var steps := 150
	for i in steps:
		var a := PI * 0.5 + TAU * 2.75 * i / steps
		var y := 46.0 * i / steps
		var r := 6.7 - y * 0.016
		var out := Vector3(cos(a), 0, sin(a))
		s.box(Vector3(2.5, 0.16, 0.85), trunk + out * (r + 0.7) + Vector3.UP * (y + 0.1), s.vary(Color("6b5038"), 0.15), Vector3(0, -rad_to_deg(a), 0))
		if i % 4 == 0:
			s.tube([trunk + out * (r + 1.8) + Vector3.UP * y, trunk + out * (r + 1.8) + Vector3.UP * (y + 1.2)], 0.05, 0.05, WOOD, 5)
			s.tube([trunk + out * (r - 0.6) + Vector3.UP * (y - 1.6), trunk + out * (r + 1.6) + Vector3.UP * y], 0.13, 0.08, WOOD, 6)
		if i % 24 == 12:
			Scenery.lamp(w, trunk + out * (r + 1.8) + Vector3.UP * (y + 1.7), AMBER, 1.6, 8.0, 0.6)
	for ring in 30:
		var a := TAU * ring / 30.0
		s.box(Vector3(5.2, 0.24, 2.05), trunk + Vector3(cos(a), 0, sin(a)) * 7.9 + Vector3.UP * 46.2, s.vary(Color("6b5038"), 0.15), Vector3(0, -rad_to_deg(a), 0))
		s.tube([trunk + Vector3(cos(a), 0, sin(a)) * 10.5 + Vector3.UP * 46.2, trunk + Vector3(cos(a), 0, sin(a)) * 10.5 + Vector3.UP * 47.5], 0.07, 0.06, WOOD, 5)
	s.stuff = B
	for k in 11:
		var a := TAU * k / 11.0
		var out := Vector3(cos(a), 0, sin(a))
		s.tube([trunk + out * 4.5 + Vector3.UP * 5.0, trunk + out * 7.2 + Vector3.UP * 1.2, trunk + out * 11.0 - Vector3.UP * 0.6], 1.5, 0.3, WOOD, 9)
	for k in 9:
		var a := k * 2.4
		var high := 58.0 + k * 5.0
		var out := Vector3(cos(a), 0.35, sin(a))
		s.tube([trunk + Vector3.UP * high, trunk + Vector3.UP * high + out * 11.0, trunk + Vector3.UP * (high + 5.0) + out * 21.0], 1.4, 0.2, WOOD, 8)


func _wall(s: Sculpt, p: Vector3) -> void:
	# The estate wall, and the tree that fell on it and hasn't landed.
	for k in 15:
		var at := p + Vector3(k * 2.2 - 15.4, 0, 1.5)
		if _on_way(at, 0.4):
			continue
		at.y = w.ground_at(at.x, at.z)
		s.stuff = Sculpt.Stuff.STONE
		var high := rng.randf_range(2.2, 3.6)
		s.box(Vector3(2.25, high + 1.0, 0.8), at + Vector3.UP * (high * 0.5 - 0.5), s.vary(STONE, 0.18))
		s.box(Vector3(2.35, 0.25, 1.05), at + Vector3.UP * (high + 0.1), s.vary(STONE.darkened(0.2), 0.1))
	s.stuff = B
	s.tube([p + Vector3(-10, 6.2, 6), p + Vector3(0, 4.9, 0), p + Vector3(9, 4.2, -5)], 0.95, 0.5, WOOD, 11)
	for k in 9:
		var at := p + Vector3(2.0 + k * 0.9, 4.8 - k * 0.1, -1.0 - k * 0.5)
		s.tube([at, at + Vector3(rng.randf_range(0, 2), rng.randf_range(-2, 2.6), rng.randf_range(-2.5, 2.5))], 0.18, 0.02, WOOD, 5)
	s.stuff = Sculpt.Stuff.STONE
	for k in 16:
		s.box(Vector3(0.5, 0.35, 0.4) * rng.randf_range(0.6, 1.4), p + Vector3(rng.randf_range(-3, 3), rng.randf_range(1.8, 4.2), rng.randf_range(-1, 3)), s.vary(STONE, 0.2), Vector3(rng.randf() * 90, rng.randf() * 90, 0))


func _orchard(s: Sculpt, p: Vector3) -> void:
	for at in _ring(p, 22.0, 62, 0.8):
		var out := _flat(at, p)
		s.stuff = Sculpt.Stuff.STONE
		s.box(Vector3(2.4, 4.0, 0.8), at + Vector3.UP * 1.0, s.vary(STONE, 0.18), Vector3(0, rad_to_deg(atan2(out.x, out.z)), 0))
	var apple := SphereMesh.new()
	apple.radius = 0.1
	apple.height = 0.19
	apple.radial_segments = 10
	apple.rings = 6
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("b3261c")
	skin.roughness = 0.3
	apple.material = skin
	var apples: Array[Transform3D] = []
	for ix in range(-3, 4):
		for iz in range(-3, 4):
			var at := p + Vector3(ix * 5.6, 0, iz * 5.6)
			var far := Vector2(at.x - p.x, at.z - p.z).length()
			if far < 9.5 or far > 19.5 or _on_way(at, -0.6):
				continue
			s.tree(TREES, at - Vector3.UP * 0.2, rng.randf_range(5.0, 6.6), DARK, Color("8d4a1e"), 1.5)
			Scenery.block_round(w, 0.3, 4.0, at)
			w.solids.append(Vector3(at.x, at.z, 0.9))
			for k in 15:
				apples.append(Transform3D(Basis.IDENTITY, at + Vector3(rng.randfn(0, 1.3), rng.randf_range(0.25, 2.6), rng.randfn(0, 1.3))))
	Scenery.scatter(w, apple, apples, [], 60.0, 90.0)
	s.stuff = Sculpt.Stuff.WOOD
	for k in 3:
		var foot := p + Vector3(k * 9.0 - 9.0, 0, 9.5 - k * 9.5)
		for side: float in [-0.25, 0.25]:
			s.tube([foot + Vector3(side, 0, 0), foot + Vector3(side, 3.6, 1.1)], 0.045, 0.04, WOOD, 5)
		for r in 9:
			s.tube([foot + Vector3(-0.25, 0.4 * r + 0.2, 0.12 * r), foot + Vector3(0.25, 0.4 * r + 0.2, 0.12 * r)], 0.03, 0.03, WOOD, 4)
	_picker(s, p + Vector3(-6.5, 0, 4.5), 210.0)
	_picker(s, p + Vector3(7, 0, -4), 60.0)
	_boss(4, p, p + Vector3(-3, 0, 10), 1.6)
	Scenery.lamp(w, p + Vector3(0, 6, 4), AMBER, 3.0, 20.0, 0.0)


func _cider(s: Sculpt, p: Vector3) -> void:
	var at := p + Vector3(4.5, 0, 3.0)
	s.stuff = Sculpt.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.35, 3.4, 0.35), at + Vector3(side * 1.3, 1.7, 0), WOOD)
	s.box(Vector3(3.2, 0.45, 0.5), at + Vector3.UP * 3.2, WOOD)
	s.cyl(1.0, 1.0, 1.0, at + Vector3.UP * 0.5, Color("6b4a2e"), 14)
	s.cyl(0.9, 0.9, 0.2, at + Vector3.UP * 1.9, WOOD, 14)
	s.stuff = Sculpt.Stuff.IRON
	s.cyl(0.13, 0.13, 1.6, at + Vector3.UP * 2.0, IRON, 8)
	# It drips upward.
	Scenery.motes(w, at + Vector3.UP * 1.4, Vector3(1.6, 0.2, 1.6), 26, {"color": Color("e8a53c"), "travel": Vector3(0, 2.6, 0), "wander": 0.0, "life": 3.0, "size": Vector2(0.05, 0.1), "hard": 0.7, "far": 40.0})
	for k in 5:
		_scan(s, &"barrel", p + Vector3(-5.5 + k * 1.25, 0.4, 4.6 + 0.5 * sin(k * 3.0)), 1.15)
	_stilled(s, p + Vector3(2.0, 0, 4.2), 250.0, Color("6a4430"))


func _hives(s: Sculpt, p: Vector3) -> void:
	for at in _ring(p, 5.6, 11, 0.5):
		s.stuff = Sculpt.Stuff.WOOD
		s.box(Vector3(1.1, 0.1, 1.1), at + Vector3.UP * 0.75, WOOD)
		for k in 4:
			s.box(Vector3(0.09, 0.8, 0.09), at + Vector3(0.4 if k % 2 else -0.4, 0.36, 0.4 if k > 1 else -0.4), WOOD)
		s.stuff = Sculpt.Stuff.HAY
		s.lathe([Vector2(0.46, 0), Vector2(0.52, 0.22), Vector2(0.47, 0.52), Vector2(0.28, 0.8), Vector2(0.02, 0.92)], at + Vector3.UP * 0.8, Color("b08a45"), 16)
		s.ball(Vector3(0.09, 0.07, 0.04), at + Vector3(0, 0.95, 0) - _flat(at, p) * 0.5, Color("17110c"), 0.0, 1)
	# Bees that hang in the air.
	Scenery.motes(w, p + Vector3.UP * 1.6, Vector3(13, 2.6, 13), 260, {"color": Color("e0a02a"), "end": Color("e0a02a"), "travel": Vector3.ZERO, "wander": 0.02, "life": 60.0, "size": Vector2(0.03, 0.055), "hard": 0.9, "far": 45.0})


# ------------------------------------------------------------ the east: Dusk, ash

func _burnt(s: Sculpt, p: Vector3) -> void:
	s.stuff = B
	for at in _ring(p, 7.4, 17):
		var high := rng.randf_range(1.2, 4.2)
		s.tube([at - Vector3.UP * 0.3, at + Vector3(rng.randf_range(-0.3, 0.3), high, rng.randf_range(-0.3, 0.3))], 0.2, 0.06, Color("17120f"), 6)
	for k in 5:
		var at := p + Vector3(5.0 - k * 2.6, 0.2, 5.4)
		s.tube([at, at + Vector3(1.6, 0.9 + 0.3 * k, 1.5)], 0.16, 0.1, Color("17120f"), 6)
	Scenery.embers(w, p + Vector3(4, 0.4, 5))
	Scenery.smoke(w, p + Vector3(-3, 0.5, 5.5))
	_stilled(s, p + Vector3(-4.5, 0, 2.5), 60.0, Color("5b4740"))


func _kiln(s: Sculpt, p: Vector3) -> void:
	for at in _ring(p, 15.5, 9, 2.6):
		s.stuff = Sculpt.Stuff.PEAT
		s.ball(Vector3(3.0, 3.3, 3.0), at - Vector3.UP * 0.4, Color("2b211a"), 0.16, 3)
		s.stuff = B
		for k in 12:
			var a := TAU * k / 12.0
			s.tube([at + Vector3(cos(a), 0, sin(a)) * 3.1, at + Vector3(cos(a + 0.1), 0, sin(a + 0.1)) * 0.4 + Vector3.UP * 3.4], 0.16, 0.1, Color("231a14"), 5)
		Scenery.halo(w, at - _flat(at, p) * 2.9 + Vector3.UP * 0.7, Color("ff5b1a"), 1.3, 1.0)
		Scenery.smoke(w, at + Vector3.UP * 3.2, Color(0.3, 0.26, 0.25, 0.3), 7.0)
	for at in _ring(p, 11.0, 7, 1.5):
		for k in 7:
			s.stuff = B
			s.tube([at + Vector3(-1.2, 0.18 + 0.33 * floorf(k / 3.0), (k % 3) * 0.36), at + Vector3(1.2, 0.18 + 0.33 * floorf(k / 3.0), (k % 3) * 0.36)], 0.17, 0.16, s.vary(WOOD, 0.2), 7)
	_boss(3, p, p + Vector3(0, 0, 10), 1.35)
	Scenery.fire_light(w, p + Vector3(0, 3.5, 2.5), 6.0, 24.0)
	for k in 4:
		Scenery.embers(w, p + Vector3(cos(k * 1.6) * 2.0, 2.0 + k, sin(k * 1.6) * 2.0))
	for k in 3:
		s.fire(p + Vector3(k * 1.1 - 1.1, 4.6, 0.3 * k), 3.4, Color("ff8a36"))
	_cinder(s, p + Vector3(-8, 0, 4), 250.0)


func _ash(s: Sculpt, p: Vector3) -> void:
	s.stuff = Sculpt.Stuff.SAND
	for at in _ring(p, 7.5, 12, 0.5):
		s.ball(Vector3(2.2, 0.8, 1.8), at, Color("8a8580"), 0.2, 3)
	Scenery.motes(w, p + Vector3.UP * 3.0, Vector3(20, 6, 20), 420, {"color": Color(0.78, 0.76, 0.74, 0.9), "end": Color(0.78, 0.76, 0.74, 0.9), "travel": Vector3(0, -0.15, 0), "wander": 0.06, "life": 30.0, "size": Vector2(0.03, 0.08), "hard": 0.5, "far": 45.0})
	_cinder(s, p + Vector3(2.5, 0, 1.0), 20.0)
	_cinder(s, p + Vector3(-1.5, 0, -2.0), 80.0)
	Scenery.fire_light(w, p + Vector3.UP * 2.5, 3.5, 18.0)


func _blind(s: Sculpt, p: Vector3) -> void:
	for at in _ring(p, 6.6, 15, 0.3):
		s.stuff = Sculpt.Stuff.BONE
		for k in 4:
			var q := at + Vector3(rng.randfn(0, 0.5), 0, rng.randfn(0, 0.5))
			var high := rng.randf_range(0.25, 0.7)
			s.tube([q, q + Vector3.UP * high], 0.05, 0.035, Color("a8b7a0"), 6)
			s.lathe([Vector2(0.24, 0), Vector2(0.17, 0.1), Vector2(0.01, 0.16)], q + Vector3.UP * high, Color("6fd0bd"), 10)
			Scenery.halo(w, q + Vector3.UP * high, Color("58d8c0"), 0.5, 0.5)


func _under(s: Sculpt, p: Vector3) -> void:
	# The pool that still shows the lake as it was, with water in it.
	var pool := CylinderMesh.new()
	pool.top_radius = 4.6
	pool.bottom_radius = 4.6
	pool.height = 0.1
	var look := StandardMaterial3D.new()
	look.albedo_color = Color("0e3b45")
	look.roughness = 0.02
	look.metallic = 0.7
	look.emission_enabled = true
	look.emission = Color("2b8a8c")
	look.emission_energy_multiplier = 0.3
	pool.material = look
	var shown := MeshInstance3D.new()
	shown.mesh = pool
	w.add_child(shown)
	shown.position = p + Vector3.UP * 0.22
	s.stuff = Sculpt.Stuff.ROCK
	for k in 30:
		var a := TAU * k / 30.0
		s.ball(Vector3(0.7, 0.45, 0.6), p + Vector3(cos(a), 0, sin(a)) * 4.9 + Vector3.UP * 0.1, s.vary(Color("4d4a46"), 0.2), 0.2, 2, Vector3(0, k * 40.0, 0))
	for k in 26:
		var a := rng.randf() * TAU
		var at := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2, 12)
		s.tube([at + Vector3.UP * 12.5, at + Vector3.UP * rng.randf_range(6.5, 9.0)], 0.5, 0.03, Color("45413d"), 7)
	Scenery.lamp(w, p + Vector3.UP * 1.6, Color("58e0d2"), 5.0, 18.0, 0.0).light_specular = 0.0
	Scenery.fireflies(w, p + Vector3.UP * 2.5, Vector3(9, 4, 9), 50, Color("9ff2e0"))


# ------------------------------------------------------------ the south: Hush

func _wash(s: Sculpt, p: Vector3) -> void:
	for k in 3:
		var a := p + Vector3(-5.5, 0, k * 2.8 - 3.6)
		var b := a + Vector3(8.5, 0, 1.4)
		s.stuff = B
		for end: Vector3 in [a, b]:
			s.tube([end, end + Vector3.UP * 2.9], 0.09, 0.06, WOOD, 6)
		s.stuff = Sculpt.Stuff.ROPE
		s.tube([a + Vector3.UP * 2.8, (a + b) * 0.5 + Vector3.UP * 2.55, b + Vector3.UP * 2.8], 0.02, 0.02, Color("a89a7a"), 4)
		for i in 3:
			var u := 0.08 + i * 0.31
			_sheet(s, a.lerp(b, u) + Vector3.UP * 2.65, a.lerp(b, u + 0.24) + Vector3.UP * 2.65, rng.randf_range(1.0, 1.7), [Color("c9bda3"), Color("8e4a36"), Color("71808a")][(i + k) % 3])
	s.stuff = Sculpt.Stuff.STONE
	for k in 9:
		s.ball(Vector3(1.0, 0.16, 0.8), p + Vector3(rng.randf_range(-6, 6), 0.35, 5.0 + rng.randf_range(-1, 1.4)), s.vary(STONE, 0.2), 0.12, 2)
	_stilled(s, p + Vector3(2.0, 0, 5.4), 160.0, Color("54606a"))


func _hush(s: Sculpt, p: Vector3) -> void:
	# The well in the middle of the village.
	s.stuff = Sculpt.Stuff.STONE
	for k in 14:
		var a := TAU * k / 14.0
		for row in 3:
			s.box(Vector3(0.62, 0.34, 0.4), p + Vector3(cos(a), 0, sin(a)) * 1.25 + Vector3.UP * (0.17 + row * 0.34), s.vary(STONE, 0.2), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	s.stuff = Sculpt.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(0.2, 2.6, 0.2), p + Vector3(side * 1.3, 1.3, 0), WOOD)
		s.box(Vector3(3.4, 0.12, 1.3), p + Vector3(0, 2.75, side * 0.5), s.vary(WOOD, 0.2), Vector3(side * 32.0, 0, 0))
	Scenery.block_round(w, 1.5, 1.2, p)
	w.solids.append(Vector3(p.x, p.z, 2.0))
	var robes: Array[Color] = [Color("54606a"), Color("6a4430"), Color("5d5a3e"), Color("74605a"), Color("46404e")]
	var people := [[3.4, 2.6, 40], [-3.0, 3.4, 200], [-4.2, -2.0, 120], [4.6, -3.4, 300], [1.2, 5.6, 170], [-7.0, 0.8, 90], [6.6, 0.4, 260], [0.6, -5.0, 10], [-1.5, 7.8, 330], [8.0, -14.0, 150]]
	for i in people.size():
		_stilled(s, p + Vector3(people[i][0], 0, people[i][1]), people[i][2], robes[i % 5], 0.8 if i == 4 else 1.0)
	# The daughter, at a small table in the open, caught between two breaths.
	var at := p + Vector3(4.0, 0, 9.5)
	s.stuff = Sculpt.Stuff.WOOD
	s.cyl(0.62, 0.62, 0.07, at + Vector3.UP * 0.72, Color("7a5a3c"), 14)
	s.cyl(0.1, 0.16, 0.72, at, WOOD, 7)
	s.box(Vector3(0.5, 0.06, 0.5), at + Vector3(0, 0.46, 1.0), WOOD)
	s.box(Vector3(0.5, 0.9, 0.06), at + Vector3(0, 0.85, 1.25), WOOD)
	s.stuff = Sculpt.Stuff.CLOTH
	s.lathe([Vector2(0.3, 0.1), Vector2(0.26, 0.5), Vector2(0.15, 0.8), Vector2(0.17, 1.0), Vector2(0.06, 1.12)], at + Vector3(0, 0, 0.98), Color("d8cbb4"), 14)
	s.ball(Vector3(0.12, 0.15, 0.13), at + Vector3(0, 1.24, 0.94), Color("c9b49a"), 0.0, 3)
	s.ball(Vector3(0.14, 0.17, 0.12), at + Vector3(0, 1.26, 1.01), Color("6f2f1a"), 0.05, 2)
	for side: float in [-1.0, 1.0]:
		s.tube([at + Vector3(side * 0.15, 1.0, 0.95), at + Vector3(side * 0.24, 0.8, 0.7), at + Vector3(side * 0.1, 0.8, 0.45)], 0.055, 0.03, Color("d8cbb4"), 6)
	s.stuff = Sculpt.Stuff.WAX
	s.cyl(0.04, 0.04, 0.22, at + Vector3(0.2, 0.79, -0.1), Color("e7dcc0"), 7)
	s.fire(at + Vector3(0.2, 1.03, -0.1), 0.16, AMBER, 1.0)
	Scenery.lamp(w, at + Vector3(0.1, 1.5, -0.2), AMBER, 2.2, 7.0, 0.3)


func _mill(s: Sculpt, p: Vector3) -> void:
	# The wheel, stopped in the middle of a turn, with the last water still on it.
	var hub := p + Vector3(5.4, 2.9, -4.5)
	w.solids.append(Vector3(hub.x, hub.z, 3.6))
	s.stuff = Sculpt.Stuff.WOOD
	s.tube([hub - Vector3(2.0, 0, 0), hub + Vector3(1.4, 0, 0)], 0.22, 0.22, WOOD, 9)
	for k in 14:
		var a := TAU * k / 14.0 + 0.13
		var next := TAU * (k + 1) / 14.0 + 0.13
		var out := Vector3(0, sin(a), cos(a))
		var then := Vector3(0, sin(next), cos(next))
		for side: float in [-0.55, 0.55]:
			var x := Vector3(side, 0, 0)
			s.tube([hub + x + out * 3.0, hub + x + then * 3.0], 0.11, 0.11, s.vary(WOOD, 0.2), 6)
			if k % 2 == 0:
				s.tube([hub + x, hub + x + out * 3.0], 0.09, 0.08, WOOD, 6)
		s.box(Vector3(1.25, 0.08, 0.75), hub + out * 3.05, s.vary(Color("5d452f"), 0.2), Vector3(-rad_to_deg(a), 0, 0))
	Scenery.motes(w, hub + Vector3(0, -0.5, 1.5), Vector3(1.5, 5, 3.5), 90, {"color": Color(0.7, 0.88, 0.9, 0.8), "end": Color(0.7, 0.88, 0.9, 0.8), "travel": Vector3.ZERO, "wander": 0.01, "life": 60.0, "size": Vector2(0.04, 0.09), "hard": 0.7, "far": 45.0})
	_stilled(s, p + Vector3(-3.5, 0, 2.6), 220.0, Color("5d5a3e"))


# ------------------------------------------------------------ the lake

func _lakeside(s: Sculpt, p: Vector3, jetty: bool) -> void:
	var inwards := -_flat(p, Vector3.ZERO)
	var side := inwards.cross(Vector3.UP)
	for k in 14:
		var at := p + side * rng.randf_range(-7, 7) + inwards * rng.randf_range(3.5, 6.5)
		at.y = w.ground_at(at.x, at.z)
		for i in 6:
			s.blade(at + Vector3(rng.randfn(0, 0.3), 0, rng.randfn(0, 0.3)), rng.randf_range(1.0, 2.0), 0.03, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), Color("9a7a3e"), 3)
	if not jetty:
		return
	s.stuff = Sculpt.Stuff.PLANKS
	var foot := Vector3(p.x, 0, p.z).normalized() * 31.0
	foot.y = -9.0
	var run := foot - p
	var count := int(run.length() / 0.55)
	for i in count:
		var at := p + run * (float(i) / count)
		at.y = w.ground_at(at.x, at.z) + 0.1
		s.box(Vector3(3.4, 0.12, 0.46), at, s.vary(Color("6a5440"), 0.22), Vector3(0, rad_to_deg(atan2(inwards.x, inwards.z)) + rng.randf_range(-3, 3), 0))
		if i % 7 == 0:
			for e: float in [-1.0, 1.0]:
				s.tube([at + side * e * 1.8 - Vector3.UP, at + side * e * 1.8 + Vector3.UP * 1.5], 0.13, 0.1, WOOD, 6)
	Scenery.lamp(w, p + side * 2.2 + Vector3.UP * 2.4, AMBER, 2.0, 10.0, 0.6)


func _lake() -> void:
	var s := Sculpt.new(404)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		CourtProps.round_boat(s, Vector3(cos(a) * 27.0, -9.1, sin(a) * 27.0), rng.randf() * 360.0, rng.randf_range(5.0, 7.5), Color("6e5a48"), true, Vector2(rng.randf_range(-5, 5), rng.randf_range(-16, 16)))
	# The cracked bed: thin dark seams between dried plates.
	s.stuff = Sculpt.Stuff.PEAT
	for k in 260:
		var at := Vector3(rng.randf_range(-33, 33), -8.99, rng.randf_range(-33, 33))
		if Vector2(at.x, at.z).length() > 33.0:
			continue
		var turn := rng.randf() * TAU
		var bend := turn + rng.randf_range(-0.9, 0.9)
		var mid := at + Vector3(cos(turn), 0, sin(turn)) * rng.randf_range(1, 2.4)
		s.tube([at, mid, mid + Vector3(cos(bend), 0, sin(bend)) * rng.randf_range(1, 2.4)], 0.07, 0.02, Color("1b1713"), 4)
	s.commit(w)


# ------------------------------------------------------------ everywhere

func _lanes() -> void:
	var s := Sculpt.new(17)
	for way: Dictionary in w.ways:
		var pts: Array = way.points
		for i in range(4, pts.size() - 4):
			var at := Vector3(pts[i][0], pts[i][2], pts[i][1])
			var along := Vector3(pts[i + 1][0] - pts[i - 1][0], 0, pts[i + 1][1] - pts[i - 1][1]).normalized()
			var side := along.cross(Vector3.UP)
			var half := float(way.width) * 0.5
			if way.kind == "thorn":
				for e: float in [-1.0, 1.0]:
					var foot := at + side * e * (half + 0.5)
					_briar(s, [foot, foot + Vector3.UP * 2.4 + side * e * 0.5, foot + Vector3.UP * rng.randf_range(3.5, 5.0) - side * e * 1.6 + along, foot + Vector3.UP * 3.0 - side * e * rng.randf_range(1.8, 3.2) + along * 2.2], rng.randf_range(0.1, 0.2))
			elif way.kind == "sunken" and i % 6 == 0:
				# Roots that cross the lane from bank to bank.
				var far := half + 2.6
				var a := at - side * far
				var b := at + side * far + along * rng.randf_range(-3, 3)
				a.y = w.ground_at(a.x, a.z)
				b.y = w.ground_at(b.x, b.z)
				s.stuff = B
				s.tube([a - side - Vector3.UP * 0.5, a + side * 1.4 + Vector3.UP * rng.randf_range(0.0, 0.9), at + Vector3.UP * rng.randf_range(4.2, 5.6), b - side * 1.2 + Vector3.UP * 0.4, b + side - Vector3.UP * 0.5], 0.34, 0.16, s.vary(WOOD, 0.25), 8)
			elif way.kind == "ridge" and i % 9 == 0:
				_crow(s, at + Vector3.UP * rng.randf_range(7, 13) + side * rng.randf_range(-5, 5), rng.randf() * 360.0)
	_cave_mouths(s)
	s.commit(w)


## Rocks and hanging roots that hide the edge of each cave's roof.
func _cave_mouths(s: Sculpt) -> void:
	for whole: Dictionary in w.ways:
		if whole.kind != "cave":
			continue
		var pts: Array = (w.call("_between_rooms", whole) as Dictionary).points
		for end: int in [0, pts.size() - 1]:
			var room: String = whole.from if end == 0 else whole.to
			if w.places[room].kind == "cave":
				continue
			var inner: Array = pts[1 if end == 0 else end - 1]
			var at := Vector3(pts[end][0], pts[end][2], pts[end][1])
			var out := (at - Vector3(inner[0], inner[2], inner[1])).normalized()
			var side := out.cross(Vector3.UP).normalized()
			for k in 13:
				var a := PI * k / 12.0
				var rock := at + side * cos(a) * 6.7 + Vector3.UP * (0.6 + sin(a) * 7.4) - out * rng.randf_range(0.0, 1.0)
				s.place(&"crags", rng.randi() % 6, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, a - PI * 0.5)).scaled(Vector3.ONE * rng.randf_range(1.5, 2.1)), rock - Vector3.UP * 1.2))
				if k > 1 and k < 11:
					s.stuff = B
					var from := at + side * cos(a) * 5.0 + Vector3.UP * (2.0 + sin(a) * 4.7) + out * 0.9
					s.tube([from + Vector3.UP * 1.4, from, from - Vector3.UP * rng.randf_range(0.5, 2.0) + side * rng.randf_range(-0.3, 0.3)], 0.14, 0.01, WOOD, 5)


## Ferns, stones, logs, roots and fallen leaves beside every path.
func _banks() -> void:
	var ferns: Array[Array] = [[], [], [], []]
	var rocks: Array[Array] = [[], [], [], [], [], [], []]
	var roots: Array = []
	var logs: Array = []
	var leaves: Array[Transform3D] = []
	var half_map: float = w.HALF - 6.0
	for k in 190000:
		var x := rng.randf_range(-half_map, half_map)
		var z := rng.randf_range(-half_map, half_map)
		var away: float = w.edge_at(x, z)
		if away > 6.0 or Vector2(x, z).length() < 36.0:
			continue
		var at := Vector3(x, w.ground_at(x, z), z)
		var nx: float = w.ground_at(x - 0.8, z) - w.ground_at(x + 0.8, z)
		var nz: float = w.ground_at(x, z - 0.8) - w.ground_at(x, z + 0.8)
		var up := Vector3(nx, 1.6, nz).normalized()
		var lie := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)
		var pick := rng.randf()
		if away < 0.4:
			if pick < 0.42:
				leaves.append(Transform3D(lie.scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), at + up * 0.03))
		elif pick < 0.16:
			leaves.append(Transform3D(lie, at + up * 0.03))
		elif pick < 0.56:
			ferns[2 + rng.randi() % 2].append(Transform3D(Basis(Quaternion(Vector3.UP, up.lerp(Vector3.UP, 0.6).normalized())) * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(2.0, 4.6)), at))
		elif pick < 0.66:
			rocks[rng.randi() % 7].append(Transform3D(lie.scaled(Vector3.ONE * rng.randf_range(0.5, 1.9)), at - up * 0.15))
		elif pick < 0.69 and away > 1.0:
			roots.append(Transform3D(lie.scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), at - up * 0.1))
		elif pick < 0.705 and away > 2.0:
			logs.append(Transform3D(lie.scaled(Vector3.ONE * rng.randf_range(0.9, 1.6)), at - up * 0.1))
	for i in 4:
		_many(&"fern", i, ferns[i], Color(0.62, 0.34, 0.1, 0.62), 42.0)
	for i in 7:
		_many(&"boulders", i, rocks[i], Color(0.33, 0.36, 0.24, 0.35), 48.0)
	_many(&"roots", 0, roots, Color(0.29, 0.21, 0.15, 0.3), 70.0)
	_many(&"log", 0, logs, Color(0.3, 0.27, 0.16, 0.3), 70.0)
	Scenery.scatter(w, _leaf_patch(), leaves, [], 24.0, 46.0)


## One scanned piece, many times, in blocks of 24 m so far blocks aren't drawn.
func _many(what: StringName, part: int, spots: Array, tint: Color, far: float) -> void:
	var blocks: Dictionary[Vector2i, Array] = {}
	for t: Transform3D in spots:
		var key := Vector2i(floori(t.origin.x / 24.0), floori(t.origin.z / 24.0))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(t)
	var shapes := Sculpt.parts(what)
	for key in blocks:
		var middle := Vector3((key.x + 0.5) * 24.0, 0, (key.y + 0.5) * 24.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shapes[part % shapes.size()]
		mm.instance_count = blocks[key].size()
		for i in blocks[key].size():
			var t: Transform3D = blocks[key][i]
			mm.set_instance_transform(i, Transform3D(t.basis, t.origin - middle))
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = mm
		shown.material_override = Sculpt.model_material(what, 0.0)
		shown.set_instance_shader_parameter(&"colour", tint)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.visibility_range_end = far
		w.add_child(shown)
		shown.position = middle


## A metre and a half of fallen leaves, each one folded a little.
func _leaf_patch() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tints: Array[Color] = [Color("c2571a"), Color("d98a26"), Color("8e2f16"), Color("e0aa3c"), Color("6f3a1c")]
	for i in 46:
		var at := Vector3(rng.randfn(0, 0.55), rng.randf_range(0.0, 0.05), rng.randfn(0, 0.55))
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * rng.randf_range(0.07, 0.13))
		st.set_color(tints[rng.randi() % 5].srgb_to_linear())
		st.set_normal(b.y.normalized())
		for v: Vector3 in [Vector3(-1, 0, 0), Vector3(0, 0.25, 0.62), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0.25, -0.62)]:
			st.add_vertex(at + b * v)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.roughness = 0.8
	st.set_material(look)
	return st.commit()


## The Widow's cellar from ChatGPT's trial, and the Widow.
func _cellar() -> void:
	var room := Node3D.new()
	w.add_child(room)
	room.position = CELLAR
	Grove.cellar(room)
	_boss(0, CELLAR + Vector3(0, 0, -4), CELLAR + Vector3(0, 0, 8), 1.7)
