class_name GearTuning
extends Resource
## Every number that turns gear into fight stats (res://data/progression/gear_stats.tres).
## Rules: specs/gearing/spec.md, "Stats in fights" (R17 to R24). All are first guesses.

const PATH := "res://data/progression/gear_stats.tres"

@export_group("Item level and rolls (R17, R18)")
@export var rarity_item_level: Dictionary[String, int] = {}
## How many random stats a piece rolls, by rarity.
@export var rolled_stats: Dictionary[String, int] = {}
## The middle roll of one stat on an item level 100 piece, and how much it grows per item level.
@export var points_at_100: float = 40.0
@export var points_per_level: float = 0.02
@export var roll_low: float = 0.8
@export var roll_high: float = 1.2
## From this share of the middle roll, a stat is marked as well rolled.
@export var well_rolled: float = 1.1

@export_group("What 100 points give (R18)")
@export var crit_per_100: float = 0.035
@export var haste_per_100: float = 0.022
@export var might_per_100: float = 0.018
@export var versatility_per_100: float = 0.014
@export var versatility_reduction_per_100: float = 0.007
@export var stamina_per_100: float = 0.025
## Versatility never takes away more than this share of the damage you take.
@export var max_damage_reduction: float = 0.3
## Mastery does something else for each class. class id -> share per 100 points, and its text.
@export var mastery_per_100: Dictionary[StringName, float] = {}
@export var mastery_text: Dictionary[StringName, String] = {}

@export_group("Element vows (R19)")
## element -> damage schools it strengthens fully. Other hits get `off_school_share` of it.
@export var element_schools: Dictionary[String, PackedStringArray] = {}
@export var off_school_share: float = 0.5
## element -> multiplier when the target is Soaked, and when it stands on peat.
@export var element_on_soaked: Dictionary[String, float] = {}
@export var element_on_peat: Dictionary[String, float] = {}

@export_group("Pure vows (R21)")
@export var wave_low: float = 10.0
@export var wave_high: float = 30.0
@export var wave_points_per_second: float = 1.0

@export_group("Phoenix (R21)")
@export var burning_max_stacks: float = 20.0
## Share of max health lost each second, per stack.
@export var burning_health_per_stack: float = 0.005
## Stacks lost each second.
@export var burning_fade_moving: float = 1.0
@export var burning_fade_still: float = 0.5
## Blessed: each crit adds this much Fire vow (percent), up to a cap.
@export var ember_per_crit: float = 0.6
@export var ember_max: float = 3.0
@export var ember_seconds: float = 8.0
## Mythic: chance per cast and worn Mythic Phoenix to open the Rebirth window.
@export var rebirth_chance: float = 0.02
@export var rebirth_window_seconds: float = 20.0
@export var rebirth_crit_damage: float = 0.25
@export var rebirth_crit_seconds: float = 10.0
@export var rebirth_cooldown_seconds: float = 900.0

@export_group("Old saves (R23)")
## Element vows sworn before R19 rolled 2% to 4%. This brings them to today's range.
@export var old_element_scale: float = 0.6


static func get_default() -> GearTuning:
	return load(PATH) as GearTuning


## Item level of a piece: its rarity's level plus what the Mark adds.
func level_of(rarity: String, bonus: int = 0) -> int:
	return int(rarity_item_level.get(rarity, 100)) + bonus


## The middle roll of one stat at an item level.
func middle_roll(item_level: int) -> float:
	return points_at_100 * maxf(0.0, 1.0 + points_per_level * (item_level - 100))
