class_name ZoneData
extends Resource
## Numbers for one open zone (zone spec, specs/cairnmoor/spec.md). Game.enemy_health_scale() and
## enemy_damage_scale() read the scaling fields while you are in the zone (Z4), so the field names
## match DungeonData's.

@export var display_name: String = ""

@export_group("Scaling (Z4)")
## Index 0 = 1 player, 1 = 2 players, 2 = 3 players, up to 5. Lighter than a dungeon. [Guess]
@export var health_by_party_size: Array[float] = [0.8, 1.4, 2.0, 2.6, 3.2]
@export var damage_by_party_size: Array[float] = [0.85, 0.95, 1.05, 1.15, 1.25]
## The zone has no Hard mode, so these stay 0.
## Extra health for idle pack enemies (dungeons have the same knob).
@export var trash_health_multiplier: float = 1.0
@export var hard_health_bonus: float = 0.0
@export var hard_damage_bonus: float = 0.0

@export_group("Weather (Z5 to Z7)")
@export var clear_seconds: float = 90.0
@export var squall_seconds: float = 30.0
## While a squall lasts, anyone in the open gets Soaked for this long, refreshed every tick.
@export var squall_soak_seconds: float = 6.0
@export var squall_tick_seconds: float = 0.5
## Ring radius around a cairn (or under the Shieling roof) that keeps the rain off.
@export var shelter_radius: float = 6.0
## Ground effects (Ogham Stone, Rot Field) placed inside a cairn ring last this much longer (Z8).
@export var cairn_ground_bonus: float = 0.5

@export_group("Events (Z9 to Z18)")
## Seconds after you arrive before the first event starts.
@export var first_event_delay: float = 8.0
## Score for each second spent on an objective (defending in the hut ring, carving a cairn).
@export var objective_points_per_second: float = 300.0
## Share of the top score needed for Gold and Silver. Anyone who took part gets at least Bronze.
@export var gold_fraction: float = 0.6
@export var silver_fraction: float = 0.3
## Rewards by tier: index 0 = Bronze, 1 = Silver, 2 = Gold.
@export var tier_rune_dust: Array[int] = [2, 4, 6]
@export var tier_sigil_shards: Array[int] = [0, 0, 1]
## Waystone Stride (Z18): out-of-combat speed bonus and how long it lasts.
@export var stride_speed_bonus: float = 0.15
@export var stride_seconds: float = 600.0
@export var respawn_seconds: float = 3.0
