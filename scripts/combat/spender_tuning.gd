class_name SpenderTuning
extends Resource
## Numbers for the Slate spenders (specs/spenders/spec.md) that aren't in one ability's own file.
## Stored in res://data/tuning/spender_tuning.tres. All are first guesses [Guess].
## Every "per rune" number is multiplied by how many of that rune were spent, so a bigger Slate
## (docs/rune-slate-growth.md) needs no new code here.
## The three first spenders keep their numbers in their class tuning files.

@export_group("Shared")
## Weakened enemies (Headsman's Due, Menhir Shot): damage they lose per rune, and for how long.
@export var weakened_per_rune: float = 0.04
@export var weakened_seconds: float = 8.0
## Shields from the new spenders last this long.
@export var shield_seconds: float = 12.0
## They add up, but never past this share of max health.
@export var shield_cap: float = 0.2

@export_group("Hammerfall (Stormcaller, melee)")
@export var hammerfall_shield_per_tide: float = 0.04
@export var shockfront_damage: float = 1100.0
@export var breakwater_radius: float = 6.0
@export var breakwater_knockback: float = 7.0
## Slipstream: seconds off the movement ability's cooldown.
@export var slipstream_seconds: float = 5.0

@export_group("Skyspear (Stormcaller, aimed line)")
@export var skyspear_tide_damage: float = 250.0
## Returning Bolt: the spear comes back after this long and hits for this much.
@export var returning_bolt_delay: float = 0.4
@export var returning_bolt_damage: float = 1000.0
@export var tidal_bore_seconds: float = 1.5
@export var live_line_length: float = 20.0
@export var live_line_radius: float = 1.5
@export var live_line_damage_per_tick: float = 250.0
@export var live_line_seconds: float = 4.0

@export_group("Storm Mantle (Stormcaller, close range)")
@export var mantle_shield_per_tide: float = 0.05
@export var high_tide_heal: float = 0.08
@export var seacoat_extra_seconds: float = 4.0

@export_group("Hanging Storm (Stormcaller, ranged)")
@export var hanging_slow_per_tide: float = 0.15
## Forked Storm: how far the second bolt can jump. Roaming Storm: how far the cloud can move.
@export var forked_radius: float = 8.0
@export var roaming_radius: float = 15.0

@export_group("Grave Volley (Barrow Knight, ranged)")
@export var volley_light_damage: float = 150.0
@export var volley_slow_per_bone: float = 0.15
@export var volley_slow_seconds: float = 6.0
@export var volley_heal_per_blood: float = 0.03
@export var pinned_seconds: float = 3.0
@export var red_tether_seconds: float = 0.7

@export_group("Bonewhirl (Barrow Knight, melee area)")
@export var whirl_reduction_per_bone: float = 0.05
@export var whirl_heal_per_blood: float = 0.005
@export var whirl_heal_max_enemies: int = 5
@export var wide_swing_radius: float = 9.0
@export var shrapnel_damage: float = 900.0
@export var blood_mist_weaken: float = 0.10
@export var blood_mist_seconds: float = 6.0
@export var battle_rhythm_grit: float = 5.0

@export_group("Headsman's Due (Barrow Knight, melee finisher)")
## Below this share of the target's health everything is this much stronger.
@export var headsman_threshold: float = 0.35
@export var headsman_bonus: float = 0.6
@export var headsman_heal_per_blood: float = 0.04
@export var clean_cut_runes: int = 2
## In co-op the host tells friends about a kill a moment later: how long Clean Cut waits for it.
@export var clean_cut_window: float = 0.6
@export var broken_guard_seconds: float = 8.0
@export var last_breath_heal: float = 0.08
@export var dread_sentence_grit: float = 15.0

@export_group("Thornquake (Ogham Seer, melee)")
@export var quake_ally_range: float = 12.0
@export var quake_shield_per_rowan: float = 0.04
@export var canopy_multiplier: float = 1.5
@export var brambles_damage_per_second: float = 75.0
@export var brambles_seconds: float = 6.0
@export var overgrowth_heal_per_second: float = 250.0
@export var overgrowth_seconds: float = 6.0
@export var deep_roots_pebbles: int = 3
@export var deep_roots_dust: int = 1

@export_group("Menhir Shot (Ogham Seer, aimed)")
@export var menhir_shield_per_rowan: float = 0.06
## Hawthorn on an ally: damage to enemies near them. Birch on an enemy: healing to you.
@export var menhir_thorn_damage: float = 300.0
@export var menhir_self_heal: float = 900.0
## Shatterstone: share of the hit that enemies around the target take.
@export var shatterstone_share: float = 0.5
@export var stoneskin_multiplier: float = 1.5
@export var skipping_range: float = 10.0

@export_group("Walking Grove (Ogham Seer, moves with you)")
@export var grove_reduction_per_rowan: float = 0.04
@export var last_bloom_heal: float = 1500.0
@export var unbending_shield: float = 0.06
@export var briar_cloak_slow: float = 0.4
@export var wildwood_stride_speed: float = 0.2
