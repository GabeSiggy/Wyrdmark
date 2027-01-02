class_name ClassData
extends Resource
## One playable class, stored in res://data/classes/<class>.tres (classes spec "Data tables").
## Everything that differs between classes and isn't combat rules or a model lives here. To add a
## class: make its .tres file, its combat script and its look in ClassModel, then add its id to IDS.
## The bar is a Loadout (build-discovery spec): `pool` is every built ability the class can slot,
## and `default_loadout` is what a new character starts with (C23).

## Every playable class, in the order menus and class stones show them.
const IDS: Array[StringName] = [&"stormcaller", &"barrow_knight", &"ogham_seer", &"wreck_captain", &"grief_binder"]
## Role names, in the order of the `role` setting below.
const ROLES: Array[StringName] = [&"tank", &"healer", &"dps"]
## The same roles as a player reads them.
const ROLE_TITLES: Array[String] = ["Tank", "Healer", "Damage"]

@export var id: StringName
@export var title: String = ""
## Two letters for this class in build codes (B7). Never change one: old codes would stop working.
@export var code: String = ""
## The class's combat rules: a script that extends ClassCombat.
@export var combat_script: Script
## A trial version of the class that the Training Yard can switch on (null = none), and its name.
@export var trial_script: Script
@export var trial_title: String = ""
## What the Training Yard suggests while the trial is on.
@export var trial_hint: String = ""
## Light, air and words for this class on the title and character screens (null = made from its colour).
@export var stage: StageMood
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
@export_group("Look and sound")
@export var body_color: Color = Color.WHITE
@export var trim_color: Color = Color.WHITE
## The Blender model with this class's body and everything it can wear (tools/blender/heroes.py).
@export_file("*.glb") var model: String = ""
## Skin colours to pick from, one for each choice on the creation screen. Empty = the usual ones.
@export var skin_tones: PackedColorArray = []
## Look choices a new character of this class starts with (CharacterLook.BODY_FIELDS). The rest are random.
@export var start_look: Dictionary[String, int] = {}
## Whether hair or a mane shows under the class's own headgear.
@export var hair_shows: bool = false
## Name colour in the HUD.
@export var ui_color: Color = Color.WHITE
@export var stone_color: Color = Color.WHITE
## What the Training Yard suggests you try first.
@export var yard_hint: String = ""


## The data for a class id. An id this version doesn't know (a friend's newer build, an old save)
## gives the first class instead of an error.
static func of(class_id: StringName) -> ClassData:
	return load("res://data/classes/%s.tres" % (class_id if class_id in IDS else IDS[0])) as ClassData


func role_id() -> StringName:
	return ROLES[role]


## file -> AbilityData for every ability in the pool.
func load_pool() -> Dictionary:
	var d := {}
	for f in pool:
		var a := load("res://data/abilities/%s/%s.tres" % [ability_dir, f]) as AbilityData
		if a != null:
			d[f] = a
	return d
