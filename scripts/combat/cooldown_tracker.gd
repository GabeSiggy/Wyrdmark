class_name CooldownTracker
extends RefCounted
## Global cooldown plus per-ability cooldowns (classes spec C1).

var gcd_remaining: float = 0.0
var gcd_total: float = 0.0
var _remaining: Dictionary = {}
var _total: Dictionary = {}


## GCD length: base / (1 + haste), never below the floor.
static func gcd_length(base: float, haste: float, gcd_floor: float) -> float:
	return maxf(base / (1.0 + haste), gcd_floor)


func start_gcd(length: float) -> void:
	gcd_remaining = length
	gcd_total = length


func start(id: StringName, seconds: float) -> void:
	if seconds <= 0.0:
		return
	_remaining[id] = seconds
	_total[id] = seconds


func remaining(id: StringName) -> float:
	return _remaining.get(id, 0.0)


func total(id: StringName) -> float:
	return _total.get(id, 0.0)


func is_ready(id: StringName, uses_gcd: bool) -> bool:
	if remaining(id) > 0.0:
		return false
	return not uses_gcd or gcd_remaining <= 0.0


func reset_all() -> void:
	gcd_remaining = 0.0
	_remaining.clear()


func tick(delta: float) -> void:
	gcd_remaining = maxf(gcd_remaining - delta, 0.0)
	for id: StringName in _remaining.keys():
		var left: float = _remaining[id] - delta
		if left <= 0.0:
			_remaining.erase(id)
		else:
			_remaining[id] = left
