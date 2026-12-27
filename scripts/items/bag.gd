class_name Bag
extends RefCounted
## A simple bag: gear and recipes take one slot each; materials stack in one slot per type.
## Pure data so it can be unit tested and saved. Items are Dictionaries:
##   gear:     {"kind": "gear", "name", "rarity", "slot", "item_level", "rolls"} (see GearItem)
##   material: {"kind": "material", "name", "count"}
##   recipe:   {"kind": "recipe", "name"}

const DEFAULT_SLOTS := 30

var slots: int = DEFAULT_SLOTS
var items: Array[Dictionary] = []


func used() -> int:
	return items.size()


func free_slots() -> int:
	return slots - items.size()


## Adds an item. Materials stack. Returns false (and adds nothing) when the bag is full.
func add(item: Dictionary) -> bool:
	if item.get("kind") == "material":
		for it in items:
			if it.get("kind") == "material" and it.get("name") == item.get("name"):
				it["count"] = int(it["count"]) + int(item.get("count", 1))
				return true
	if items.size() >= slots:
		return false
	items.append(item.duplicate())
	return true


func count_of(item_name: String) -> int:
	var n := 0
	for it in items:
		if it.get("name") == item_name:
			n += int(it.get("count", 1))
	return n


func remove_at(index: int) -> void:
	if index >= 0 and index < items.size():
		items.remove_at(index)


func to_save() -> Array:
	return items.duplicate(true)


func load_from(data: Array) -> void:
	items.clear()
	for it in data:
		if it is Dictionary:
			GearItem.bring_up_to_date(it)
			items.append(it)
