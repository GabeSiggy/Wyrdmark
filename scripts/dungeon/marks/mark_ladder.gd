class_name MarkLadder
extends Resource
## The Mark ladder (specs/mark-ladder/spec.md): numbered difficulty tiers with a par timer and
## weekly affixes. Holds every number; the helpers are pure so tests/run_tests.gd can check them.
## Mark 0 means Normal.

const PATH := "res://data/difficulty/marks.tres"
## Seconds in a week, and the first Tuesday 00:00 UTC after the Unix epoch (Thu 1 Jan 1970).
const WEEK_SECONDS := 604800
const FIRST_TUESDAY := 432000

@export var max_mark: int = 10
## Mark 1 multipliers (the old Hard mode) and the growth for each Mark above 1 (compounding).
@export var mark1_health: float = 1.40
@export var mark1_damage: float = 1.25
@export var health_growth: float = 1.10
@export var damage_growth: float = 1.08

## Par time in seconds per dungeon id, and seconds added to the clock per death.
@export var par_seconds: Dictionary = {&"saltgrave": 1500.0}
@export var death_penalty_seconds: float = 10.0
## Finish under these shares of par for +3, +2 and +1.
@export var upgrade_thresholds: Array[float] = [0.6, 0.8, 1.0]

## Item level, on top of the rarity's own (a Mark also raises rarity one step): +mark1_item_levels at Mark 1, then +item_levels_per_mark for each Mark above 1.
@export var mark1_item_levels: int = 0
@export var item_levels_per_mark: int = 2

## The Mark at which the focus affix, the first rotating and the second rotating affix turn on.
@export var focus_affix_mark: int = 2
@export var rotating_affix_marks: Array[int] = [4, 7]
## The Marks at which a dungeon's entrance in Hawmoor steps up to its next look (hub-town H28).
@export var gate_look_marks: Array[int] = [1, 4, 7]
## Weekly schedule, loops. Each row: {"focus": &"hardened", "rotating": [&"rallying", &"wyrdfall"]}.
@export var schedule: Array[Dictionary] = []
## Affix numbers keyed by affix id. Text and numbers both live here.
@export var affixes: Dictionary = {}


static func load_default() -> MarkLadder:
	return load(PATH) as MarkLadder


func health_scale(mark: int) -> float:
	if mark <= 0:
		return 1.0
	return mark1_health * pow(health_growth, mini(mark, max_mark) - 1)


func damage_scale(mark: int) -> float:
	if mark <= 0:
		return 1.0
	return mark1_damage * pow(damage_growth, mini(mark, max_mark) - 1)


func par_for(dungeon_id: StringName) -> float:
	return float(par_seconds.get(dungeon_id, 1500.0))


## The Mark gain for a finished run: 3, 2, 1, or 0 when over par.
func upgrade_for(seconds: float, par: float) -> int:
	for i in upgrade_thresholds.size():
		if seconds < par * upgrade_thresholds[i]:
			return upgrade_thresholds.size() - i
	return 0


func item_level_bonus(mark: int) -> int:
	if mark <= 0:
		return 0
	return mark1_item_levels + item_levels_per_mark * (mini(mark, max_mark) - 1)


## The Mark Stone's next pick after `current`: up by 1, wrapping from `unlocked` back to 1 (L1).
## With `normal` it wraps to Normal (0) instead (hub-town H27).
static func next_mark(current: int, unlocked: int, normal: bool = false) -> int:
	var first := 0 if normal else 1
	if current >= unlocked or current < first:
		return first
	return current + 1


## Which look a dungeon's entrance has for this Mark: 0 for Normal, up to 3 (hub-town H28).
func gate_look(mark: int) -> int:
	var look := 0
	for from in gate_look_marks:
		if mark >= from:
			look += 1
	return look


## "Normal" or "Mark 4".
static func title(mark: int) -> String:
	return "Normal" if mark <= 0 else "Mark %d" % mark


## Week number that changes every Tuesday at 00:00 UTC. Use the same function for any weekly reset.
static func week_index(unix_seconds: float) -> int:
	return int(floor((unix_seconds - FIRST_TUESDAY) / float(WEEK_SECONDS)))


func schedule_row(week: int) -> Dictionary:
	if schedule.is_empty():
		return {}
	return schedule[posmod(week, schedule.size())]


## The affixes on for a Mark in a given week, focus first.
func affixes_for(mark: int, week: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var row := schedule_row(week)
	if row.is_empty() or mark < focus_affix_mark:
		return out
	out.append(StringName(row["focus"]))
	var rotating: Array = row.get("rotating", [])
	for i in mini(rotating.size(), rotating_affix_marks.size()):
		if mark >= rotating_affix_marks[i]:
			out.append(StringName(rotating[i]))
	return out


func affix_name(id: StringName) -> String:
	return String(affixes.get(id, {}).get("name", String(id).capitalize()))


func affix_text(id: StringName) -> String:
	return String(affixes.get(id, {}).get("text", ""))


func affix_value(id: StringName, key: String, fallback: float = 0.0) -> float:
	return float(affixes.get(id, {}).get(key, fallback))


## Multiplier from the focus affixes for one of trash_health, trash_damage, boss_health, boss_damage.
func affix_scale(active: Array[StringName], kind: StringName) -> float:
	var m := 1.0
	for id in active:
		m *= 1.0 + affix_value(id, String(kind), 0.0)
	return m
