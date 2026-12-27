class_name Closeness
extends RefCounted
## Is something close enough to start or join a fight? Which way anyone looks doesn't matter, but
## another floor doesn't count (D58, D59). Kept free of scene nodes so the unit tests can call it.


static func is_close(from: Vector3, point: Vector3, radius: float, height: float) -> bool:
	if absf(point.y - from.y) > height:
		return false
	return Vector2(point.x - from.x, point.z - from.z).length() <= radius
