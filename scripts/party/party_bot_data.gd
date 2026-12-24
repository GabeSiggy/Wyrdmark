class_name PartyBotData
extends Resource
## One stand-in party member (group roles spec, "Party bots"): res://data/party/*.tres.
## Steady numbers, no rotation. They fill the roles your class doesn't until co-op exists.

@export var id: StringName
@export var display_name: String = "Party Bot"
## tank, healer or dps
@export var role: StringName = &"dps"
## The class it stands in for: brings that class's default party buff or curse.
@export var class_id: StringName = &"stormcaller"
## Party buff and curse passives it has slotted (ids from res://data/party_buffs/).
@export var party_buffs: Array[StringName] = []
@export var max_health: float = 10000.0
## Share of damage taken it ignores (the stand-in tank's armour). [Guess]
@export var damage_reduction: float = 0.0
## Damage per second against its enemy, dealt every attack_seconds. [Guess]
@export var damage_per_second: float = 0.0
@export var attack_seconds: float = 1.5
## Threat per point of damage, times this (the tank's 5x, group roles spec G1).
@export var threat_multiplier: float = 1.0
## Where it likes to stand, in metres from its enemy (or from the tank, for the healer).
@export var preferred_range: float = 10.0
@export var move_speed: float = 6.0
## Healer: heals the lowest-health party member this much every heal_seconds. [Guess]
@export var heal_amount: float = 0.0
@export var heal_seconds: float = 1.5
## Tank: taunts an enemy that is attacking someone else, on this cooldown (0 = never taunts).
@export var taunt_cooldown: float = 0.0
@export var taunt_seconds: float = 3.0
@export var body_color: Color = Color(0.5, 0.5, 0.5)
