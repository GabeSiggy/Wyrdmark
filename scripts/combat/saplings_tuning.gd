class_name SaplingsTuning
extends Resource
## Numbers for the sapling Seer of the four-spell trial (specs/four-spells FS14 to FS20).
## All are first guesses [Guess], except the limit of 5 and the 15 seconds, which the owner gave.
## Stored in res://data/tuning/saplings.tres.

@export_group("Saplings")
@export var limit: int = 5
@export var seconds: float = 15.0
@export var return_seconds: float = 4.0
## Which sapling an ability grows.
@export var grows: Dictionary[StringName, StringName] = {}
@export var birch_heal: float = 1700.0
@export var birch_reach: float = 25.0
@export var rowan_shield: float = 0.09
@export var hawthorn_scratch: float = 40.0
@export var hawthorn_scratch_seconds: float = 1.5
@export var hawthorn_hit: float = 220.0
@export var hawthorn_bleed: float = 80.0
@export var hawthorn_bleed_seconds: float = 5.0
@export var hawthorn_root: float = 1.5
@export var willow_hit: float = 260.0
@export var willow_weaken: float = 0.15
@export var willow_weaken_seconds: float = 6.0
## How far a sapling reaches for somebody when it sits on nobody.
@export var act_reach: float = 12.0

@export_group("Things you raise")
@export var raised_limit: int = 3
@export var circle_heal: float = 420.0
@export var pillar_hit: float = 110.0
@export var pillar_pulse: float = 2.0
@export var pillar_reach: float = 4.0
@export var break_radius: float = 8.0
@export var break_heal: float = 1500.0
@export var break_hit: float = 520.0
## Breaking the big ring of stones sets saplings off at this strength.
@export var ring_power: float = 2.0
@export var wall_slow: float = 0.45

@export_group("Spenders")
@export var menhir_count: int = 2
@export var menhir_hit: float = 620.0
@export var quake_count: int = 3
@export var quake_hit: float = 480.0
@export var quake_answer_reach: float = 10.0
@export var wall_grows: float = 2.0
@export var treant_cost: int = 5
@export var treant_seconds: float = 14.0
@export var treant_beat: float = 1.5
@export var treant_heal: float = 700.0
@export var treant_hit: float = 220.0
@export var treant_bleed: float = 65.0
@export var treant_interrupt_apart: float = 3.0
@export var treant_reach: float = 25.0

@export_group("Hooves and antlers")
@export var rush_hit: float = 620.0
@export var rush_boss_bonus: float = 1.5
@export var rush_push: float = 6.0
@export var rush_stun: float = 2.0
@export var stomp_slow: float = 0.4
@export var stomp_slow_seconds: float = 4.0
@export var willow_silence: float = 1.5

@export_group("Passives")
@export var arms_limit: int = 7
@export var arms_power: float = 0.8
@export var quick_return: float = 1.6
## What an ability is called and says in the trial, and its other numbers: file -> {property: value}.
@export var changes: Dictionary[String, Dictionary] = {}
