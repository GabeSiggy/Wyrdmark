class_name PackRoll
extends RefCounted
## Pure logic for run-to-run pack variety (dungeon spec D34): each member may swap for another
## enemy of its family. No scene nodes, so it is unit tested in tests/run_tests.gd.


## Returns the pack's members after rolling swaps. `rolls` are random numbers in 0..1, two per
## member (one for "swap?", one for "which one?"), so tests can pass fixed numbers.
static func roll_members(ids: Array[StringName], swaps: Dictionary, chance: float, rolls: Array[float]) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in ids.size():
		var id := ids[i]
		var options: Array = swaps.get(String(id), [])
		var r_swap: float = rolls[i * 2] if i * 2 < rolls.size() else 1.0
		var r_pick: float = rolls[i * 2 + 1] if i * 2 + 1 < rolls.size() else 0.0
		if options.is_empty() or r_swap >= chance:
			out.append(id)
		else:
			var k := clampi(int(r_pick * options.size()), 0, options.size() - 1)
			out.append(StringName(options[k]))
	return out
