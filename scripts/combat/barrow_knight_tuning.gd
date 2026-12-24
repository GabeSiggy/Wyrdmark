class_name BarrowKnightTuning
extends Resource
## Barrow Knight numbers that aren't one ability's own (res://data/tuning/barrow_knight_tuning.tres).
## All are first guesses to tune in playtests. Ability numbers are in res://data/abilities/barrow_knight/.

@export_group("Health and Grit")
## The tank has more health than the other classes. [Guess]
@export var max_health_multiplier: float = 1.2
@export var max_grit: float = 100.0
## Grit gained per 1% of max health lost (spec C6: 1).
@export var grit_per_percent_lost: float = 1.0
## Grit lost per second out of combat.
@export var grit_decay_per_second: float = 2.0

@export_group("Death's Toll (spec C7)")
## Heals this share of the damage taken in the last `window` seconds...
@export var deaths_toll_window: float = 5.0
@export var deaths_toll_fraction: float = 0.25
## ...but never less than this share of max health.
@export var deaths_toll_min_fraction: float = 0.08

@export_group("Leeching Strike")
## Heals for this share of the damage it deals.
@export var leech_fraction: float = 0.5

@export_group("Barrow Verdict (Slate spender)")
## Per Bone rune: an absorb shield of this share of max health.
@export var bone_absorb_fraction: float = 0.05
@export var bone_absorb_seconds: float = 15.0
## Per Blood rune: a heal of this share of max health.
@export var blood_heal_fraction: float = 0.06
## Triad of Grave: Verdict hits every enemy in this cone in front of you.
@export var triad_grave_range: float = 8.0
@export var triad_grave_angle: float = 120.0
## Triad of Bone: extra damage reduction for a few seconds.
@export var triad_bone_damage_reduction: float = 0.2
@export var triad_bone_seconds: float = 4.0
## Triad of Blood: heals this share of max health over a few seconds.
@export var triad_blood_heal_fraction: float = 0.06
@export var triad_blood_seconds: float = 6.0
## Weave (one of each): Grit refunded.
@export var weave_grit_refund: float = 20.0

@export_group("Marrow Rend")
## While bleeding, the target takes this much more damage from everyone (the tank's group
## damage contribution, Gabriel 2026-12-17). [Guess] 5%
@export var rend_vulnerability: float = 0.05

@export_group("Rot Field")
## Grit for each enemy the field hits on each tick.
@export var rot_field_grit_per_enemy: float = 2.0

@export_group("Grave Call and Barrow Chains")
@export var taunt_seconds: float = 3.0
## Barrow Chains pulls trash to you over this many seconds. Bosses can't be pulled: you leap to them instead. [Guess]
@export var chains_pull_seconds: float = 0.5

@export_group("Unquiet Rest (cheat death)")
@export var unquiet_rest_cooldown: float = 180.0
@export var unquiet_rest_seconds: float = 6.0
@export var unquiet_rest_healing_multiplier: float = 2.0
## Back above this share of max health when the shade ends, or you die.
@export var unquiet_rest_survive_fraction: float = 0.3

@export_group("Lone Path (solo bonus)")
## Damage dealt bonus by party size 1, 2, 3. In groups a tank deals about 30% of a DPS class's damage (Gabriel,
## 2026-12-17). Solo, a tank should still clear about 1.5x slower than a DPS class but die less,
## so this lifts solo damage to about 67% of the Stormcaller's. [Guess] duo value.
@export var lone_path_damage_bonus: Array[float] = [0.9, 0.4, 0.0]
## Damage reduction by party size: the solo tank is the hardest class to kill. [Guess]
@export var lone_path_damage_reduction: Array[float] = [0.45, 0.2, 0.0]
## Threat per point of damage, times this (group roles spec G1). Solo it does nothing. [Guess] 5x
@export var threat_multiplier: float = 5.0
