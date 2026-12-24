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

## Stormcharged Skin: within this range of your target, take less damage and pay less for melee lightning.
@export var skin_range: float = 5.0
@export var skin_damage_reduction: float = 0.10
@export var skin_mana_discount: float = 0.30
## Conductor: extra chance for each arc to a Soaked enemy.
@export var conductor_arc_bonus: float = 0.15
## Tidecaller: water builders cost nothing and restore this many times their mana.
@export var tidecaller_gain_multiplier: float = 2.0
## Stormborn: seconds off your Ultimate per lightning crit.
@export var stormborn_seconds: float = 1.0
## Breaker: how hard it knocks trash back.
@export var breaker_knockback: float = 3.0
## Squall Step: shock radius where you land.
@export var squall_radius: float = 4.0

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

## Long Shackle: extra reach for Barrow Chains.
@export var long_shackle_range: float = 10.0
## Gravebound: Grit cap and out-of-combat decay multiplier.
@export var gravebound_max_grit: float = 120.0
@export var gravebound_decay_multiplier: float = 0.5
## Bloodsworn: Blood rune healing multiplier (Grave threat drop waits for threat tables).
@export var bloodsworn_blood_multiplier: float = 1.25
## Cold Iron: Grit for an interrupt with Hollow Bash.
@export var cold_iron_grit: float = 15.0
## Deathless Charge: root time and Grit.
@export var charge_root_seconds: float = 1.0
@export var charge_grit: float = 10.0
## Grave Javelin + Barrow Chains combo: window to refund Chains.
@export var javelin_chains_window: float = 4.0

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
## Blackthorn Staff: how many hurt allies it heals and how far it looks.
@export var staff_heal_targets: int = 2
@export var staff_heal_range: float = 15.0
## Blackthorn Staff + Seed Pebble combo: seconds a staff hit takes off every seed.
@export var staff_seed_speedup: float = 1.0
## Root Sweep: Birch heal over time on allies (per second, seconds) and its reach.
@export var root_sweep_hot_per_second: float = 250.0
@export var root_sweep_hot_seconds: float = 6.0
@export var root_sweep_ally_range: float = 10.0
## Stonehide: within this range of an enemy, take this much less physical damage.
@export var stonehide_range: float = 5.0
@export var stonehide_reduction: float = 0.15
## Elder Grove: stones at once, and seconds taken off each.
@export var elder_grove_stones: int = 3
@export var elder_grove_seconds_less: float = 3.0
## Swift Sling: Pebbles regrow this much faster.
@export var swift_sling_speedup: float = 0.25
## Rowan's Shelter: Rowan Ward on an ally under this health is this much bigger.
@export var rowan_shelter_threshold: float = 0.3
@export var rowan_shelter_multiplier: float = 1.5
