class_name LakeDoor
extends RefCounted
## Counts Glassmere's dead bosses and opens the lake after any few of them, the Widow included (LF27).

const BOSSES: Array[StringName] = [&"hart", &"nessa", &"orchard", &"kiln", &"widow"]

var needed: int
var fallen: Array[StringName] = []


func _init(bosses_needed: int) -> void:
	needed = bosses_needed


func is_open() -> bool:
	return fallen.size() >= needed


func left() -> int:
	return maxi(0, needed - fallen.size())


## A boss died. True only for the one that opens the lake.
func fell(boss: StringName) -> bool:
	if not boss in BOSSES or boss in fallen:
		return false
	fallen.append(boss)
	return fallen.size() == needed
