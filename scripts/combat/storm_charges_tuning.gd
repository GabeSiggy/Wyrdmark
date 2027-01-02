class_name StormChargesTuning
extends Resource
## Numbers for the Stormcaller's water and lightning charges in the four-spell trial
## (specs/four-spells FS7 to FS12). All are first guesses [Guess].
## Stored in res://data/tuning/storm_charges.tres.

@export_group("Charges")
## The most on one enemy, both kinds together.
@export var limit: int = 6
## They are gone this long after the last one was added.
@export var seconds: float = 15.0
## After a kill at most this many come back to you, and circle you for so long.
@export var returned: int = 3
@export var returned_seconds: float = 30.0
## Ability id -> how many charges it puts on what it hits. Its kind is the kind of its vow.
@export var builds: Dictionary[StringName, int] = {}
## Downpour adds its charge every this many pulses, and Ball Lightning every this many zaps.
@export var downpour_pulses: int = 3
@export var ball_zaps: int = 2
## Static an extra charge gives when the enemy is already full.
@export var static_per_extra: int = 1

@export_group("The other element")
## Speed for each water charge a lightning spender uses, and for how long.
@export var speed_per_water: float = 0.05
## Casting speed for each lightning charge a water spender uses.
@export var haste_per_lightning: float = 0.05
@export var bonus_seconds: float = 6.0
## Tidecaller: a water spender heals this share of max health for each water charge.
@export var tidecaller_heal: float = 0.01

@export_group("Spenders")
## Ability id -> damage with no charges, and what each charge of its own element adds.
@export var spend: Dictionary[StringName, Vector2] = {}
## Thunderhead with six charges: what everyone else near the target takes.
@export var thunderhead_all: float = 1500.0
@export var thunderhead_radius: float = 8.0
## Skyspear with six charges: the share of its damage it does again on the way back.
@export var skyspear_return: float = 0.5
@export var hammerfall_radius: float = 6.0
@export var hammerfall_stun: float = 1.5
@export var mantle_reach: float = 15.0
@export var mantle_shield_per_water: float = 0.033
## What one burst of the mantle does to everyone near you, and the shortest time between two.
@export var mantle_burst: float = 500.0
@export var mantle_burst_apart: float = 0.5
@export var hanging_tick: float = 400.0

@export_group("Words")
## Ability file -> what it says in the trial.
@export var tooltips: Dictionary[String, String] = {}
