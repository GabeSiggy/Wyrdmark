class_name LootTable
extends Resource
## Loot for one dungeon (res://data/dungeons/saltgrave/loot.tres). See the dungeon spec "Loot table"
## and the gearing spec "Loot". All odds are first guesses.

@export var rarity_order: Array[String] = ["White", "Green", "Blue", "Purple", "Orange", "Cyan"]
## Personal loot split per boss kill: gear, materials only, both.
@export var gear_chance: float = 0.70
@export var mats_chance: float = 0.20
@export var both_chance: float = 0.10
## Drops per boss kill by party size (1, 2, 3 players), plus a small chance of one more. Extra chance is a [Guess].
@export var drops_by_party_size: Array[int] = [1, 1, 2, 2, 3]
@export var extra_drop_chance: float = 0.10
@export var base_item_level: int = 100
@export var recipe_base_chance: float = 0.05
@export var feat_bonus_per_feat: float = 0.0125
@export var clear_bonus_per_clear: float = 0.0005
## Materials. Shared ones (gearing spec) are used by enchants everywhere; each dungeon also drops
## its own material that its enchants (the Tidebound set and its boss recipes) need. [Guess] counts.
@export var common_material: String = "Rune Dust"
@export var common_count: Vector2i = Vector2i(2, 5)
@export var uncommon_material: String = "Sigil Shards"
@export var uncommon_count: Vector2i = Vector2i(0, 2)
@export var dungeon_material: String = "Drowned Salt"
@export var dungeon_count: Vector2i = Vector2i(1, 3)
@export var polish_item: String = "Polishing Grit"
@export var rune_stone_chance: float = 0.5
@export var polish_chance: float = 0.15
@export var rune_types: Array[String] = ["Fire", "Frost", "Storm", "Earth", "Haste", "Crit", "Mastery", "Versatility", "Stamina", "Might"]
## Secondary stat weights for random rolls.
@export var stat_weights: Dictionary = {"Crit": 30, "Haste": 30, "Mastery": 20, "Versatility": 20}
## boss id -> {items, slots, rarity: {name: chance}, recipe, favored_runes, orange, cyan}
@export var bosses: Dictionary = {}
