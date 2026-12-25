class_name StartPicker
extends RefCounted
## Picks where a party starts in a dungeon with several ways in (dungeon spec D40, D48). Pure logic:
## the list comes from the dungeon's data file and the choice from the run's seed, so every machine
## in a party lands in the same place.


## The starts made for this party size.
static func options(starts: Array[Dictionary], party_size: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in starts:
		if party_size >= int(s["min_party"]) and party_size <= int(s["max_party"]):
			out.append(s)
	return out


static func pick(starts: Array[Dictionary], party_size: int, level_seed: int) -> Dictionary:
	var fits := options(starts, party_size)
	if fits.is_empty():
		return starts[0]
	return fits[posmod(hash([level_seed, "start"]), fits.size())]


static func by_id(starts: Array[Dictionary], id: StringName) -> Dictionary:
	for s in starts:
		if StringName(s["id"]) == id:
			return s
	return {}


## The start after `id` in the list, round and round (the F5 testing key).
static func next_id(starts: Array[Dictionary], id: StringName) -> StringName:
	for i in starts.size():
		if StringName(starts[i]["id"]) == id:
			return StringName(starts[(i + 1) % starts.size()]["id"])
	return StringName(starts[0]["id"])
