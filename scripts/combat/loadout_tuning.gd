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

@export_group("Stormcaller (BT10)")
## Ball Lightning drifts toward its target this fast (m/s).
@export var ball_lightning_speed: float = 2.0
## Brine Lance strips the first of these enemy buffs it finds.
@export var brine_strip_auras: Array[StringName] = [&"frenzy", &"warded", &"shelled"]
## Undertow: seconds the pull lasts. Riptide reset: Downpour seconds refunded per enemy dragged in.
@export var undertow_pull_seconds: float = 0.6
@export var riptide_reset_seconds: float = 2.0
## Undertow + Breaker: Breaker's Soak lasts this many times longer on dragged enemies.
@export var undertow_breaker_soak_multiplier: float = 2.0
## Fog Bank: how much faster you move (Player.slow_multiplier reads the aura).
@export var fog_bank_speed: float = 1.3
## Live wire: the Riptide trail stays usable this long and electrifies for this long.
@export var live_wire_trail_seconds: float = 6.0
@export var live_wire_seconds: float = 6.0
@export var live_wire_puddle_radius: float = 2.0
## Static Arc's target must stand this close to the trail.
@export var live_wire_reach: float = 3.0

@export_group("Barrow Knight (BT10)")
## Wight's Grasp: Grit per enemy rooted.
@export var grasp_grit_per_enemy: float = 5.0
## Grave Bargain: share of current health paid, and Grit gained.
@export var bargain_health_fraction: float = 0.2
@export var bargain_grit: float = 30.0
## Hungering Blade: Blood healing multiplier while it lasts.
@export var hungering_blood_multiplier: float = 2.0
## Shroud of the Barrow: Grit per point of absorbed damage.
@export var shroud_grit_per_damage: float = 0.02
## Feast in the rot: Death's Toll heals this share of max health more per enemy in Rot Field.
@export var feast_heal_per_enemy: float = 0.02
## Raise Thrall: the bot's data file and how long it stays.
@export var thrall_data_path: String = "res://data/party/barrow_thrall.tres"
@export var thrall_seconds: float = 20.0

@export_group("Ogham Seer (BT10)")
## Thorn Sling bleed (per tick and tick length come from the ability file).
## Cairn Burst: pulses fire at this share of their normal strength (1 = full).
@export var cairn_burst_power: float = 1.0
## Hawthorn Hedge: wall length, thickness, damage per second to enemies touching it, push.
@export var hedge_length: float = 10.0
@export var hedge_width: float = 1.2
@export var hedge_damage_per_second: float = 150.0
@export var hedge_push: float = 5.0
## Thicket: a Hawthorn Triad stone this close to the hedge keeps it up until the stone ends.
@export var thicket_reach: float = 8.0
## Burst of bloom: blooming a seed early with Dust Scatter heals this many times more.
@export var burst_of_bloom_multiplier: float = 1.5
## Walk the line: Willow Step on a Ley Line goes this many times farther and heals allies passed.
@export var walk_the_line_multiplier: float = 2.0
@export var walk_the_line_heal: float = 600.0
## Stone storm: each Gravel Storm pebble fired from inside your stone becomes this many.
@export var stone_storm_split: int = 3
