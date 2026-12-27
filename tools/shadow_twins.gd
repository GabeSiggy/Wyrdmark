@tool
extends EditorScenePostImport
## Runs when Godot imports a character model (it is named in the model's .import file).
## It makes every part a light copy that is only used to cast the part's shadow: the same shape in far
## fewer triangles, in one piece. The game puts it on with ShadowTwin (models spec V50).
## A character has 200,000 to 400,000 triangles, and the sun draws its shadow up to four times a frame.
## Nobody can count triangles in a soft shadow.

## The most triangles a copy may have: solid things, and hair and fur.
const MOST_SOLID := 16000
const MOST_HAIR := 5000
const HAIR: Array[String] = ["Hair", "Hairy", "Mane", "Fur"]
## Materials that cast no shadow: light and smoke.
const BRIGHT: Array[String] = ["Veil", "Water", "EyesGlow"]
## Points closer than this (in metres) become one, so the shape can be simplified across its seams.
const SAME := 0.0005


class Shape:
	var points := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var order := PackedInt32Array()


func _post_import(scene: Node) -> Object:
	for piece: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if piece.skin != null and piece.mesh is ArrayMesh:
			var twin := _twin(piece.mesh as ArrayMesh)
			if twin != null:
				piece.mesh.set_meta(&"shadow_twin", twin)
	return scene


static func _twin(from: ArrayMesh) -> ArrayMesh:
	var solid := Shape.new()
	var hair := Shape.new()
	var per_point := 4
	for i in from.get_surface_count():
		var id := from.surface_get_material(i).resource_name if from.surface_get_material(i) != null else ""
		if id in BRIGHT or id.begins_with("Glow") or id.begins_with("Arc"):
			continue
		var arrays := from.surface_get_arrays(i)
		per_point = (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		_add(hair if id in HAIR else solid, arrays, per_point)
	var whole := Shape.new()
	for part: Array in [[solid, MOST_SOLID], [hair, MOST_HAIR]]:
		_append(whole, part[0], _simpler(part[0], part[1], per_point), per_point)
	if whole.order.is_empty():
		return null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(whole), [], {}, _flags(per_point))
	return mesh


static func _flags(per_point: int) -> int:
	return Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per_point == 8 else 0


static func _arrays(s: Shape) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = s.points
	out[Mesh.ARRAY_BONES] = s.bones
	out[Mesh.ARRAY_WEIGHTS] = s.weights
	out[Mesh.ARRAY_INDEX] = s.order
	return out


## Adds one material's triangles to a shape, joining points that lie on the same spot.
static func _add(to: Shape, arrays: Array, per_point: int) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var seen: Dictionary[Vector3, int] = {}
	var place := PackedInt32Array()
	place.resize(points.size())
	for v in points.size():
		var spot := points[v].snappedf(SAME)
		if not seen.has(spot):
			seen[spot] = to.points.size()
			to.points.append(points[v])
			to.bones.append_array(bones.slice(v * per_point, (v + 1) * per_point))
			to.weights.append_array(weights.slice(v * per_point, (v + 1) * per_point))
		place[v] = seen[spot]
	for t in range(0, order.size(), 3):
		var a := place[order[t]]
		var b := place[order[t + 1]]
		var c := place[order[t + 2]]
		if a != b and b != c and a != c:
			to.order.append_array([a, b, c])


## The triangles of the finest simpler version that has at most `most` of them.
static func _simpler(s: Shape, most: int, per_point: int) -> PackedInt32Array:
	if s.order.size() / 3 <= most:
		return s.order
	var tool := ImporterMesh.new()
	tool.add_surface(Mesh.PRIMITIVE_TRIANGLES, _arrays(s), [], {}, null, "", _flags(per_point))
	tool.generate_lods(60.0, 0.0, [])
	var best := s.order
	for i in tool.get_surface_lod_count(0):
		var order := tool.get_surface_lod_indices(0, i)
		if order.size() < best.size():
			best = order
		if best.size() / 3 <= most:
			break
	return best if best.size() / 3 <= most * 1.3 else _thinned(best, s.points.size(), most)


## Thick fur is thousands of loose strips that can't get simpler. This keeps some whole strips instead.
static func _thinned(order: PackedInt32Array, points: int, most: int) -> PackedInt32Array:
	# Every point starts as its own strip; triangles join the strips of their corners.
	var strip := PackedInt32Array(range(points))
	var top := func(v: int) -> int:
		while strip[v] != v:
			strip[v] = strip[strip[v]]
			v = strip[v]
		return v
	for t in range(0, order.size(), 3):
		var a: int = top.call(order[t])
		strip[top.call(order[t + 1])] = a
		strip[top.call(order[t + 2])] = a
	var keep_one_in := ceili(order.size() / 3.0 / most)
	var number: Dictionary[int, int] = {}
	var out := PackedInt32Array()
	for t in range(0, order.size(), 3):
		var id: int = top.call(order[t])
		if not number.has(id):
			number[id] = number.size()
		if number[id] % keep_one_in == 0:
			out.append_array(order.slice(t, t + 3))
	return out


## Adds the triangles in `order` to `to`, with only the points they use.
static func _append(to: Shape, from: Shape, order: PackedInt32Array, per_point: int) -> void:
	var moved: Dictionary[int, int] = {}
	for v in order:
		if not moved.has(v):
			moved[v] = to.points.size()
			to.points.append(from.points[v])
			to.bones.append_array(from.bones.slice(v * per_point, (v + 1) * per_point))
			to.weights.append_array(from.weights.slice(v * per_point, (v + 1) * per_point))
		to.order.append(moved[v])
