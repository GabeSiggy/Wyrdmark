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
## The Stormcaller only has two rune types, so any full mix counts as a Weave.
func pattern() -> StringName:
	if runes.size() < SIZE:
		return &"none"
	if runes.count(runes[0]) == SIZE:
		return &"triad"
	return &"weave"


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
