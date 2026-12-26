class_name BogTuning
extends Resource
## Every number for Wispmire Hollow's bog rules (spec specs/wispmire-hollow, W1 to W5).
## The values live in res://data/dungeons/wispmire/bog.tres. All are [Guess] until playtested.

## How far you can see and lock targets, in metres, for each fog level (W1).
@export var light_sight: float = 25.0
@export var heavy_sight: float = 15.0
@export var glamour_sight: float = 15.0
## Hard mode makes fog one step thicker: Light acts like Heavy, and Heavy (and Glamour) drop to this.
@export var hard_heavy_sight: float = 10.0
## Radius of a standing stone's or brazier's clear patch when the level doesn't set one (W2).
@export var clear_patch_radius: float = 6.0
## Extra seconds for an Ogham Stone and a Rot Field placed on peat (W4, "taking root").
@export var ogham_stone_peat_bonus: float = 4.0
@export var rot_field_peat_bonus: float = 3.0
## Mire Grip (W5): stand still on peat this long and you sink: movement slowed by `mire_grip_slow`
## until you have moved `mire_grip_free_distance` metres.
@export var mire_grip_still_seconds: float = 4.0
@export var mire_grip_slow: float = 0.30
@export var mire_grip_free_distance: float = 3.0
## How fast the visible fog thickens or thins when you walk between areas (metres per second).
@export var fog_blend_speed: float = 12.0

@export_group("Dazzle, light and glamour")
## Dazzled: you see this far, even in a clear patch.
@export var dazzled_sight: float = 5.0
@export var dazzle_seconds: float = 3.0
## Lanternlight (the Lost Wake's reward) adds this many metres of sight.
@export var lanternlight_sight: float = 5.0
## Clear air around whoever carries a wisp lantern, and how long one burns.
@export var lantern_radius: float = 8.0
@export var lantern_seconds: float = 20.0
## A glamoured or shape-shifted enemy that gets hit shows its true self for this long.
@export var flicker_seconds: float = 1.5

@export_group("False wisps (W7)")
@export var wisp_touch_radius: float = 1.5
@export var wisp_pull_metres: float = 8.0
@export var wisp_damage: float = 250.0
## A touched wisp goes dark for this long. A true wisp drifts on once you are this close.
@export var wisp_dark_seconds: float = 6.0
@export var wisp_lead_distance: float = 9.0
@export var wisp_speed: float = 5.0

@export_group("The Lost Wake (W16)")
@export var wake_seconds: float = 30.0
@export var wake_follow_radius: float = 6.0
@export var wake_max_mistakes: int = 2
@export var wake_wisp_speed: float = 3.2
## By party size, 1 to 5.
@export var wake_true_wisps: Array[int] = [1, 2, 2, 2, 3]
@export var wake_false_wisps: Array[int] = [2, 3, 4, 4, 5]
@export var wake_bog_dead: Array[int] = [1, 1, 2, 2, 3]
@export var wake_bearers: Array[int] = [0, 0, 1, 1, 1]
## Seconds between two groups of bog dead.
@export var wake_wave_interval: float = 10.0
@export var wake_bearer_hits: int = 3
@export var wake_bearer_hit_interval: float = 3.0
