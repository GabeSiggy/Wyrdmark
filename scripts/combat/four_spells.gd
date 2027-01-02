class_name FourSpells
extends RefCounted
## The four-spell trial (specs/four-spells): left click, four spells on 1 to 4, and one movement
## ability on Shift. Off by default. The twelve-key bar stays as it is while this is off.
## Pure rules, no scene nodes, so they can be unit tested. Numbers: data/tuning/four_spells.tres.

## On for this run. Never saved: a restart is always the normal game.
static var on: bool = false

## A second way to play a class, when it has one: "fury" is Stephen's Reiver with two guns.
static var variant: StringName = &""

const SPELLS := 4
## Shift's place on the twelve-key bar. A build keeps the same shape in both versions.
const MOVE_SLOT := 8
const OPEN: Array[int] = [0, 1, 2, 3, MOVE_SLOT]


static var _tuning: FourSpellsTuning


static func tuning() -> FourSpellsTuning:
	if _tuning == null:
		_tuning = load("res://data/tuning/four_spells.tres") as FourSpellsTuning
	return _tuning


## The class's own version for the trial, or null when it plays like the normal one.
static func class_script(class_id: StringName) -> Script:
	return tuning().scripts.get(class_id) if on else null


## Whether this key exists in the version being played.
static func is_open(slot: int) -> bool:
	return not on or slot in OPEN


## FS2: movement abilities go on Shift and nothing else does.
static func kind_fits(ability_kind: StringName, slot: int) -> bool:
	return slot in OPEN and (ability_kind == &"movement") == (slot == MOVE_SLOT)


## The first four-spell build of a class: four spells, a movement ability and two passives.
static func starter(class_id: StringName) -> Loadout:
	var l := Loadout.new()
	var files: Array = tuning().starters.get(StringName("%s_%s" % [class_id, variant]), tuning().starters.get(class_id, []))
	for i in files.size():
		l.slots[OPEN[i] if i < OPEN.size() else Loadout.SLOT_COUNT + i - OPEN.size()] = String(files[i])
	return l


## FS5: fewer buttons, so each comes back sooner.
static func cooldown(seconds: float) -> float:
	return seconds * tuning().cooldown_scale if on else seconds


## FS5: how much harder this class's spells hit. The weapon stays as it is.
static func power(class_id: StringName) -> float:
	return float(tuning().spell_power.get(class_id, 1.0)) if on else 1.0
