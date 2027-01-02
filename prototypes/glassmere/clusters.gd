class_name GlassmereClusters
extends RefCounted
## Groups of things beside every path and round every place (specs/glassmere/living-forest.md LF5 to LF9).
## One big thing, a few middle ones, many small ones close to it, then bare ground until the next.
## Looks only: everything stands outside the floor you walk on.

const Palette := preload("res://tools/creative/palette.gd")
const B := Sculpt.Stuff.BARK
const WOOD := Color("4b372a")
const MOSS := Color(0.24, 0.31, 0.13, 0.5)
const DAMP := Color("211a13")
const FAR := 46.0
## Which quarter a way or place belongs to, by the nearer end: what people and animals left there (LF8).
const LEFT_BEHIND := {
	&"west": ["Stag skull", "Scattered bones", "Skull cairn", "Lost pilgrim skeleton"],
	&"north": ["Broken cart wheel", "Pilgrim bag", "Crab pot", "Open book"],
	&"east": ["Oak barrel", "Barrel on its side", "Baker basket", "Market handcart", "Broken cart wheel", "Flour bags"],
	&"south": ["Wash tub", "Mended boots", "Candle stubs", "Soup kettle", "Rope bucket", "Bottle cluster"],
}
const QUARTER := {
	"gate": &"south", "stones": &"west", "mile": &"south", "drift": &"west", "thorn": &"west", "hart": &"west", "ford": &"west",
	"roots": &"west", "fall": &"west", "nessa": &"north", "hut": &"north", "tree": &"north", "wall": &"north", "orchard": &"east",
	"cider": &"east", "hives": &"east", "burnt": &"east", "kiln": &"east", "ash": &"east", "blind": &"south", "under": &"south",
	"wash": &"south", "hush": &"south", "mill": &"south",
}

var w: Node3D
var d: GlassmereDressing
var rng := RandomNumberGenerator.new()
var s: Sculpt
## Middle of every cluster and what it is, for the test.
var made: Array[Dictionary] = []
var _scans: Dictionary[String, Array] = {}
var _props: Dictionary[String, Array] = {}


func _init(forest: Node3D, dressing: GlassmereDressing) -> void:
	w = forest
	d = dressing
	rng.seed = 515


func strew() -> void:
	s = Sculpt.new(616)
	for way: Dictionary in w.ways:
		if way.kind != "jetty":
			_along(way)
	for id: String in w.places:
		_round(id)
	s.commit(w)
	for key in _scans:
		var tint: Color = Color(0.62, 0.34, 0.1, 0.62) if key.begins_with("fern") else (MOSS if key.begins_with("boulders") or key.begins_with("crags") else Color(0.27, 0.24, 0.15, 0.35))
		d._many(StringName(key.get_slice("/", 0)), int(key.get_slice("/", 1)), _scans[key], tint, FAR if key.begins_with("fern") else 62.0)
	for key in _props:
		_place_props(key, _props[key])


func _floor(at: Vector3, sink: float = 0.0) -> Vector3:
	return Vector3(at.x, w.ground_at(at.x, at.z) - sink, at.z)


func _lie(at: Vector3) -> Basis:
	var nx: float = w.ground_at(at.x - 0.6, at.z) - w.ground_at(at.x + 0.6, at.z)
	var nz: float = w.ground_at(at.x, at.z - 0.6) - w.ground_at(at.x, at.z + 0.6)
	return Basis(Quaternion(Vector3.UP, Vector3(nx, 1.2, nz).normalized()))


func _scan(what: String, part: int, at: Vector3, size: float, sink: float = 0.1, turn: float = INF) -> void:
	var key := "%s/%d" % [what, part]
	if not _scans.has(key):
		_scans[key] = []
	var b := _lie(at) * Basis(Vector3.UP, rng.randf() * TAU if turn == INF else turn)
	_scans[key].append(Transform3D(b.scaled(Vector3.ONE * size), _floor(at, sink * size)))


