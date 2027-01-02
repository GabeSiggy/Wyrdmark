class_name Loadout
extends RefCounted
## One ability loadout (ability-screen spec U1 to U7, build-discovery spec B1 to B11).
## Pure logic, no scene nodes: 12 bar slots plus 2 passive slots, each holding an ability
## file name ("" = empty). Slot rules, saving and build codes live here so tests can check them.

const SLOT_COUNT := 12
const PASSIVE_COUNT := 2

## Input actions for each bar slot (see scripts/core/input_setup.gd).
const SLOT_ACTIONS: Array[StringName] = [
	&"ability_1", &"ability_2", &"ability_3", &"ability_4", &"ability_5", &"ability_6",
	&"ultimate", &"interrupt", &"dash", &"shield", &"defensive", &"role",
]
const KEY_LABELS: Array[String] = ["1", "2", "3", "4", "5", "6", "Q", "R", "Shift", "T", "F", "G"]
## What abilities do, in the order screens list them. All but passives fit any key (U1).
const KINDS: Array[StringName] = [
	&"builder", &"spender", &"skill", &"ultimate", &"interrupt", &"movement", &"guard", &"role", &"passive",
]
## Kinds a build must hold at least one of (U2).
const REQUIRED_KINDS: Array[StringName] = [&"builder", &"spender"]
## Kinds a build can do without, but the player is warned (U6).
const ADVISED_KINDS: Array[StringName] = [&"interrupt", &"movement", &"guard"]
## Kinds a build can hold only one of (U3). [Guess] A214
const SINGLE_KINDS: Array[StringName] = [&"ultimate"]

## Build code alphabet: 0 = empty, then pool positions 1 to 35.
const CODE_DIGITS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const CODE_VERSION := "WM1"

## 12 bar slots then 2 passive slots.
var slots: Array[String] = []
var name: String = ""


func _init() -> void:
	slots.resize(SLOT_COUNT + PASSIVE_COUNT)
	slots.fill("")


## What an ability does: builder (carves runes), spender, skill (any other attack or trick),
## ultimate, interrupt, movement, guard, role or passive. Every Core ability carves a rune, even
## Pebble Shot, whose rune depends on what it hits.
static func job_of(a: AbilityData) -> StringName:
	match a.slot_kind:
		"core":
			return &"builder"
		"flex":
			return &"builder" if a.carves_rune != &"" else &"skill"
	return StringName(a.slot_kind)


## file -> kind (job_of), from file -> AbilityData. Loadout checks take this.
static func kinds_of(abilities_by_file: Dictionary) -> Dictionary:
	var k := {}
	for f: String in abilities_by_file:
		k[f] = job_of(abilities_by_file[f])
	return k


static func is_passive_slot(i: int) -> bool:
	return i >= SLOT_COUNT


## U1: can an ability of `ability_kind` go into slot `i`? Passives have no key to press, so they
## only fit passive slots; everything else fits every key.
static func kind_fits(ability_kind: StringName, i: int) -> bool:
	if FourSpells.on and not is_passive_slot(i):
		return FourSpells.kind_fits(ability_kind, i)
	return (ability_kind == &"passive") == is_passive_slot(i)


func copy() -> Loadout:
	var l := Loadout.new()
	l.slots = slots.duplicate()
	l.name = name
	return l


func bar() -> Array[String]:
	return slots.slice(0, SLOT_COUNT)


func passives() -> Array[String]:
	return slots.slice(SLOT_COUNT)


## Puts `file` into slot `i`. If it is already in another slot, the two slots swap (U5). A second
## Ultimate replaces the first, and what was in slot `i` takes the old Ultimate's place (U3).
## `kinds` maps ability file -> kind. Returns "" or the reason it was refused.
func place(i: int, file: String, kinds: Dictionary) -> String:
	if i < 0 or i >= slots.size():
		return "No such slot"
	if not kinds.has(file):
		return "Your class doesn't have that ability"
	if not kind_fits(kinds[file], i):
		if FourSpells.on and kinds[file] != &"passive" and not is_passive_slot(i):
			return "Only movement abilities go on this key" if i == FourSpells.MOVE_SLOT else "Movement abilities go on the movement key"
		return "Passives only go in the passive slots" if kinds[file] == &"passive" else "Only passives go in a passive slot"
	var from := slots.find(file)
	if from < 0:
		from = _same_single_kind(file, kinds)
	if from >= 0:
		slots[from] = slots[i]
	slots[i] = file
	return ""


## The slot holding another ability of `file`'s kind, when a build may hold only one of it (-1 = none).
func _same_single_kind(file: String, kinds: Dictionary) -> int:
	if kinds[file] in SINGLE_KINDS:
		for i in slots.size():
			if kinds.get(slots[i], &"") == kinds[file]:
				return i
	return -1


func clear_slot(i: int) -> void:
	if i >= 0 and i < slots.size():
		slots[i] = ""


