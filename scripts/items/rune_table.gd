class_name RuneTable
extends Resource
## The v1 runes and their fusion tables (gearing spec "Runes in v1", "Fusion tier template",
## "Same-rune fusion"), stored in res://data/runes/rune_table.tres. All numbers are data.

## One entry per rune: {"name", "kind" ("stat" or "element"), "min", "max", "unit" ("" or "%")}.
@export var runes: Array[Dictionary] = []
## Tier template for two different runes, rarest last. Each: {"id", "name", "chance",
## "low", "high"} where low/high are the share of each rune's max value that the stats roll in.
@export var tiers: Array[Dictionary] = []
## Tiers for the same rune twice (Pure). Each: {"id", "name", "chance", "note"}.
@export var pure_tiers: Array[Dictionary] = []
## Pure fusion value as a share of one rune's max (Pure = 150%) [Guess].
@export var pure_boost: float = 1.5
## Pure, drained: how much of a random other secondary stat is lost [Guess].
@export var pure_drain_fraction: float = 0.05
## Family name for each pair, key "A+B" with names sorted A to Z. Same-rune pairs: "Pure <rune>".
@export var families: Dictionary = {}
## Designed twists: pair key -> {tier id: text}. Pairs not listed use `default_twists`.
@export var twists: Dictionary = {}
## What a designed twist does in a fight: pair key -> {tier id: [effect ids]}. GearStats counts them
## and VowEffects runs them.
@export var twist_effects: Dictionary = {}
## Tier id -> twist text for pairs whose twist is not designed yet.
@export var default_twists: Dictionary = {}
## Pair key -> class id, for class-specific fusions (none in v1). They are hidden from other classes.
@export var class_specific: Dictionary = {}
