class_name ShownNames
extends Resource
## The one place that turns a saved name into the name players read (hollow-courts spec HC2 to HC4).
## Items are saved by name, so renaming one in the data would lose people's items. Instead the old
## name stays in saves and data, and screens show ShownNames.of(name). To rename an item, add a
## line to res://data/names.tres.

const PATH := "res://data/names.tres"

## Saved name -> shown name.
@export var names: Dictionary[String, String] = {}
## Start of a saved name -> start of the shown one, for names built from parts ("Rune stone: Fire").
@export var starts: Dictionary[String, String] = {}

static var _list: ShownNames


static func list() -> ShownNames:
	if _list == null:
		_list = load(PATH) as ShownNames
	return _list


## The name to show for a saved one. Names that aren't listed come back unchanged.
static func of(saved: Variant) -> String:
	var text := str(saved)
	var all := list()
	if all.names.has(text):
		return all.names[text]
	for start: String in all.starts:
		if text.begins_with(start):
			return all.starts[start] + of(text.trim_prefix(start))
	return text


## The shown name of a bag item.
static func of_item(item: Dictionary) -> String:
	return of(item.get("name", "?"))
