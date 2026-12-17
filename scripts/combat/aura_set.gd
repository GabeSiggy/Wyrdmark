class_name AuraSet
extends RefCounted
## Simple buff and debuff tracker: aura id -> seconds left. Also stores an optional value per aura.

var _remaining: Dictionary = {}
var _duration: Dictionary = {}
var _value: Dictionary = {}


func apply(id: StringName, seconds: float, value: float = 0.0) -> void:
	_remaining[id] = seconds
	_duration[id] = seconds
	_value[id] = value


func has(id: StringName) -> bool:
	return _remaining.has(id)


func remaining(id: StringName) -> float:
	return _remaining.get(id, 0.0)


func duration(id: StringName) -> float:
	return _duration.get(id, 0.0)


func value(id: StringName) -> float:
	return _value.get(id, 0.0)


func set_value(id: StringName, v: float) -> void:
	if _remaining.has(id):
		_value[id] = v


func remove(id: StringName) -> void:
	_remaining.erase(id)
	_duration.erase(id)
	_value.erase(id)


## Water douses fire: remove every listed aura. Returns how many were removed.
func douse(fire_ids: Array[StringName]) -> int:
	var n := 0
	for id in fire_ids:
		if has(id):
			remove(id)
			n += 1
	return n


func clear() -> void:
	_remaining.clear()
	_duration.clear()
	_value.clear()


func ids() -> Array:
	return _remaining.keys()


## Counts every aura down. Returns the ids that ran out this tick.
func tick(delta: float) -> Array[StringName]:
	var expired: Array[StringName] = []
	for id: StringName in _remaining.keys():
		var left: float = _remaining[id]
		if is_inf(left):
			continue
		left -= delta
		if left <= 0.0:
			expired.append(id)
		else:
			_remaining[id] = left
	for id in expired:
		remove(id)
	return expired