## Slots holding something that can't be there: an ability this class doesn't have, a passive on
## a key, a copy, or a second Ultimate.
func invalid_slots(kinds: Dictionary) -> Array[int]:
	var bad: Array[int] = []
	var seen := {}
	var single_seen := {}
	for i in slots.size():
		var f := slots[i]
		if f == "":
			continue
		if not kinds.has(f) or not kind_fits(kinds[f], i) or seen.has(f):
			bad.append(i)
			continue
		seen[f] = true
		if kinds[f] in SINGLE_KINDS:
			if single_seen.has(kinds[f]):
				bad.append(i)
			single_seen[kinds[f]] = true
	return bad


func has_kind(kind: StringName, kinds: Dictionary) -> bool:
	return slots.any(func(f: String) -> bool: return kinds.get(f, &"") == kind)


## Kinds this build needs but doesn't have (U2).
func missing_kinds(kinds: Dictionary) -> Array[StringName]:
	# With four spells the weapon swears the vows, so any four may be picked (four-spells FS3).
	if FourSpells.on:
		return []
	return REQUIRED_KINDS.filter(func(k: StringName) -> bool: return not has_kind(k, kinds))


## One plain sentence saying why this build can't be used, or "" when it can.
func why_invalid(kinds: Dictionary) -> String:
	var missing := missing_kinds(kinds)
	if not missing.is_empty():
		return "Your build needs at least one %s" % missing[0]
	if not invalid_slots(kinds).is_empty():
		return "Your build holds an ability that can't be there"
	return ""


## Things worth knowing that don't stop the build (U6).
func warnings(kinds: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in ADVISED_KINDS:
		# The hard hit stops casts in the four-spell trial (FS13).
		if not has_kind(k, kinds) and not (FourSpells.on and k == &"interrupt"):
			out.append("No %s ability" % k)
	return out


func is_valid(kinds: Dictionary) -> bool:
	return why_invalid(kinds) == ""


func to_dict() -> Dictionary:
	return {"name": name, "slots": slots.duplicate()}


static func from_dict(d: Dictionary) -> Loadout:
	var l := Loadout.new()
	l.name = String(d.get("name", ""))
	var s: Array = d.get("slots", [])
	for i in mini(s.size(), l.slots.size()):
		l.slots[i] = String(s[i])
	return l


static func from_list(list: Array) -> Loadout:
	return from_dict({"slots": list})


# ---------------------------------------------------------------- build codes (B7 to B11)

## Makes a build code from this loadout. `pool` is the class pool in its fixed order.
func to_code(class_id: StringName, pool: Array) -> String:
	var body := ""
	for i in slots.size():
		var pos := pool.find(slots[i]) + 1 if slots[i] != "" else 0
		body += CODE_DIGITS[clampi(pos, 0, CODE_DIGITS.length() - 1)]
	var head := "%s-%s-%s-%s" % [CODE_VERSION, ClassData.of(class_id).code, body.substr(0, SLOT_COUNT), body.substr(SLOT_COUNT)]
	return head + "-" + _check_letter(head)


static func _check_letter(text: String) -> String:
	var sum := 0
	for i in text.length():
		sum += text.unicode_at(i) * (i + 1)
	return CODE_DIGITS[10 + sum % 26]


static func class_from_code(code: String) -> StringName:
	var parts := normalise_code(code).split("-")
	if parts.size() < 2:
		return &""
	for c in ClassData.IDS:
		if ClassData.of(c).code == parts[1]:
			return c
	return &""


static func normalise_code(code: String) -> String:
	return code.strip_edges().to_upper().replace(" ", "")


## Reads a build code for `class_id`. Returns {"loadout": Loadout} or {"error": "..."}.
## `kinds` maps ability file -> kind, used to refuse builds that break the slot rules (B9).
static func from_code(code: String, class_id: StringName, pool: Array, kinds: Dictionary, class_titles: Dictionary = {}) -> Dictionary:
	var c := normalise_code(code)
	var parts := c.split("-")
	if parts.size() != 5 or parts[0] != CODE_VERSION:
		return {"error": "That isn't a Wyrdmark build code (it should start with %s-)." % CODE_VERSION}
	if _check_letter("-".join(parts.slice(0, 4))) != parts[4]:
		return {"error": "That code has a typo (the last letter doesn't match)."}
	var code_class := class_from_code(c)
	if code_class == &"":
		return {"error": "That code is for a class this version doesn't know."}
	if code_class != class_id:
		return {"error": "This build is for the %s." % class_titles.get(code_class, String(code_class).capitalize())}
	if parts[2].length() != SLOT_COUNT or parts[3].length() != PASSIVE_COUNT:
		return {"error": "That code is the wrong length."}
	var l := Loadout.new()
	var body := parts[2] + parts[3]
	for i in body.length():
		var pos := CODE_DIGITS.find(body[i])
		if pos < 0 or pos > pool.size():
			return {"error": "That code uses an ability this version doesn't have."}
		l.slots[i] = "" if pos == 0 else String(pool[pos - 1])
	var why := l.why_invalid(kinds)
	if why != "":
		return {"error": "That build isn't allowed. %s." % why}
	return {"loadout": l}
