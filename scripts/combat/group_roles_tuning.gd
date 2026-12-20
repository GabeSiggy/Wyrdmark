class_name GroupRolesTuning
extends Resource
## Group role numbers (group roles spec): threat, taunt and party buffs.
## Lives in res://data/tuning/group_roles.tres. All are first guesses to tune in playtests.
## The Barrow Knight's threat multiplier and taunt length stay in barrow_knight_tuning.tres.

@export_group("Threat")
## Threat per point of healing actually done, split evenly between every enemy in combat (G2). [Guess]
@export var heal_threat_per_point: float = 0.5
## Someone must beat the current target's threat by this share to take it over (G3). [Guess]
@export var switch_margin: float = 0.1
## A taunt puts the taunter this share above the current top threat (G6). [Guess]
@export var taunt_bonus: float = 0.1
## Threat given to the nearest party member when an enemy engages without being hit (G4).
@export var pull_threat: float = 1.0
## A non-tank sees a threat warning at this share of the top threat (G11). [Guess]
@export var threat_warning_share: float = 0.9

@export_group("Party buffs")
## Party buffs only turn on in a party at least this big (G9). [Guess] 2: solo keeps Lone Path only.
@export var party_buff_min_party_size: int = 2
## Barrow Oath (Barrow Knight): extra max health for the party. [Guess]
@export var barrow_oath_max_health: float = 0.05
## Grove Blessing (Ogham Seer): extra healing received for the party. [Guess]
@export var grove_blessing_healing_taken: float = 0.05
## Charged Air (Stormcaller): extra damage dealt for the party. [Guess]
@export var charged_air_damage: float = 0.03


static func load_default() -> GroupRolesTuning:
	return load("res://data/tuning/group_roles.tres") as GroupRolesTuning