func _along(way: Dictionary) -> void:
	var pts: Array = way.points
	var gone := rng.randf_range(4.0, 9.0)
	var side_now := 1.0
	var last := ""
	for i in range(1, pts.size() - 1):
		var a := Vector3(pts[i - 1][0], pts[i - 1][2], pts[i - 1][1])
		var b := Vector3(pts[i][0], pts[i][2], pts[i][1])
		gone -= a.distance_to(b)
		if gone > 0.0 or _in_room(b):
			continue
		# Uneven gaps: sometimes two close together, sometimes a long bare stretch (LF6).
		gone = rng.randf_range(4.0, 8.0) if rng.randf() < 0.45 else rng.randf_range(12.0, 20.0)
		side_now = -side_now if rng.randf() < 0.7 else side_now
		var along := (b - a).normalized()
		var side := along.cross(Vector3.UP).normalized() * side_now
		var at := b + side * (float(way.width) * 0.5 + 0.75)
		var kinds := _kinds(way.kind)
		kinds.erase(last)
		last = kinds[rng.randi() % kinds.size()]
		_one(last, at, along, -side, QUARTER.get(way.from, QUARTER.get(way.to, &"south")))


func _in_room(at: Vector3) -> bool:
	for id: String in w.places:
		if Vector2(at.x - w.places[id].x, at.z - w.places[id].z).length() < float(w.places[id].radius) + 1.0:
			return true
	return false


func _kinds(way_kind: String) -> Array:
	match way_kind:
		"creek":
			return ["shore", "deadfall", "shore_big"]
		"cave":
			return ["spikes", "glow", "rubble"]
		"ridge":
			return ["rocks", "snag", "lost"]
		"thorn":
			return ["rocks", "lost", "stump"]
	return ["deadfall", "rocks", "stump", "upturned", "lost", "ferns", "snag"]


## Round a place: up to four clusters near the wall, and never where a path comes in.
func _round(id: String) -> void:
	var p: Dictionary = w.places[id]
	if p.kind in ["boss", "jetty"] or id == "gate":
		return
	var room: float = p.radius
	var last := ""
	var quarter: StringName = QUARTER.get(id, &"south")
	for k in (3 if p.kind == "shore" else 5):
		var a := k * 1.38 + float(p.x)
		var at := Vector3(p.x, p.y, p.z) + Vector3(cos(a), 0, sin(a)) * (room + 0.4)
		if d._on_way(at, 2.4) or _blocked(at):
			continue
		var kinds := ["spikes", "glow", "rubble"] if p.kind == "cave" else ["lost", "stump", "rocks", "ferns", "lost"]
		kinds.erase(last)
		last = kinds[rng.randi() % kinds.size()]
		var inwards := (Vector3(p.x, 0, p.z) - Vector3(at.x, 0, at.z)).normalized()
		_one(last, at, inwards.cross(Vector3.UP), inwards, quarter)


func _blocked(at: Vector3) -> bool:
	for solid: Vector3 in w.solids:
		if Vector2(at.x - solid.x, at.z - solid.y).length() < solid.z + 1.5:
			return true
	return false


