class_name BogRules
extends RefCounted
## Pure rules for Wispmire Hollow's bog: fog sight, ground types and Grounded.
## No scene nodes here, so tests/run_tests.gd can check them directly.

enum Fog { NONE, LIGHT, HEAVY, GLAMOUR }
enum Ground { NONE, PEAT, POOL, STONE }


## How far a player can see and lock targets in this fog (W1). Clear air is unlimited (INF).
## Hard mode thickens fog one step (spec "Hard mode", Wispmire's extra).
static func sight_range(fog: Fog, t: BogTuning, hard: bool) -> float:
	match fog:
		Fog.LIGHT:
			return t.heavy_sight if hard else t.light_sight
		Fog.HEAVY, Fog.GLAMOUR:
			if hard:
				return t.hard_heavy_sight
			return t.heavy_sight if fog == Fog.HEAVY else t.glamour_sight
	return INF


## W1 and W2: a target at `distance` can be locked when it is inside sight range,
## or always when the player stands in a clear patch.
static func can_lock(distance: float, sight: float, in_clear_patch: bool) -> bool:
	return in_clear_patch or distance <= sight


## Which ground wins when several tags overlap: stone (a causeway laid over peat) beats
## a pool, and a pool beats peat. `fallback` is the floor when no tag covers the point.
static func resolve_ground(kinds: Array[int], fallback: Ground) -> Ground:
	if kinds.is_empty():
		return fallback
	if Ground.STONE in kinds:
		return Ground.STONE
	if Ground.POOL in kinds:
		return Ground.POOL
	if Ground.PEAT in kinds:
		return Ground.PEAT
	return fallback


## W3: peat grounds lightning. Bog pools sit in peat, so they ground too [Guess, open question].
static func is_grounded(ground: Ground) -> bool:
	return ground == Ground.PEAT or ground == Ground.POOL


## W4: extra seconds a ground effect gets when it is placed on this ground.
static func peat_bonus(ground: Ground, bonus: float) -> float:
	return bonus if is_grounded(ground) else 0.0
