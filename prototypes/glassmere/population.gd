class_name GlassmerePopulation
extends RefCounted
## Puts the packs and patrols of data/dungeons/glassmere/forest_life.tres into the rough forest.

var w: Node3D
var life := ForestLife.load_default()
var packs: Array[ForestPack] = []
## Where every pack that doesn't patrol stands.
var posts: Array[Vector3] = []


func _init(forest: Node3D) -> void:
	w = forest


func plan() -> void:
	for p in life.packs:
		posts.append(_post(p))


func _post(p: Dictionary) -> Vector3:
	if p.has("way"):
		var way := _way(p.way[0], p.way[1])
		return way[way.size() / 2]
	return free_spot(p.place, 0.45)


## A place to stand in a room, this far out from the middle (0 to 1).
func free_spot(id: String, out: float) -> Vector3:
	var at: Vector3 = w.spot(id)
	var r: float = w.places[id].radius
	# Off the middle, where the landmark is, and out of anything solid.
	for turn in 24:
		var try := at + Vector3(cos(turn * 2.4), 0, sin(turn * 2.4)) * r * out
		if _is_free(try, 1.6):
			return Vector3(try.x, w.ground_at(try.x, try.z), try.z)
	return at


func _is_free(at: Vector3, room: float) -> bool:
	if w.edge_at(at.x, at.z) > -1.2:
		return false
	for s: Vector3 in w.solids:
		if Vector2(at.x - s.x, at.z - s.y).length() < s.z + room:
			return false
	return true


func _way(a: String, b: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for way: Dictionary in w.ways:
		if [way.from, way.to] in [[a, b], [b, a]]:
			for q: Array in way.points:
				found.append(Vector3(q[0], q[2], q[1]))
	return found


func fill() -> void:
	for i in life.packs.size():
		var p := life.packs[i]
		var made := _make(_title(p), posts[i], p)
		made.asleep = p.get("asleep", false)
		if p.get("dark", false):
			made.watch_metres = life.dark_watch_metres
		w.add_child(made)
		packs.append(made)
	for p in life.patrols:
		var line := _way(p.stops[0], p.stops[1])
		# There and back again, without the two rooms at the ends.
		line = line.slice(1, line.size() - 1)
		var back := line.duplicate()
		back.reverse()
		var made := _make(p.name, line[0], p)
		made.patrol_points.assign(line + back)
		made.patrol_speed = life.patrol_speed
		w.add_child(made)
		made.start_patrol_at_random_point()
		packs.append(made)


func _title(p: Dictionary) -> String:
	return w.places[p.place].name if p.has("place") else "%s path" % w.places[p.way[1]].name


func _make(title: String, at: Vector3, p: Dictionary) -> ForestPack:
	var pack := ForestPack.new()
	pack.pack_name = title
	pack.core.assign(p.members)
	pack.extras.assign(p.get("extras", []))
	pack.ground = w.ground_at
	pack.edge = w.edge_at
	pack.position = at
	return pack
