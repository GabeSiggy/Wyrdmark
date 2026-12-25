class_name AbilityArt
extends Resource
## The drawings behind ability icons (res://data/ui/ability_art.tres, ability-screen spec U19).
## Everything is drawn on a 100 x 100 grid. To give a new ability a picture, add a line for its id
## to `abilities`. An ability without one gets a rune made from its name, so nothing is ever blank.

## Ability id -> {"glyph": name in glyphs, "tint": name in schools}.
@export var abilities: Dictionary = {}
## School -> [dark plate colour, bright picture colour].
@export var schools: Dictionary = {}
## Kind of ability -> the outline of its icon, as points.
@export var frames: Dictionary = {}
## Kind -> how much of the frame the picture fills, and how far to nudge it.
@export var glyph_scale: Dictionary = {}
@export var glyph_offset: Dictionary = {}
## Picture name -> drawing steps: ["poly", points], ["line", points, width], ["dot", x, y, r],
## ["ring", x, y, r, width], ["arc", x, y, r, from, to, width]. "cut..." steps use the plate colour.
@export var glyphs: Dictionary = {}

static var _shared: AbilityArt


static func shared() -> AbilityArt:
	if _shared == null:
		_shared = load("res://data/ui/ability_art.tres")
	return _shared
