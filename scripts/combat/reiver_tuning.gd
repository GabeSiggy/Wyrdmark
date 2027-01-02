class_name ReiverTuning
extends Resource
## Numbers for Stephen's Reiver (specs/stephens-reiver). All are first guesses [Guess].
## What one spell does on its own is in its file in data/abilities/stephens_reiver/.
## Stored in res://data/tuning/reiver.tres.

@export_group("Long gun")
@export var gun_damage: float = 180.0
@export var gun_seconds: float = 0.85
@export var gun_reach: float = 70.0
## Help with aiming, in metres around a body.
@export var slack: float = 0.12
## The share of a body's height above which a hit is a weak spot, and what it is worth.
@export var weak_from: float = 0.76
@export var weak_multiplier: float = 1.35
## Aiming through the stone: how much closer things look, and how much slower you walk.
@export var zoom: float = 2.6
@export var zoom_seconds: float = 0.14
@export var aim_speed: float = 0.55
## Right click shorter than this is the Hard Hit.
@export var tap_seconds: float = 0.2

@export_group("Fury and the row")
@export var fury_max: float = 100.0
@export var fury_per_hit: float = 7.0
@export var fury_per_row: float = 2.0
@export var row_best: int = 5
@export var fury_weak_spot: float = 6.0
@export var quiet_seconds: float = 3.0
@export var drain_per_second: float = 9.0
@export var crown_hits: int = 5
@export var crown_seconds: float = 15.0
@export var crown_multiplier: float = 1.5

@export_group("Heartseeker")
@export var heart_base: float = 380.0
@export var heart_per_fury: float = 21.0
@export var heart_far: float = 45.0
@export var heart_far_bonus: float = 0.4
@export var heart_width: float = 0.35
## The share of Fury you keep when it hits nobody, and how hard it pushes you back.
@export var heart_miss_keeps: float = 0.5
@export var heart_kick: float = 3.5

@export_group("Two guns")
@export var twin_seconds: float = 0.42
@export var twin_reach: float = 3.8
@export var twin_cut: float = 125.0
@export var twin_blast: float = 290.0
@export var twin_blast_reach: float = 7.0
@export var twin_degrees: float = 100.0
@export var twin_fury: float = 5.0
## Two guns shoot no further than this.
@export var twin_heart_reach: float = 14.0
## Fury for losing one per cent of your health.
@export var fury_per_percent_lost: float = 1.5
@export var rage_seconds: float = 6.0
@export var rage_extra: float = 2.0
@export var rage_longest: float = 9.0
@export var rage_haste: float = 0.25
@export var rage_speed: float = 0.2
@export var rage_heal: float = 0.012

@export_group("Spells")
@export var boots_back: float = 17.0
@export var boots_up: float = 12.0
## How hard you fall with the wings open, and the fastest you drop.
@export var wings_gravity: float = 0.3
@export var wings_fastest: float = 3.2
@export var trick_shots: int = 3
@export var thorn_seconds: float = 2.0
@export var fire_tick: float = 110.0
@export var fire_ticks: int = 6
## Shields that cold iron breaks.
@export var iron_breaks: Array[StringName] = []
@export var iron_damage: float = 1.6
@export var string_fury: float = 25.0
@export var last_word_below: float = 0.25
@export var last_word_fury: float = 50.0
@export var charge_fury: float = 35.0
@export var charge_stun: float = 1.2
@export var shrug_share: float = 0.8
## A hit counts as heavy above this share of your health.
@export var shrug_heavy: float = 0.05
@export var duel_deal: float = 0.25
@export var duel_take: float = 0.15
@export var dance_seconds: float = 4.0
@export var day_haste: float = 0.3
@export var band_radius: float = 4.5

@export_group("Passives")
@export var solid_floor: float = 1.1
@export var solid_crit: float = 1.25
@export var steady_seconds: float = 1.0
@export var steady_bonus: float = 0.3
@export var fools_fury: float = 1.5
@export var song_speed: float = 0.04
