class_name ProgressionTuning
extends Resource
## Numbers for worn gear, gear score, weekly goals and the Wyrd Cache
## (res://data/progression/progression.tres). See specs/weekly-progression/spec.md.
## Almost all are first guesses ([Guess] in the spec).

@export_group("Worn gear and gear score")
## The 8 slots, in the order they are listed.
@export var slots: Array[String] = ["Head", "Shoulders", "Chest", "Hands", "Waist", "Legs", "Feet", "Weapon"]
## WG1: the White starter set everyone begins in.
@export var starter_item_level: int = 95
@export var starter_rarity: String = "White"
@export var starter_names: Dictionary = {
	"Head": "Wanderer's Hood", "Shoulders": "Wanderer's Mantle", "Chest": "Wanderer's Coat",
	"Hands": "Wanderer's Gloves", "Waist": "Wanderer's Belt", "Legs": "Wanderer's Trousers",
	"Feet": "Wanderer's Boots", "Weapon": "Wanderer's Staff",
}
## WG3.2: gear score -> power. Straight lines between points; flat past the ends.
## Power multiplies damage; max health is multiplied by 0.5 + 0.5 x power (as the F7 tiers did).
@export var power_curve_scores: Array[float] = [95.0, 100.0, 105.0, 110.0, 115.0, 130.0]
@export var power_curve_values: Array[float] = [0.5, 0.6, 0.75, 0.9, 1.0, 1.15]
## WG10: gear track milestones (score and name).
@export var track_scores: Array[float] = [95.0, 100.0, 105.0, 110.0, 115.0]
@export var track_names: Array[String] = ["Starter", "Normal geared", "Ready for Mark 1", "Mark geared", "Best in slot (needs enchants and vows)"]

@export_group("Weekly reset")
## WG5.1: 0 = Sunday ... 2 = Tuesday. Hour in UTC.
@export var reset_weekday: int = 2
@export var reset_hour_utc: int = 0

@export_group("Weekly goals")
@export var goals_per_week: int = 3
## WG7.1: super rare recipe luck added per completed goal, in percentage points.
@export var wyrd_points_per_goal: float = 0.25
## WG6: the pool. stat is what the goal counts: clears, hard_clears, bosses, feats, clean_clears.
@export var goal_pool: Array[Dictionary] = [
	{"id": "clears", "title": "Clear Saltgrave Barrow 3 times", "stat": "clears", "target": 3, "materials": {"Rune Dust": 6, "Sigil Shards": 2}, "weight": 3},
	{"id": "hard_clear", "title": "Clear Saltgrave Barrow at any Mark", "stat": "hard_clears", "target": 1, "materials": {"Sigil Shards": 3, "Polishing Grit": 1}, "weight": 2},
	{"id": "bosses", "title": "Defeat 8 bosses", "stat": "bosses", "target": 8, "materials": {"Rune Dust": 5, "Drowned Salt": 3}, "weight": 2},
	{"id": "feats", "title": "Complete 5 feats", "stat": "feats", "target": 5, "materials": {"Drowned Salt": 4, "Sigil Shards": 1}, "weight": 2},
	{"id": "clean", "title": "Clear Saltgrave Barrow without dying", "stat": "clean_clears", "target": 1, "materials": {"Rune Dust": 4, "Polishing Grit": 1}, "weight": 2},
]

@export_group("Wyrd Cache")
## WG8.1: clears this week needed to unlock choice 1, 2 and 3.
@export var cache_thresholds: Array[int] = [1, 3, 6]
## WG8.4: by run tier (0 Normal, 1 and up = the Mark). Marks past the end of the list use its last entry.
@export var cache_item_level_by_tier: Array[int] = [105, 110]
@export var cache_rarity_by_tier: Array[String] = ["Blue", "Purple"]
