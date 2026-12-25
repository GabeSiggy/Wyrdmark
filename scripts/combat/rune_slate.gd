class_name RuneSlate
extends RefCounted
## The shared 3-slot Rune Slate (classes spec C4, C5).
## Builders carve runes into it; the spender reads them all and clears it.

signal changed

const SIZE := 3

var runes: Array[StringName] = []


## Carves a rune into the next empty slot. A full Slate pushes out the oldest rune.
func carve(rune: StringName) -> void:
	if rune == &"":
		return
	if runes.size() >= SIZE:
		runes.pop_front()
	runes.append(rune)
	changed.emit()


func is_empty() -> bool:
	return runes.is_empty()


func count(rune: StringName) -> int:
	return runes.count(rune)


## "triad" when 3 of the same rune, "weave" when full with a mix, otherwise "none".
## The Stormcaller has only two rune types, so any full mix is a Weave. The Barrow Knight and
## Ogham Seer have three, and their Weave needs one of each (pass true).
func pattern(weave_needs_one_of_each: bool = false) -> StringName:
	if runes.size() < SIZE:
		return &"none"
	if runes.count(runes[0]) == SIZE:
		return &"triad"
	if weave_needs_one_of_each and (runes[0] == runes[1] or runes[1] == runes[2] or runes[0] == runes[2]):
		return &"none"
	return &"weave"


## True when these spent runes were a Triad of `rune` (3 or more, all the same).
static func is_triad_of(spent: Array[StringName], rune: StringName) -> bool:
	return spent.size() >= SIZE and spent.count(rune) == spent.size()


## Which rune appears most (ties go to the one carved first).
func most_common() -> StringName:
	var best: StringName = &""
	var best_n := 0
	for r in runes:
		var n := runes.count(r)
		if n > best_n:
			best = r
			best_n = n
	return best


## Returns the carved runes in order and clears the Slate.
func spend() -> Array[StringName]:
	var spent: Array[StringName] = runes.duplicate()
	runes.clear()
	changed.emit()
	return spent


func clear() -> void:
	if runes.is_empty():
		return
	runes.clear()
	changed.emit()
