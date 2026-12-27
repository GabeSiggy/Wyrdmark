class_name GateArt
extends Node3D
## The finished model of a dungeon's entrance (hub-town H31). DungeonGate uses it as soon as its file is
## in the project. What each file and each name means for the artist: art/requests/hawmoor-entrances.md.
##   gate_saltgrave.glb               the entrance at its calmest
##   gate_saltgrave_mark1.glb to 3    only what each harder look adds
##   move_bell, move_boat             the part that swings or rocks, around its own origin
##   on_bell_..., on_boat_...         extra parts that move with it
##   sway_...                         weed, cloth and chains that hang from their origin
##   light_...                        an empty where the game puts a light

const FILES: Dictionary = {&"salt_court": "gate_saltgrave", &"wispmire": "gate_wispmire"}
const MOVES: Dictionary = {&"salt_court": "bell", &"wispmire": "boat"}
const SWAY_DEGREES := 1.6

## Where the finished files are. Tests point this at a folder of their own.
static var home := "res://assets/models/hawmoor/"

## The light_ empties, where DungeonGate puts its lamps.
var light_spots: Array[Node3D] = []

var _mover: Node3D
var _mover_rest: Transform3D
## What each harder look adds: the parts to show or hide, by step.
var _steps: Array[Array] = []
var _swaying: Array[Node3D] = []
var _sway_rest: Array[Transform3D] = []


## The finished entrance with `steps` harder looks, or null while there is no file yet.
static func open(dungeon_id: StringName, steps: int) -> GateArt:
	var file: String = FILES[dungeon_id]
	if _find(file) == "":
		return null
	var art := GateArt.new()
	art._load_all(file, MOVES[dungeon_id], steps)
	return art


static func _find(file: String) -> String:
	for end: String in [".glb", ".tscn"]:
		if ResourceLoader.exists(home + file + end):
			return home + file + end
	return ""


func _load_all(file: String, part: String, steps: int) -> void:
	var gate := _add(file)
	_mover = _first(gate, "move_" + part)
	if _mover != null:
		_mover_rest = _mover.transform
	_take_along(gate, "on_" + part)
	for i in range(1, steps + 1):
		if _find("%s_mark%d" % [file, i]) == "":
			_steps.append([])
			continue
		var extra := _add("%s_mark%d" % [file, i])
		var parts: Array[Node3D] = [extra]
		parts.append_array(_take_along(extra, "on_" + part))
		_steps.append(parts)
	for n: Node3D in find_children("sway_*", "Node3D", true, false):
		_swaying.append(n)
		_sway_rest.append(n.transform)
		_moves(n)
	if _mover != null:
		_moves(_mover)
	for n: Node3D in find_children("light_*", "Node3D", true, false):
		light_spots.append(n)


func _add(file: String) -> Node3D:
	var scene := (load(_find(file)) as PackedScene).instantiate() as Node3D
	add_child(scene)
	return scene


func _first(under: Node3D, start: String) -> Node3D:
	var found := under.find_children(start + "*", "Node3D", true, false)
	return null if found.is_empty() else found[0] as Node3D


## Hangs the parts with this name on the moving part, each where it already was.
func _take_along(under: Node3D, start: String) -> Array[Node3D]:
	var taken: Array[Node3D] = []
	if _mover == null:
		return taken
	for n: Node3D in under.find_children(start + "*", "Node3D", true, false):
		if _mover.is_ancestor_of(n) or n == _mover:
			continue
		var at := _place(_mover).affine_inverse() * _place(n)
		n.get_parent().remove_child(n)
		n.owner = null
		_mover.add_child(n)
		n.transform = at
		taken.append(n)
	return taken


## Where a part is, seen from the middle of the entrance. It works before the entrance is in the town.
func _place(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var at: Node = n
	while at != self:
		if at is Node3D:
			t = (at as Node3D).transform * t
		at = at.get_parent()
	return t


## Lamps leave moving things out of their shadows, or they would draw them again each frame (E26).
func _moves(part: Node3D) -> void:
	var meshes := part.find_children("*", "MeshInstance3D", true, false)
	if part is MeshInstance3D:
		meshes.append(part)
	for m: MeshInstance3D in meshes:
		m.layers = Sculpt.MOVING


func show_look(look: int) -> void:
	for i in _steps.size():
		for part: Node3D in _steps[i]:
			part.visible = look > i


## Swings the bell or rocks the boat: `turn` in degrees around its own origin, `lift` in metres.
func move(turn: Vector3, lift: float, clock: float) -> void:
	if _mover != null:
		_mover.transform = _mover_rest * Transform3D(_basis(turn), Vector3.ZERO)
		_mover.position.y += lift
	for i in _swaying.size():
		var push := Vector3(sin(clock + i * 1.7), 0, sin(clock * 0.8 + i * 2.3) * 0.6) * SWAY_DEGREES
		_swaying[i].transform = _sway_rest[i] * Transform3D(_basis(push), Vector3.ZERO)


static func _basis(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * PI / 180.0)
