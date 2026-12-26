class_name EnemyData
extends Resource
## One enemy type (res://data/enemies/*.tres). Health and damage here are for 1 player on Normal;
## Game.enemy_health_scale() and enemy_damage_scale() apply party size and the Mark.

@export var id: StringName
@export var display_name: String = ""
@export var family: String = ""
## melee, ranged, caster, elite, swarm, control
@export var role: StringName = &"melee"
@export var max_health: float = 10000.0
@export var move_speed: float = 4.0
@export var attack_range: float = 2.5
@export var attack_damage: float = 300.0
@export var attack_interval: float = 2.0
@export var aggro_radius: float = 14.0
@export var body_color: Color = Color(0.5, 0.5, 0.5)
@export var body_height: float = 2.0
@export var body_radius: float = 0.5
## A model made in Blender (assets/models/*.glb). Empty = the shapes-in-code model (models spec V15).
@export var rigged_model: PackedScene = null
## Metres from the palm to the business end of the weapon. Above 0 means `rigged_model` is a semi-realistic
## model from tools/blender/folk.py (models spec V44).
@export var weapon_tip: float = 0.0
## How tall `rigged_model` was built, in metres. It is stretched to `body_height`.
@export var model_height: float = 2.0

@export_group("Special ability")
## cleave, harpoon, brine_bolt, grave_chill, keen, ward_glyph, shell_up, strangle, spray, none
@export var special: StringName = &"none"
@export var special_name: String = ""
@export var special_interval: float = 10.0
@export var special_cast_time: float = 1.5
@export var special_damage: float = 0.0
@export var special_radius: float = 6.0
@export var special_angle: float = 90.0
@export var special_interruptible: bool = false

@export_group("Pull pressure threats (dungeon spec D27 to D30)")
## Threat each auto-attack stacks on the player: &"bleed", &"rot", &"sunder" or &"" for none.
@export var on_hit_threat: StringName = &""
## Name players see for that threat (Salt Wound, Barrow Rot, Rune Sunder).
@export var threat_name: String = ""
## Frenzies below this share of health (0.3 = 30%). 0 = never.
@export var frenzy_below: float = 0.0
## Seconds between Drowning Hush silence casts (interruptible). 0 = never casts it.
@export var silence_interval: float = 0.0
@export var silence_cast_time: float = 2.5
@export var silence_name: String = ""

@export_group("Special kinds")
## A thing you can hit but that never moves or fights: a Soul Urn, grave hands, the harpoon chain.
@export var inert: bool = false
## Aimed abilities do nothing from the front (the huscarl shield-bearer).
@export var blocks_aimed_front: bool = false

## Seconds until it fades on its own (Hunt ghosts). 0 = never.
@export var lifetime: float = 0.0
