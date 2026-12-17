class_name ThreatMath
extends RefCounted
## Pure maths for pull pressure (dungeon spec D27 to D33): threat stacks, Frenzy and the
## Hard curse Warband. No scene nodes, so it is unit tested in tests/run_tests.gd.


## D27: one more stack, never above the cap.
static func add_stack(current: float, cap: int) -> float:
	return minf(current + 1.0, float(cap))


## D28: Bleed damage per second for this many stacks.
static func bleed_per_second(stacks: float, per_stack: float) -> float:
	return stacks * per_stack


## D28: healing multiplier under Rot (never below 0).
static func rot_heal_multiplier(stacks: float, per_stack: float) -> float:
	return maxf(0.0, 1.0 - stacks * per_stack)


## D28: damage taken multiplier under Sunder.
static func sunder_damage_multiplier(stacks: float, per_stack: float) -> float:
	return 1.0 + stacks * per_stack


## D29: is an enemy below its Frenzy threshold? A threshold of 0 means it never frenzies.
static func is_frenzied(health: float, max_health: float, below_fraction: float) -> bool:
	return below_fraction > 0.0 and max_health > 0.0 and health / max_health < below_fraction


## D32: Pack Fury damage multiplier with `in_combat` enemies fighting the player.
static func pack_fury_multiplier(in_combat: int, free_enemies: int, per_enemy: float, cap: float) -> float:
	return 1.0 + minf(cap, per_enemy * float(maxi(0, in_combat - free_enemies)))
