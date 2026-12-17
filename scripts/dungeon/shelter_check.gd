class_name ShelterCheck
extends RefCounted
## Pure check for wave shelters (driftwood, debris): are feet at `pos` standing on top of one
## of these boxes? Kept free of scene nodes so the unit tests can call it.


static func stands_on(boxes: Array[AABB], pos: Vector3) -> bool:
	for b in boxes:
		var top := b.position.y + b.size.y
		if pos.x >= b.position.x and pos.x <= b.end.x and pos.z >= b.position.z and pos.z <= b.end.z and pos.y >= top - 0.3:
			return true
	return false
