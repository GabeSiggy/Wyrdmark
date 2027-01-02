class_name ForestLife
extends Resource
## Every number behind Glassmere's packs, animals, fire and opening (specs/glassmere/living-forest.md).

@export_group("Packs")
## place, members, extras (one per extra player), and what they do when you find them: asleep or "".
@export var packs: Array[Dictionary] = []
## Ways the patrols walk, back and forth: name, members, stops (places in order).
@export var patrols: Array[Dictionary] = []
@export var pack_gap_metres: float = 24.0
@export var quiet_places: Array[StringName] = []
@export var patrol_speed: float = 2.0
@export var patrol_sign_metres: float = 16.0
## Seconds until the next ones in a pack get their turn to attack.
@export var turn_seconds: float = 3.2

@export_group("The Stilled")
## Half of what a player sees, in degrees from the middle of the screen.
@export var view_half_angle: float = 46.0
@export var watch_metres: float = 45.0
@export var dark_watch_metres: float = 7.0

@export_group("Fire in the leaves")
@export var fire_radius: float = 1.7
@export var fire_warning_seconds: float = 0.9
@export var fire_seconds: float = 5.0
@export var fire_spread_seconds: float = 1.1
@export var fire_most_spots: int = 9
@export var fire_damage: float = 420.0
## Enemies burn harder than you, so leading them in is worth it.
@export var fire_enemy_damage: float = 1500.0

@export_group("Reflections")
@export var drop_after_seconds: float = 25.0
@export var drop_warning_seconds: float = 2.6
@export var drop_radius: float = 2.4
@export var drop_damage: float = 1400.0

@export_group("Animals")
## species, how many groups in the whole forest, smallest and biggest group, metres at which it looks up
## and at which it leaves, and metres a second when it runs.
@export var animals: Array[Dictionary] = []
@export var animal_gap_from_packs: float = 18.0
## Further than this from every player an animal stands still and costs nothing.
@export var animal_awake_metres: float = 70.0
@export var fight_scares_metres: float = 34.0
@export var come_back_seconds: float = 45.0
@export var caught_share: float = 0.3
@export var caught_wakes_metres: float = 7.0

@export_group("The lake opens")
@export var bosses_needed: int = 3
@export var look_seconds: float = 13.0

@export_group("The flip")
@export var fall_seconds: float = 6.5
@export var final_health: float = 60000.0
@export var shard_damage: float = 1600.0
@export var final_shard_radius: float = 3.2
## Seconds between two falls of splinters.
@export var final_pause_seconds: float = 4.5
## How long a Stillness lasts, and how many splinters hang over you in it.
@export var final_still_seconds: float = 5.0
@export var final_shards: int = 14


static func load_default() -> ForestLife:
	return load("res://data/dungeons/glassmere/forest_life.tres") as ForestLife