## `along` runs with the path, `inwards` points at it.
func _one(kind: String, at: Vector3, along: Vector3, inwards: Vector3, quarter: StringName) -> void:
	at = _floor(at)
	made.append({"kind": kind, "at": at})
	_damp(at, 1.7)
	match kind:
		"deadfall":
			_scan("log", 0, at - inwards * 0.5, rng.randf_range(2.0, 2.9), 0.05, atan2(along.x, along.z) + PI * 0.5 + rng.randf_range(-0.4, 0.4))
			_middle("fern", at, 3, 1.9, 2.2)
			_scan("boulders", rng.randi() % 7, at + along * 1.8, rng.randf_range(0.9, 1.3))
			_mushrooms(at + inwards * 0.35, 9, Color("c9a06a"))
		"rocks":
			_scan("crags", rng.randi() % 6, at - inwards * 0.9, rng.randf_range(0.8, 1.25), 0.3)
			_middle("boulders", at, 3, 1.5, 0.9)
			_middle("fern", at, 2, 1.8, 2.4)
			_pebbles(at + inwards * 0.3, 14, 1.3)
		"stump":
			_scan("stump", 0, at - inwards * 0.3, rng.randf_range(1.5, 2.3), 0.05)
			_middle("roots", at, 2, 1.0, 0.9)
			_middle("fern", at, 2, 1.5, 1.9)
			_mushrooms(at + inwards * 0.4, 13, Color("a5532c"))
		"upturned":
			_upturned(at - inwards * 1.1, along)
			_middle("boulders", at, 3, 1.4, 0.7)
			_pebbles(at, 16, 1.6)
		"snag":
			_snag(at - inwards * 0.7)
			_middle("log", at, 1, 1.2, 1.0)
			_middle("fern", at, 3, 1.4, 2.0)
			_chips(at, 10)
		"ferns":
			_middle("fern", at - inwards * 0.4, 5, 1.5, 3.4)
			_middle("boulders", at, 2, 1.2, 0.6)
			_mushrooms(at + inwards * 0.5, 6, Color("d8c8a0"))
		"lost":
			_lost(at, along, inwards, quarter)
		"shore", "shore_big":
			if kind == "shore_big":
				_scan("boulders", rng.randi() % 7, at - inwards * 0.3, rng.randf_range(2.1, 3.0), 0.25)
			else:
				_scan("driftwood", 0, at + inwards * 0.2, rng.randf_range(1.0, 1.6), 0.02)
			_middle("boulders", at + inwards * 0.5, 4, 1.4, 0.8)
			_reeds(at + inwards * 0.5 + along * 1.1, 16)
			_pebbles(at + inwards * 0.9, 20, 1.5)
		"spikes":
			for i in 7:
				var far := 0.0 if i == 0 else rng.randf_range(0.5, 1.5)
				var p := at - inwards * 0.2 + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * far
				s.stuff = Sculpt.Stuff.ROCK
				var tall := rng.randf_range(1.5, 2.4) if i == 0 else rng.randf_range(0.25, 0.9)
				p = _floor(p, 0.15)
				s.tube([p, p + Vector3(0.04, tall * 0.5, 0.02), p + Vector3(0, tall, 0)], 0.16 + tall * 0.13, 0.02, s.vary(Color("6b645a"), 0.15), 9)
			_pebbles(at, 12, 1.3)
		"glow":
			_scan("boulders", rng.randi() % 7, at - inwards * 0.4, rng.randf_range(1.3, 1.9))
			_middle("boulders", at, 2, 1.1, 0.6)
			_mushrooms(at + inwards * 0.3, 16, Color("bfe6d8"), true)
		"rubble":
			_scan("crags", rng.randi() % 6, at - inwards * 0.7, rng.randf_range(0.7, 1.0), 0.2)
			_middle("boulders", at, 4, 1.3, 0.8)
			_pebbles(at + inwards * 0.3, 20, 1.7)


func _middle(what: String, at: Vector3, count: int, far: float, size: float) -> void:
	var parts: int = {"boulders": 7, "fern": 4}.get(what, 1)
	for i in count:
		var a := i * TAU / count + rng.randf()
		var p := at + Vector3(cos(a), 0, sin(a)) * far * rng.randf_range(0.5, 1.0)
		if w.edge_at(p.x, p.z) < -0.4:
			p = at
		_scan(what, rng.randi() % parts if what != "fern" else 2 + rng.randi() % 2, p, size * rng.randf_range(0.7, 1.25), 0.12)


## Dark wet soil under everything that has stood a while (LF1).
func _damp(at: Vector3, wide: float) -> void:
	s.stuff = Sculpt.Stuff.PEAT
	for i in 5:
		var a := i * 1.3 + at.x
		var p := _floor(at + Vector3(cos(a), 0, sin(a)) * wide * 0.45 * minf(1.0, i))
		s.begin(p)
		s.pen = Transform3D(_lie(p), p)
		s.ball(Vector3(wide * 0.5, 0.045, wide * rng.randf_range(0.3, 0.5)), Vector3.ZERO, DAMP, 0.25, 1, Vector3(0, a * 60.0, 0))
		s.end()


