class_name Loadout
extends RefCounted
## One ability loadout (classes spec C16 to C24, build-discovery spec B1 to B11).
## Pure logic, no scene nodes: 12 bar slots plus 2 passive slots, each holding an ability
## file name ("" = empty). Slot rules, saving and build codes live here so tests can check them.

const SLOT_COUNT := 12
const PASSIVE_COUNT := 2

## Slot kinds in bar order (B1). Passive slots come after these.
const SLOT_KINDS: Array[StringName] = [
	&"core", &"core", &"flex", &"flex", &"flex", &"spender",
	&"ultimate", &"interrupt", &"movement", &"guard", &"guard", &"role",
]
## Input actions for each bar slot (see scripts/core/input_setup.gd).
const SLOT_ACTIONS: Array[StringName] = [
	&"ability_1", &"ability_2", &"ability_3", &"ability_4", &"ability_5", &"ability_6",
	&"ultimate", &"interrupt", &"dash", &"shield", &"defensive", &"role",
]
const KEY_LABELS: Array[String] = ["1", "2", "3", "4", "5", "6", "Q", "R", "Shift", "T", "F", "G"]
const SLOT_NAMES: Array[String] = [
	"Core", "Core", "Flex", "Flex", "Flex", "Spender",
	"Ultimate", "Interrupt", "Movement", "Guard", "Guard", "Role",
]
## Slots the player can't change (C16): they always hold the class's own ability.
const FIXED_KINDS: Array[StringName] = [&"spender", &"interrupt", &"role"]
## Slots that may never be empty when saving (C18).
const REQUIRED_KINDS: Array[StringName] = [&"core", &"movement", &"guard"]

## Build code alphabet: 0 = empty, then pool positions 1 to 35.
const CODE_DIGITS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const CODE_VERSION := "WM1"
const CLASS_CODES := {&"stormcaller": "SC", &"barrow_knight": "BK", &"ogham_seer": "OS"}

## 12 bar slots then 2 passive slots.
var slots: Array[String] = []
var name: String = ""


func _init() -> void:
	slots.resize(SLOT_COUNT + PASSIVE_COUNT)
	slots.fill("")


## file -> slot kind, from file -> AbilityData. Loadout checks take this.
static func kinds_of(abilities_by_file: Dictionary) -> Dictionary:
	var k := {}
	for f: String in abilities_by_file:
		k[f] = StringName((abilities_by_file[f] as AbilityData).slot_kind)
	return k


static func kind_of_slot(i: int) -> StringName:
	return SLOT_KINDS[i] if i < SLOT_COUNT else &"passive"


## C16: can an ability of `ability_kind` go into slot `i`? Flex takes Core or Flex.
static func kind_fits(ability_kind: StringName, i: int) -> bool:
	var slot_kind := kind_of_slot(i)
	if slot_kind == &"flex":
		return ability_kind == &"flex" or ability_kind == &"core"
	return ability_kind == slot_kind


static func is_fixed(i: int) -> bool:
	return FIXED_KINDS.has(kind_of_slot(i))


func copy() -> Loadout:
	var l := Loadout.new()
	l.slots = slots.duplicate()
	l.name = name
	return l


func bar() -> Array[String]:
	return slots.slice(0, SLOT_COUNT)


func passives() -> Array[String]:
	return slots.slice(SLOT_COUNT)


## Puts `file` (an ability of `ability_kind`) into slot `i`. If it is already in another slot,
## it moves and leaves that slot empty (C17). Returns "" or the reason it was refused.
func place(i: int, file: String, ability_kind: StringName) -> String:
	if i < 0 or i >= slots.size():
		return "No such slot"
	if is_fixed(i):
		return "The %s slot can't be changed" % SLOT_NAMES[i]
	if not kind_fits(ability_kind, i):
		return "That ability doesn't fit a %s slot" % slot_label(i)
	for j in slots.size():
		if j != i and slots[j] == file:
			slots[j] = ""
	slots[i] = file
	return ""


func clear_slot(i: int) -> void:
	if i >= 0 and i < slots.size() and not is_fixed(i):
		slots[i] = ""


static func slot_label(i: int) -> String:
	return "Passive" if i >= SLOT_COUNT else SLOT_NAMES[i]


## C16 and C18 check. `kinds` maps ability file -> slot kind. Returns the bad slot indices
## (empty when the loadout is valid). Role may be empty only for a class with no role ability.
func invalid_slots(kinds: Dictionary) -> Array[int]:
	var bad: Array[int] = []
	var seen := {}
	for i in slots.size():
		var f := slots[i]
		if f == "":
			if REQUIRED_KINDS.has(kind_of_slot(i)):
				bad.append(i)
			continue
		if not kinds.has(f) or not kind_fits(kinds[f], i) or seen.has(f):
			bad.append(i)
		seen[f] = true
	return bad


func is_valid(kinds: Dictionary) -> bool:
	return invalid_slots(kinds).is_empty()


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
	var head := "%s-%s-%s-%s" % [CODE_VERSION, CLASS_CODES.get(class_id, "??"), body.substr(0, SLOT_COUNT), body.substr(SLOT_COUNT)]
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
	for c: StringName in CLASS_CODES:
		if CLASS_CODES[c] == parts[1]:
			return c
	return &""


static func normalise_code(code: String) -> String:
	return code.strip_edges().to_upper().replace(" ", "")


## Reads a build code for `class_id`. Returns {"loadout": Loadout} or {"error": "..."}.
## `kinds` maps ability file -> slot kind, used to refuse builds that break C16 or C18 (B9).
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
	var bad := l.invalid_slots(kinds)
	if not bad.is_empty():
		return {"error": "That build isn't allowed: check the %s slot." % slot_label(bad[0])}
	return {"loadout": l}
