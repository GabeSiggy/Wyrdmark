class_name Unstick
extends RefCounted
## Notices when a walking enemy is pinned (dungeon spec D49). Now and then the physics engine wedges
## a body between the floor and the edge of a wall, and then no direction moves it at all. Lifting it
## a hair off the floor frees it. Pure logic, unit tested; EnemyBase does the lifting.

## How long it may walk without getting anywhere.
var patience: float = 0.5

var _since: float = 0.0
var _from := Vector3.INF


func _init(p_patience: float) -> void:
	patience = p_patience


## Call once per physics frame with where it is and the velocity it wants. True when it is pinned.
func is_pinned(at: Vector3, want: Vector3, delta: float) -> bool:
	if want.length() < 0.1 or Vector2(at.x - _from.x, at.z - _from.z).length() > 0.02:
		_from = at
		_since = 0.0
		return false
	_since += delta
	if _since < patience:
		return false
	_since = 0.0
	return true
