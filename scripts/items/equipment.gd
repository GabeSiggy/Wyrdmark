class_name Equipment
extends RefCounted
## The gear you wear: one gear Dictionary per slot (Head ... Weapon), in the same format the Bag uses.
## Other systems may add their own keys to a gear Dictionary (enchant, runes); Equipment keeps them.
## Pure data so it can be unit tested and saved. Spec: specs/weekly-progression (WG1 to WG3).

var tuning: ProgressionTuning
var slots: Dictionary = {}


func _init(p_tuning: ProgressionTuning) -> void:
	tuning = p_tuning


## WG1.1: fills every empty slot with the White starter set.
func fill_starter() -> void:
	for s in tuning.slots:
		if not slots.has(s):
			slots[s] = starter_item(s)


func starter_item(slot: String) -> Dictionary:
	return {"kind": "gear", "name": String(tuning.starter_names.get(slot, "Wanderer's " + slot)), "rarity": tuning.starter_rarity,
		"slot": slot, "item_level": tuning.starter_item_level, "rolls": {}, "starter": true}


func item_in(slot: String) -> Dictionary:
	return slots.get(slot, {})


func item_level_in(slot: String) -> int:
	return int(item_in(slot).get("item_level", tuning.starter_item_level))


## WG3.1: average item level of all slots. An empty slot counts as starter level.
func gear_score() -> float:
	if tuning.slots.is_empty():
		return 0.0
	var total := 0
	for s in tuning.slots:
		total += item_level_in(s)
	return float(total) / tuning.slots.size()


## WG3.2: power from gear score, along the curve in data.
func power() -> float:
	return power_for_score(tuning, gear_score())


static func power_for_score(t: ProgressionTuning, score: float) -> float:
	var xs := t.power_curve_scores
	var ys := t.power_curve_values
	if xs.is_empty():
		return 1.0
	if score <= xs[0]:
		return ys[0]
	for i in range(1, xs.size()):
		if score <= xs[i]:
			var f := (score - xs[i - 1]) / (xs[i] - xs[i - 1])
			return lerpf(ys[i - 1], ys[i], f)
	return ys[ys.size() - 1]


## The slot with the lowest item level (first in slot order on a tie). Wyrd's pick targets it.
func lowest_slot() -> String:
	var best := ""
	var best_level := 1 << 30
	for s in tuning.slots:
		var l := item_level_in(s)
		if l < best_level:
			best_level = l
			best = s
	return best


## WG2.3: how many item levels better this piece is than what you wear in its slot (0 or less = not an upgrade).
func upgrade_amount(item: Dictionary) -> int:
	if item.get("kind") != "gear" or not tuning.slots.has(String(item.get("slot", ""))):
		return 0
	return int(item.get("item_level", 0)) - item_level_in(String(item["slot"]))


## WG2.1, WG2.2: wears the gear at bag index i. What you wore goes into the bag in its place,
## or is thrown away if it was plain starter gear. Returns false if it isn't wearable gear.
func equip_from_bag(bag: Bag, i: int) -> bool:
	if i < 0 or i >= bag.items.size():
		return false
	var item: Dictionary = bag.items[i]
	var slot := String(item.get("slot", ""))
	if item.get("kind") != "gear" or not tuning.slots.has(slot):
		return false
	var old := item_in(slot)
	slots[slot] = item
	if old.is_empty() or (old.get("starter", false) and not Shop.needs_confirm(old)):
		bag.remove_at(i)
	else:
		bag.items[i] = old
	return true


## Everything you wear added up for fights (gearing spec R18).
func stats(for_class: StringName) -> GearStats:
	return GearStats.of(slots.values(), for_class)


## Puts a piece straight on (used by tests and rewards that go to an empty slot).
func wear(item: Dictionary) -> void:
	slots[String(item["slot"])] = item.duplicate()


func to_save() -> Dictionary:
	return slots.duplicate(true)


func load_from(data: Dictionary) -> void:
	slots.clear()
	for s in data:
		if tuning.slots.has(String(s)) and data[s] is Dictionary:
			GearItem.bring_up_to_date(data[s])
			slots[String(s)] = data[s]
	fill_starter()
