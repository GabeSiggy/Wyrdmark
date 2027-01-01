class_name GearItem
extends RefCounted
## One gear piece: rolling its stats, bringing old saves up to date and describing it
## (gearing spec R17, R18, R22, R23). A piece is a Dictionary, as the Bag holds it:
##   {"kind": "gear", "name", "rarity", "slot", "item_level", "rolls": {"Crit": 44.0, "Haste": 39.0}}
## plus "enchant" (Workshop) and "runes" / "fused" (RuneFusion).

const WELL_ROLLED_COLOR := "#ffd770"


## A new piece with random stats. `weights` is stat -> how often it is picked.
static func create(item_name: String, slot: String, rarity: String, item_level: int, weights: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	return {"kind": "gear", "name": item_name, "rarity": rarity, "slot": slot, "item_level": item_level,
		"rolls": _roll(rarity, item_level, weights, rng)}


## Different stats from the weighted pool, each 80% to 120% of the middle roll (R2.1, R18.1).
static func _roll(rarity: String, item_level: int, weights: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var t := GearTuning.get_default()
	var pool := weights.duplicate()
	var out := {}
	for n in mini(int(t.rolled_stats.get(rarity, 2)), pool.size()):
		var total := 0.0
		for w: Variant in pool.values():
			total += float(w)
		var left := rng.randf() * total
		var pick := ""
		for stat: String in pool:
			pick = stat
			left -= float(pool[stat])
			if left <= 0.0:
				break
		pool.erase(pick)
		out[pick] = roundf(t.middle_roll(item_level) * rng.randf_range(t.roll_low, t.roll_high))
	return out


## A piece saved before stats counted (R23): its stats were a line of text, every rarity had the
## same item level, and element vows were bigger. Never lowers an item level. Safe to call twice.
static func bring_up_to_date(item: Dictionary) -> void:
	if item.get("kind") != "gear" or item.has("rolls"):
		return
	var t := GearTuning.get_default()
	var old_level := int(item.get("item_level", 100))
	var level := maxi(old_level, t.level_of(String(item.get("rarity", "White"))))
	if item.get("starter", false):
		level = old_level
	item["item_level"] = level
	var rolls := {}
	for part in str(item.get("stats", "")).split(", ", false):
		var words := part.split(" ", false)
		if words.size() == 2 and words[0].is_valid_int():
			rolls[words[1]] = roundf(words[0].to_float() * t.middle_roll(level) / t.points_at_100)
	item["rolls"] = rolls
	item.erase("stats")
	var fusion := RuneFusion.new()
	for r: Variant in item.get("runes", []):
		if r is Dictionary and fusion.is_element(String(r["rune"])):
			r["value"] = float(r["value"]) * t.old_element_scale
	if item.has("fused"):
		var f: Dictionary = item["fused"]
		var values: Array = f.get("values", [])
		var names := [String(f.get("a", "")), String(f.get("b", ""))]
		for i in values.size():
			if fusion.is_element(names[i]):
				values[i] = float(values[i]) * t.old_element_scale


## "+44 Crit, +39 Haste", with well rolled stats in gold (R18.2).
static func rolls_text(item: Dictionary) -> String:
	var t := GearTuning.get_default()
	var middle := t.middle_roll(int(item.get("item_level", 100)))
	var rolls: Dictionary = item.get("rolls", {})
	var parts: Array[String] = []
	for stat: String in rolls:
		var text := "+%d %s" % [int(rolls[stat]), stat]
		parts.append("[color=%s]%s[/color]" % [WELL_ROLLED_COLOR, text] if float(rolls[stat]) >= middle * t.well_rolled else text)
	return ", ".join(parts)


## The enchant and vows on a piece, or "" (R22.1).
static func extras_text(item: Dictionary) -> String:
	var parts: Array[String] = []
	if item.has("storm_note"):
		parts.append("[color=#8fe6da]%s[/color]" % item.storm_note)
	var enchant := String(item.get("enchant", ""))
	if enchant != "":
		parts.append("[color=#7fe0ff]%s[/color]" % ShownNames.of(enchant))
	if RuneFusion.has_runes(item):
		parts.append("[color=#7fd3ff]%s[/color]" % RuneFusion.new().describe(item))
	return ", ".join(parts)
