class_name AbilityArt
extends Resource
## What ability icons look like (res://data/ui/ability_art.tres, ability-screen spec U19 and U23).
## An ability's painted picture is `<picture_folder>/<ability id>.png`, or .jpg if there is no png.
## Without one, its drawing from `glyphs` shows (on a 100 x 100 grid), and without that, a rune made
## from its name, so nothing is ever blank. A new ability also needs a line in `abilities` for its
## school colour.

## Ability id -> {"glyph": name in glyphs, "tint": name in schools}.
@export var abilities: Dictionary = {}
## School -> [dark plate colour, bright picture colour].
@export var schools: Dictionary = {}
## False shows the drawings everywhere, even where a painted picture exists.
@export var show_pictures: bool = true
## Where the painted pictures are.
@export_dir var picture_folder: String = ""
## Kind -> how much of its picture shows, for outlines that cut off the corners. 1 is the whole
## picture's width, 1.3 leaves room around it. Kinds not listed use 1.
@export var picture_fit: Dictionary = {}
## Kind of ability -> the outline of its icon, as points.
@export var frames: Dictionary = {}
## Kind -> how much of the frame the picture fills, and how far to nudge it.
@export var glyph_scale: Dictionary = {}
@export var glyph_offset: Dictionary = {}
## Picture name -> drawing steps: ["poly", points], ["line", points, width], ["dot", x, y, r],
## ["ring", x, y, r, width], ["arc", x, y, r, from, to, width]. "cut..." steps use the plate colour.
@export var glyphs: Dictionary = {}

static var _shared: AbilityArt
var _pictures: Dictionary = {}


static func shared() -> AbilityArt:
	if _shared == null:
		_shared = load("res://data/ui/ability_art.tres")
	return _shared


## The painted picture of an ability, or null if it has none or pictures are switched off (U23).
func picture(id: StringName) -> Texture2D:
	if not show_pictures:
		return null
	if not _pictures.has(id):
		_pictures[id] = _load_picture(id)
	return _pictures[id]


func _load_picture(id: StringName) -> Texture2D:
	var path := "%s/%s.png" % [picture_folder, id]
	if not ResourceLoader.exists(path):
		path = path.trim_suffix("png") + "jpg"
	if not ResourceLoader.exists(path):
		return null
	var image := (load(path) as Texture2D).get_image()
	# Icons are shown about ten times smaller than they are painted. Without smaller copies they
	# sparkle. Making them here means a new picture needs no import settings.
	if not image.has_mipmaps():
		image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
