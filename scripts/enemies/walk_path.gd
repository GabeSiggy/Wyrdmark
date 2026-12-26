class_name WalkPath
extends RefCounted
## One enemy's way to its target: which corner is next, and when to ask for a new way.
## Pure logic, unit tested. WalkMap finds the corners.

## Seconds before it looks again, and how far the target may move before that.
var patience: float = 0.4
var drift: float = 1.5

var _corners := PackedVector3Array()
var _next: int = 0
var _goal := Vector3.INF
var _age: float = 0.0


func _init(p_patience: float, p_drift: float) -> void:
	patience = p_patience
	drift = p_drift


## True when the way is missing, old, or leads to where the target no longer is.
func is_stale(goal: Vector3, delta: float) -> bool:
	_age += delta
	return _goal == Vector3.INF or _age >= patience or _goal.distance_to(goal) > drift


func set_way(corners: PackedVector3Array, goal: Vector3) -> void:
	_corners = corners
	_goal = goal
	_next = 0
	_age = 0.0


## The point to walk to now: the next corner, or the goal when no way is known.
func aim(at: Vector3, goal: Vector3) -> Vector3:
	while _next < _corners.size() and _reached(at, _corners[_next]):
		_next += 1
	return _corners[_next] if _next < _corners.size() else goal


static func _reached(at: Vector3, corner: Vector3) -> bool:
	return Vector2(at.x - corner.x, at.z - corner.z).length() < 0.35 and absf(at.y - corner.y) < 1.5
