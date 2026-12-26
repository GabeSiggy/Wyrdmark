class_name ShieldMath
extends RefCounted
## Pure logic for a shield held in front (dungeon spec D56), unit tested.


## True if something `toward` this way is in the front half of someone facing `forward`.
static func is_in_front(forward: Vector3, toward: Vector3) -> bool:
	return Vector2(forward.x, forward.z).dot(Vector2(toward.x, toward.z)) > 0.0
