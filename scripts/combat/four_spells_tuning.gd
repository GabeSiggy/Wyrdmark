class_name FourSpellsTuning
extends Resource
## Numbers and first builds for the four-spell trial (specs/four-spells). All are first guesses [Guess].
## Stored in res://data/tuning/four_spells.tres.

## Every cooldown is multiplied by this.
@export_range(0.1, 1.0) var cooldown_scale: float = 0.6
## Class id -> how much harder its spells hit than on the full bar (missing = the same).
@export var spell_power: Dictionary[StringName, float] = {}
## The Wreck Captain's third weapon hit loads this much Shot.
@export var captain_shot: float = 1.0
## Class id -> ability files: spells 1 to 4, movement, passive, passive.
@export var starters: Dictionary[StringName, PackedStringArray] = {}
## Class id -> its combat script in the trial, when it has its own.
@export var scripts: Dictionary[StringName, Script] = {}
## The hard weapon hit on right click that stops a cast. Every class has it (FS13).
@export var hard_hit: AbilityData
## It reaches this much further than the weapon.
@export var hard_hit_reach: float = 1.0
