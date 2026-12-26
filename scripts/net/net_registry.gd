class_name NetRegistry
extends RefCounted
## Gives each networked object (enemies for now) an id in the order it was created, and finds
## it again by id. Every machine builds a level in the same order, so objects made while the
## level loads get the same id everywhere without sending anything (online co-op spec N11).
## Pure logic: holds plain Objects, no scene calls, so it can be unit tested.

var _next_id: int = 1
var _by_id: Dictionary = {}
## Ids of objects the host made after the level finished loading (copied to clients by message).
var dynamic_ids: Array[int] = []


func reset() -> void:
	_next_id = 1
	_by_id.clear()
	dynamic_ids.clear()


## Hands out the next id. `dynamic` marks objects made after the level finished loading.
func add(obj: Object, dynamic: bool = false) -> int:
	var id := _next_id
	_next_id += 1
	_by_id[id] = obj
	if dynamic:
		dynamic_ids.append(id)
	return id


## Stores an object under an id chosen by another machine (a client copy of a host spawn).
func add_with_id(obj: Object, id: int) -> void:
	_by_id[id] = obj
	_next_id = maxi(_next_id, id + 1)


func get_obj(id: int) -> Object:
	# Checked before it gets a type: giving a freed object to a typed variable is an error.
	var o: Variant = _by_id.get(id)
	if not is_instance_valid(o):
		return null
	return o as Object


func remove(id: int) -> void:
	_by_id.erase(id)
	dynamic_ids.erase(id)


func ids() -> Array:
	return _by_id.keys()


func size() -> int:
	return _by_id.size()
