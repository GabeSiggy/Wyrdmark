class_name DungeonData
extends Resource
## Party-size scaling and difficulty numbers for one dungeon (dungeon spec "Party-size scaling").

@export var display_name: String = ""
## Index 0 = 1 player, 1 = 2 players, 2 = 3 players.
@export var health_by_party_size: Array[float] = [1.0, 1.75, 2.5]
@export var damage_by_party_size: Array[float] = [1.0, 1.1, 1.2]
@export var hard_health_bonus: float = 0.40
@export var hard_damage_bonus: float = 0.25
@export var hard_item_level_bonus: int = 5
## Low Tide feat time limit in seconds.
@export var low_tide_seconds: float = 1200.0
## Causeway wave: damage before party-size and Hard scaling, and seconds between waves.
@export var causeway_wave_damage: float = 400.0
@export var causeway_wave_interval: float = 12.0
## Social aggro: an idle pack joins a fight it can see. A fight counts when an enemy from another
## pack is in combat within this many metres and inside the idle pack's view cone (total angle). [Guess]
@export var social_aggro_radius: float = 12.0
@export var social_aggro_cone_degrees: float = 90.0
## Stonecircle: this many wrong stones ends the event for the run with no Seer's Blessing.
@export var stonecircle_max_mistakes: int = 2
