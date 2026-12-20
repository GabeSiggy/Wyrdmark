class_name ChainLogic
extends RefCounted
## Picks which enemies a lightning hit chains to (classes spec C8).
## Pure function on positions so it can be unit tested without a scene.


## Arc to Soaked (2026-12-17 rule): lightning hits `primary`, Soaked or not, then may arc TO each
## other Soaked enemy within `radius` of it, nearest first. Each arc needs its roll in `rolls`
## (one 0..1 number per candidate, in nearest-first order) to be below `chance`. Arcs never jump
## onward from a Soaked enemy. Returns indices, starting with `primary`.
static func pick_arcs(positions: Array[Vector3], soaked: Array[bool], primary: int, max_arcs: int, radius: float, chance: float, rolls: Array[float]) -> Array[int]:
	var order: Array[int] = []
	if primary < 0 or primary >= positions.size():
		return order
	order.append(primary)
	var candidates: Array[int] = []
	for i in positions.size():
		if i != primary and soaked[i] and positions[primary].distance_to(positions[i]) <= radius:
			candidates.append(i)
	candidates.sort_custom(func(x: int, y: int) -> bool:
		return positions[primary].distance_to(positions[x]) < positions[primary].distance_to(positions[y]))
	var r := 0
	for i in candidates:
		if order.size() - 1 >= max_arcs:
			break
		var roll: float = rolls[r] if r < rolls.size() else 1.0
		r += 1
		if roll < chance:
			order.append(i)
	return order


## Who an arc may land on (C8): Soaked, and either the main target or an enemy already
## fighting, so an arc never wakes an idle pack.
static func can_arc_to(soaked: bool, is_primary: bool, awake: bool) -> bool:
	return soaked and (is_primary or awake)


## Chain through Soaked (the first prototype rule, kept so both can be compared in playtests).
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
