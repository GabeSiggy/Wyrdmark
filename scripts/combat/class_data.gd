class_name ClassData
extends Resource
## One playable class, stored in res://data/classes/<class>.tres (classes spec "Data tables").
## The bar is a Loadout (build-discovery spec): `pool` is every built ability the class can slot,
## and `default_loadout` is what a new character starts with (C23).

@export var id: StringName
@export var title: String = ""
@export_enum("Tank", "Healer", "DPS") var role: int = 2
## Folder under res://data/abilities/ holding this class's ability files.
@export var ability_dir: String = ""
## Every ability file the class can slot, passives included. Build codes store positions in this
## list (B11), so only ever ADD to the end: never remove or reorder an entry.
@export var pool: Array[String] = []
## 12 bar slots in Loadout.SLOT_KINDS order, then 2 passives. "" = empty slot.
@export var default_loadout: Array[String] = []
## Rune types this class carves, in the order the help lists them.
@export var rune_types: Array[StringName] = []


## file -> AbilityData for every ability in the pool.
func load_pool() -> Dictionary:
	var d := {}
	for f in pool:
		var a := load("res://data/abilities/%s/%s.tres" % [ability_dir, f]) as AbilityData
		if a != null:
			d[f] = a
	return d
