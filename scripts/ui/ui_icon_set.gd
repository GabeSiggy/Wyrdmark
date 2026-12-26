class_name UiIconSet
extends Resource
## The small icons of the compass and the awards (data/ui/icons.tres). A PNG in `picture_folder`
## named after the icon replaces its drawing, with no other change.

@export_dir var picture_folder: String = ""
## Icon name -> drawing steps on a 100 x 100 grid: ["poly", points], ["line", points, width],
## ["dot", x, y, r], ["ring", x, y, r, width], ["arc", x, y, r, from, to, width].
@export var glyphs: Dictionary = {}

static var _shared: UiIconSet
var _pictures: Dictionary = {}


static func shared() -> UiIconSet:
	if _shared == null:
		_shared = load("res://data/ui/icons.tres")
	return _shared


func picture(id: StringName) -> Texture2D:
	if not _pictures.has(id):
		var path := "%s/%s.png" % [picture_folder, id]
		_pictures[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _pictures[id]


func has(id: StringName) -> bool:
	return glyphs.has(String(id)) or picture(id) != null
