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
