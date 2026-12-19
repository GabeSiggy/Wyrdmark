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
