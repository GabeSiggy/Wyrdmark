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
## cleave, harpoon, brine_bolt, grave_chill, keen, ward_glyph, shell_up, strangle, spray, none.
## In the bog: drag_under, wail, slean_swing, false_light, herd, dazzle, glamour, briar_ward, oar_throw, mimic
@export var special: StringName = &"none"
@export var special_name: String = ""
@export var special_interval: float = 10.0
@export var special_cast_time: float = 1.5
@export var special_damage: float = 0.0
@export var special_radius: float = 6.0
@export var special_angle: float = 90.0
@export var special_interruptible: bool = false
## Off = no warning on the ground for the special. The pose and the cast bar stay.
@export var special_warned: bool = true

@export_group("Bog specials (Wispmire spec, trash table)")
## Which script drives it: "" = Enemy, bog = BogEnemy, changeling = Changeling,
## townsfolk = Townsfolk, collector = Collector.
@export var brain: StringName = &""
## How long the special's effect lasts, in seconds (a root, a glamour, a ward, a pool).
@export var special_seconds: float = 0.0
## How far the special moves a player, in metres.
@export var special_distance: float = 0.0
## Share of damage a ward throws back, and only for hits from farther away than this many metres.
@export var reflect_share: float = 0.0
@export var reflect_beyond: float = 0.0
## Most damage one thrown-back hit can do, before party size and the Mark.
@export var reflect_cap: float = 0.0
## Changelings: how many of a player's abilities a copy can use, and the share of its health a copied
## heal gives back.
@export var mimic_moves: int = 0
@export var mend_share: float = 0.0

@export_group("Forest habits (Glassmere living-forest.md)")
## What a ForestEnemy (brain forest) does: circle, watched, dive, ember, hook or mirror.
@export var habit: StringName = &""
## circle: metres from you while it waits its turn. dive: how wide it flies. hook: closer than this it can't hit you.
@export var habit_radius: float = 0.0
## dive: seconds it hangs low after a dive. hook: seconds until it steps back from you.
@export var habit_seconds: float = 0.0
## How many of a pack attack one player at the same time. Each extra player adds one.
@export var attackers: int = 2
## How far off it still notices you while it sleeps, as a share of aggro_radius.
@export var asleep_share: float = 1.0
## watched: share of damage it takes while someone looks at it.
@export var watched_damage: float = 1.0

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
