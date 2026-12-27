class_name BalanceKnightTuning
extends Resource
## Numbers for the trial balance-scale Knight (data/tuning/balance_knight_tuning.tres). All [Guess].

@export_group("The scale")
## Steps from level to either end.
@export var reach: int = 10
## Steps out before you count as being on a side.
@export var lean_from: int = 4
@export var steps_per_vow: int = 2
## Steps moved by a vow that pulls against the way the scale leans.
@export var steps_back_per_vow: int = 4
## Attacks whose vow doesn't move the scale. Barrow Cleave is the attack you press while the rest recovers.
@export var never_tips: Array[StringName] = [&"barrow_cleave"]

@export_group("What each step does")
@export var grave_reduction_per_step: float = 0.02
@export var grave_healing_cut_per_step: float = 0.03
@export var blood_lifesteal_per_step: float = 0.03
@export var blood_damage_taken_per_step: float = 0.01
## Extra damage while the scale is level.
@export var level_damage_bonus: float = 0.05

@export_group("Spenders")
@export var spender_grit: float = 40.0
## Grit Marrow Rend and Leeching Strike give.
@export var builder_grit: float = 10.0
## Grit Barrow Cleave gives.
@export var cleave_grit: float = 10.0
## Leeching Strike is the main way to Blood, so it comes back as often as Marrow Rend does for Grave.
@export var leeching_cooldown: float = 8.0
## Grit for each 1% of max health lost. The normal Knight gets 1, but it has less Grit from its own attacks.
@export var grit_per_percent_lost: float = 1.0
## Spenders deal this many times their normal damage, so spending beats building.
@export var spender_damage: float = 1.0
## After a fight the scale stays and Grit doesn't drain for this long, so a pull can start from the last one.
@export var keep_seconds: float = 10.0
## What one spender counts as, by side: how many vows of each kind.
@export var vows_level: Array[StringName] = [&"grave", &"grave"]
@export var vows_grave: Array[StringName] = [&"grave", &"bone"]
@export var vows_blood: Array[StringName] = [&"grave", &"blood"]
@export var vows_crown: Array[StringName] = [&"grave", &"bone", &"blood"]

@export_group("Turn the Scale")
@export var turn_ability: AbilityData
## The bar button Turn the Scale replaces, if it is there. Otherwise the last flex button.
@export var turn_replaces: StringName = &"rot_field"
## The next spender within this many seconds of a turn gets its bonus.
@export var turn_bonus_seconds: float = 5.0

@export_group("Words")
## Ability file name -> tooltip while the trial is on.
@export var tooltips: Dictionary[String, String] = {}
