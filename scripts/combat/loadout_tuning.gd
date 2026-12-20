class_name LoadoutTuning
extends Resource
## Numbers for loadout pool abilities and passives that don't fit one ability file
## (build-discovery spec BT8, BT9). Stored in res://data/tuning/loadout_tuning.tres.

@export_group("Stormcaller")
## Static: arcs needed for an Overloaded Lightning Bolt.
@export var static_max_stacks: int = 10
## An Overloaded Lightning Bolt hits this many times.
@export var overload_hits: int = 2
## Gale Runner: Lightning Bolt can be cast while moving, but takes this much longer.
@export var gale_runner_cast_multiplier: float = 1.5

@export_group("Barrow Knight")
## Cairn Slam's Grave Mark: extra damage the marked enemy takes from you, and how long.
@export var grave_mark_bonus: float = 0.10
@export var grave_mark_seconds: float = 10.0
## Crown of the Barrow King: extra max health while it lasts.
@export var crown_health_bonus: float = 0.20
## Bone Armor: damage reduction per stack, most stacks, and the hit size (share of max health) that breaks one.
@export var bone_armor_per_stack: float = 0.03
@export var bone_armor_max_stacks: int = 5
@export var bone_armor_break_fraction: float = 0.10
@export var bone_armor_seconds: float = 30.0
## Chill of the Mound: enemies this close move this much slower.
@export var chill_radius: float = 8.0
@export var chill_slow: float = 0.2

@export_group("Ogham Seer")
## Seed Pebble blooms this long after it lands.
@export var seed_bloom_seconds: float = 4.0
## Gravel Storm: one Pebble every this many seconds, for up to this long.
@export var gravel_interval: float = 0.3
@export var gravel_duration: float = 3.0
## Gravel Storm pebbles do this share of a Pebble Shot's damage and healing.
@export var gravel_power: float = 0.5
## Ley Line: two of your stones within this range are joined by a line this wide.
@export var ley_max_distance: float = 25.0
@export var ley_width: float = 1.5
@export var ley_heal_per_second: float = 120.0
@export var ley_damage_per_second: float = 60.0
## Deep Pouch: Stone Pouch size with the passive.
@export var deep_pouch_pebbles: int = 12
@export var deep_pouch_dust: int = 4
