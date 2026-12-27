class_name SocialAggro
extends RefCounted
## Pure view check for social aggro: does an idle enemy at `from`, looking along `look`,
## see a fight at `point`? `height` is how far above or below it still sees one (D58). Kept free of scene nodes so the unit tests can call it.


static func can_see(from: Vector3, look: Vector3, point: Vector3, radius: float, cone_cos: float, height: float = INF) -> bool:
	if absf(point.y - from.y) > height:
		return false
	var to := Vector3(point.x - from.x, 0.0, point.z - from.z)
	if to.length() < 0.01:
		return true
	if to.length() > radius:
		return false
	var flat_look := Vector3(look.x, 0.0, look.z).normalized()
	return flat_look.dot(to.normalized()) >= cone_cos