func _pebbles(at: Vector3, count: int, far: float) -> void:
	s.stuff = Sculpt.Stuff.ROCK
	for i in count:
		# Most of them close to the big one.
		var a := i * 2.4
		var p := _floor(at + Vector3(cos(a), 0, sin(a)) * far * pow(rng.randf(), 1.6))
		var r := rng.randf_range(0.03, 0.11)
		s.ball(Vector3(r * 1.3, r * 0.7, r), p, s.vary(Color("716a5f"), 0.25), 0.2, 0, Vector3(0, a * 50.0, 0))


func _mushrooms(at: Vector3, count: int, color: Color, lit: bool = false) -> void:
	for i in count:
		var a := i * 2.4
		var p := _floor(at + Vector3(cos(a), 0, sin(a)) * 0.1 * sqrt(i) * 1.6)
		var tall := rng.randf_range(0.06, 0.2) * (1.5 if lit else 1.0)
		var lean := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
		s.stuff = Sculpt.Stuff.WAX
		s.tube([p, p + Vector3.UP * tall + lean], tall * 0.13, tall * 0.1, Color("d6c9a8"), 5)
		if lit:
			s.layer = Sculpt.Layer.GLOW
		s.ball(Vector3(tall * 0.5, tall * 0.26, tall * 0.5), p + Vector3.UP * tall + lean, s.vary(color * (0.5 if lit else 1.0), 0.15), 0.0, 1)
		s.layer = Sculpt.Layer.SOLID


func _reeds(at: Vector3, count: int) -> void:
	for i in count:
		var p := _floor(at + Vector3(rng.randfn(0, 0.35), 0, rng.randfn(0, 0.35)))
		s.blade(p, rng.randf_range(0.9, 1.9), 0.025, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), s.vary(Color("a08244"), 0.2), 3)
		if i % 5 == 0:
			s.stuff = Sculpt.Stuff.BARK
			s.tube([p, p + Vector3(0.05, 1.7, 0)], 0.012, 0.01, Color("8a7040"), 4)
			s.tube([p + Vector3(0.05, 1.45, 0), p + Vector3(0.05, 1.7, 0)], 0.035, 0.03, Color("4a2c19"), 6)


func _chips(at: Vector3, count: int) -> void:
	s.stuff = Sculpt.Stuff.WOOD
	for i in count:
		var p := _floor(at + Vector3(rng.randfn(0, 0.7), 0, rng.randfn(0, 0.7)))
		s.box(Vector3(rng.randf_range(0.08, 0.3), 0.025, 0.06), p + Vector3.UP * 0.015, s.vary(Color("9b7a52"), 0.2), Vector3(rng.randf_range(-12, 12), rng.randf() * 360.0, 0))


## A dead trunk that still stands, hollow, its top broken off.
func _snag(at: Vector3) -> void:
	at = _floor(at, 0.5)
	s.stuff = B
	var tall := rng.randf_range(4.5, 8.0)
	var lean := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
	s.tube([at, at + lean * 0.3 + Vector3.UP * tall * 0.4, at + lean + Vector3.UP * tall], 0.5, 0.24, Color("5d5044"), 11)
	for i in 4:
		var h := tall * rng.randf_range(0.45, 0.9)
		var root := at + lean * (h / tall) + Vector3.UP * h
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0.35, sin(a)) * rng.randf_range(0.7, 1.7)
		s.tube([root, root + out * 0.6, root + out + Vector3.UP * 0.25], 0.11, 0.015, Color("5d5044"), 6)
	for i in 6:
		var a := i * 1.05
		var root := at + lean + Vector3(cos(a) * 0.19, tall - 0.1, sin(a) * 0.19)
		s.tube([root, root + Vector3(cos(a) * 0.05, rng.randf_range(0.2, 0.9), sin(a) * 0.05)], 0.07, 0.004, Color("937654"), 4)
	# Shelf fungus up one side.
	s.stuff = Sculpt.Stuff.WAX
	for i in 6:
		var h := 0.7 + i * 0.34
		s.ball(Vector3(0.2, 0.045, 0.16), at + lean * (h / tall) + Vector3(0.42, h, 0.05 * sin(i * 2.0)), s.vary(Color("b98a55"), 0.2), 0.05, 1)


