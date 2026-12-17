class_name ClassData
extends Resource
## One playable class, stored in res://data/classes/<class>.tres (classes spec "Data tables").
## The action bar is data: `bar` lists which abilities sit in which slot, so a later loadout
## system (pick some abilities from a bigger pool) only has to change this list.

@export var id: StringName
@export var title: String = ""
@export_enum("Tank", "Healer", "DPS") var role: int = 2
## Folder under res://data/abilities/ holding this class's ability files.
@export var ability_dir: String = ""
## Ability file names in bar order. Slot keys come from ClassCombat.SLOT_ACTIONS.
@export var bar: Array[String] = []
## Rune types this class carves, in the order the help lists them.
@export var rune_types: Array[StringName] = []
