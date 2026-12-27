class_name HubData
extends Resource
## Numbers for the hub town, Runewick (specs/hub-town). Lives in res://data/hub/runewick.tres.
## Every value here is a first guess unless the gearing spec already fixed it.

## Vendor stock. vendor id -> {"title": String, "items": Array of
## {"name", "kind" ("material" or "recipe"), "count" (per purchase), "price" (gold)}}.
@export var vendors: Dictionary = {}
## Gold a vendor pays for one gear piece, by rarity.
@export var sell_price_by_rarity: Dictionary = {}
## Gold a vendor pays for a recipe item.
@export var recipe_sell_price: int = 10
## Salvage yields by rarity: rarity -> {material name: Vector2i(min, max)}. Gearing spec table.
@export var salvage_yields: Dictionary = {}
## Chance for the rarest material in the Purple row (gearing spec: "0 to 1 (25%)").
@export var salvage_bonus_chance: Dictionary = {}
## Enchant recipes. recipe name -> {"slot", "cost": {material: count}} plus what it gives, all
## optional: "stats": {stat: points}, "effects": {name: number} (names in GearStats.EFFECTS, with a
## "text" saying what they do) and "set": the enchant set it belongs to.
@export var enchant_recipes: Dictionary = {}
## Enchant sets (gearing spec R7). set name -> {how many you need: {"text", "stats", "effects"}}.
@export var enchant_sets: Dictionary = {}
## Cost for a recipe that isn't in the list above (e.g. a new boss recipe).
@export var default_enchant_cost: Dictionary = {}
## Timed dummy trial length in seconds (H20).
@export var trial_seconds: float = 60.0
## How many finished fights the meter board lists (H19).
@export var recent_fights_kept: int = 5
