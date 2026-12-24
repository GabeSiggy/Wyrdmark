class_name LoadoutBook
extends RefCounted
## The 3 saved loadouts of one class and which one is active (C22, B4, B5). Pure data.

const SAVED_COUNT := 3

var loadouts: Array[Loadout] = []
var active: int = 0


## A fresh book: every save slot starts as the class's default loadout (C23).
static func with_default(default_loadout: Loadout) -> LoadoutBook:
	var b := LoadoutBook.new()
	for i in SAVED_COUNT:
		var l := default_loadout.copy()
		l.name = "Loadout %d" % (i + 1)
		b.loadouts.append(l)
	return b


func current() -> Loadout:
	return loadouts[active]


func to_dict() -> Dictionary:
	var list: Array = []
	for l in loadouts:
		list.append(l.to_dict())
	return {"active": active, "loadouts": list}


## Reads a saved book. Any save slot that is missing or no longer valid (an ability was renamed)
## falls back to the default loadout, so an old save can never leave the bar broken.
static func from_dict(d: Dictionary, default_loadout: Loadout, kinds: Dictionary) -> LoadoutBook:
	var b := with_default(default_loadout)
	var list: Array = d.get("loadouts", [])
	for i in mini(list.size(), SAVED_COUNT):
		if list[i] is Dictionary:
			var l := Loadout.from_dict(list[i])
			if l.is_valid(kinds):
				b.loadouts[i] = l
	b.active = clampi(int(d.get("active", 0)), 0, SAVED_COUNT - 1)
	return b