## A tree the wind tore out, standing on the edge of its own roots.
func _upturned(at: Vector3, along: Vector3) -> void:
	at = _floor(at)
	s.stuff = Sculpt.Stuff.PEAT
	var up := Vector3.UP
	s.ball(Vector3(0.45, 1.35, 1.35), at + up * 1.0, Color("2f2419"), 0.28, 2, Vector3(0, rad_to_deg(atan2(-along.z, along.x)), 0))
	s.stuff = B
	var side := along.cross(up).normalized()
	for i in 15:
		var a := i * TAU / 15.0
		var ring := up * sin(a) + side * cos(a)
		var root := at + up * 1.0 + ring * 0.5 + along * 0.2
		var tip := at + up * 1.0 + ring * rng.randf_range(1.6, 2.5) + along * rng.randf_range(0.3, 0.9)
		if tip.y > w.ground_at(tip.x, tip.z) - 0.3:
			s.tube([root, root.lerp(tip, 0.55) + Vector3(0, rng.randf_range(-0.2, 0.2), 0), tip], 0.14, 0.012, s.vary(WOOD, 0.25), 6)
	var end := at - along * rng.randf_range(6.0, 9.0)
	s.tube([at + up * 1.0, at - along * 3.0 + up * 0.75, Vector3(end.x, w.ground_at(end.x, end.z) + 0.25, end.z)], 0.5, 0.25, WOOD, 11)


## What someone left behind, half grown over (LF8).
func _lost(at: Vector3, along: Vector3, inwards: Vector3, quarter: StringName) -> void:
	var things: Array = LEFT_BEHIND[quarter]
	var first := rng.randi() % things.size()
	for i in 2:
		var key: String = things[(first + i) % things.size()]
		var p := at + along * (i * 1.25 - 0.4) - inwards * (0.1 + 0.3 * i)
		if not _props.has(key):
			_props[key] = []
		var b := _lie(p) * Basis(Vector3.UP, atan2(inwards.x, inwards.z) + rng.randf_range(-0.9, 0.9))
		_props[key].append(Transform3D(b, _floor(p, 0.04)))
	_middle("fern", at - inwards * 0.7, 3, 1.2, 2.3)
	_scan("boulders", rng.randi() % 7, at - along * 1.3, rng.randf_range(0.6, 1.1))
	if quarter == &"north":
		# Feathers of the lost birds, stuck in the ground like pens.
		for i in 7:
			var p := _floor(at + Vector3(rng.randfn(0, 0.5), 0, rng.randfn(0, 0.5)))
			s.blade(p, rng.randf_range(0.25, 0.5), 0.05, Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)), Color("26222a"), 3)
	elif quarter == &"east":
		s.stuff = Sculpt.Stuff.WAX
		for i in 9:
			s.ball(Vector3.ONE * 0.06, _floor(at + inwards * 0.3 + Vector3(rng.randfn(0, 0.45), 0, rng.randfn(0, 0.45)), -0.045), s.vary(Color("8e2a1c"), 0.2), 0.03, 1)
	else:
		_pebbles(at, 9, 1.0)


## Forge's pieces, each drawn many times.
func _place_props(key: String, spots: Array) -> void:
	var holder := Node3D.new()
	w.add_child(holder)
	var piece := Palette.build(key, holder)
	for m: MeshInstance3D in [piece] + piece.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.visibility_range_begin > 0.0 or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var local := Transform3D.IDENTITY
		var up: Node = m
		while up != holder:
			local = (up as Node3D).transform * local
			up = up.get_parent()
		for t: Transform3D in spots:
			var copy := MeshInstance3D.new()
			copy.mesh = m.mesh
			copy.material_override = m.material_override
			var dye: Variant = m.get_instance_shader_parameter(&"colour")
			if dye != null:
				copy.set_instance_shader_parameter(&"colour", dye)
			copy.visibility_range_end = FAR
			copy.transform = t * local
			w.add_child(copy)
	holder.queue_free()
