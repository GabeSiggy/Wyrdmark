class_name ChainLogic
extends RefCounted
## Picks which enemies a lightning hit chains to (classes spec C8).
## Pure function on positions so it can be unit tested without a scene.


## Returns indices in hit order, starting with `primary`.
## Lightning only chains when the primary target is Soaked. Each jump goes to the nearest
## Soaked enemy not yet hit within `radius` of the last enemy hit.
static func pick_chain(positions: Array[Vector3], soaked: Array[bool], primary: int, max_jumps: int, radius: float) -> Array[int]:
	var order: Array[int] = []
	if primary < 0 or primary >= positions.size():
		return order
	order.append(primary)
	if not soaked[primary]:
		return order
	var current := primary
	var jumps_left := max_jumps
	while jumps_left > 0:
		var best := -1
		var best_distance := radius
		for i in positions.size():
			if i in order or not soaked[i]:
				continue
			var d := positions[current].distance_to(positions[i])
			if d <= best_distance:
				best_distance = d
				best = i
		if best == -1:
			break
		order.append(best)
		current = best
		jumps_left -= 1
	return order
