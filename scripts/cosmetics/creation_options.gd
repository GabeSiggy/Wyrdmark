class_name CreationOptions
extends Resource
## The choices on the character creation screen (data/cosmetics/creation.tres).

const PATH := "res://data/cosmetics/creation.tres"

## The most characters one player can have (character-select CH8).
@export var max_characters: int = 10
@export var name_min_length: int = 3
@export var name_max_length: int = 16
## Display names; the index is what gets saved.
@export var builds: PackedStringArray = []
## Width multiplier for each build.
@export var build_bulk: PackedFloat32Array = []
@export var heights: PackedStringArray = []
@export var height_scale: PackedFloat32Array = []
@export var skin_tones: PackedColorArray = []
@export var markings: PackedStringArray = []
@export var marking_color: Color = Color(0.2, 0.35, 0.85)
@export var hair_styles: PackedStringArray = []
@export var hair_colors: PackedColorArray = []
@export var beards: PackedStringArray = []


## How many options each look choice has, keyed like CharacterLook's fields.
func counts() -> Dictionary:
	return {
		"build": builds.size(), "height": heights.size(), "skin": skin_tones.size(),
		"markings": markings.size(), "hair_style": hair_styles.size(),
		"hair_color": hair_colors.size(), "beard": beards.size(),
	}
