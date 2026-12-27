class_name DungeonData
extends Resource
## Party-size scaling and run numbers for one dungeon (dungeon spec "Party-size scaling").
## Difficulty tiers (Marks) live in data/difficulty/marks.tres.

@export var display_name: String = ""
## Index 0 = 1 player, up to index 4 = 5 players.
@export var health_by_party_size: Array[float] = [1.0, 1.75, 2.5, 3.25, 4.0]
@export var damage_by_party_size: Array[float] = [1.0, 1.1, 1.2, 1.3, 1.4]
## Extra health for trash packs only (not bosses or boss adds), on top of party size and the Mark.
## 1.4 = +40%, so solo pulls last about 15 to 20s at best-in-slot gear and combos have time to land.
## Set 2026-12-17 from the loadout time-to-kill test. [Guess, tune in playtests]
@export var trash_health_multiplier: float = 1.4
## Low Tide feat time limit in seconds.
@export var low_tide_seconds: float = 1200.0
## The ways in (D40). Each: id, name, line (shown on arrival), min_party, max_party, and
## extra_seconds added to the Mark par and the Low Tide limit (D47). The layout of each is in
## scripts/levels/saltgrave_starts.gd.
@export var starts: Array[Dictionary] = []
## Locks (D43, D44): standing time and reach, seals needed by party size, captives needed.
@export var lock_seconds: float = 2.0
@export var lock_radius: float = 3.0
@export var seals_by_party_size: Array[int] = [1, 1, 1, 2, 2]
@export var captives_needed: int = 3
## Blowholes (D45): they only erupt while a player is within `wake_radius`.
@export var blowhole_interval: float = 7.0
@export var blowhole_warning: float = 1.8
@export var blowhole_radius: float = 3.2
@export var blowhole_wake_radius: float = 24.0
@export var blowhole_damage: float = 700.0
@export var blowhole_knockback: float = 10.0
@export var blowhole_soak_seconds: float = 15.0
## Causeway wave: damage before party-size and Hard scaling, and seconds between waves.
@export var causeway_wave_damage: float = 400.0
## Share of full health lost each second in deep water (the Salt Court after the flood).
@export var deep_water_share: float = 0.04
@export var causeway_wave_interval: float = 12.0
## Social aggro: an idle pack joins a fight it can see. A fight counts when an enemy from another
## pack is in combat within this many metres and inside the idle pack's view cone (total angle). [Guess]
@export var social_aggro_radius: float = 12.0
## A fight further above or below than this is on another floor and isn't seen (D58).
@export var social_aggro_height: float = 4.0
@export var social_aggro_cone_degrees: float = 90.0
## Stonecircle: this many wrong stones ends the event for the run with no Seer's Blessing.
@export var stonecircle_max_mistakes: int = 2

## Hard mode curse "Warband" (dungeon spec D32, D33). [Guess]
## Pack Fury: enemy damage +per_enemy for every enemy in combat beyond `free`, capped.
@export var pack_fury_free_enemies: int = 3
@export var pack_fury_per_enemy: float = 0.06
@export var pack_fury_cap: float = 0.36
## Death Throes: a dying trash enemy hurts every player within this radius, per second, for this long.
@export var death_throes_radius: float = 10.0
@export var death_throes_damage_per_second: float = 150.0
@export var death_throes_seconds: float = 4.0

## Run-to-run variety (dungeon spec D34, D35). [Guess]
## Chance each trash member swaps for another enemy of its family, and the swap list
## (enemy id -> enemies it may become).
@export var member_swap_chance: float = 0.35
@export var member_swaps: Dictionary = {
	"ebbwalker_raider": ["ebbwalker_harpooner"],
	"ebbwalker_harpooner": ["ebbwalker_raider"],
	"barrow_wight": ["barrow_skeleton"],
	"barrow_skeleton": ["barrow_wight"],
	"skerry_crab": ["kelp_strangler"],
	"kelp_strangler": ["skerry_crab"],
}
## Each trash enemy spawns up to this many metres from its usual spot, turned up to this many degrees.
@export var spawn_jitter_metres: float = 2.0
@export var spawn_jitter_degrees: float = 45.0
