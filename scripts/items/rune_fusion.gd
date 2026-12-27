class_name RuneFusion
extends RefCounted
## Rune carving and fusion on gear (gearing spec R8 to R12, build-discovery B12 to B19).
## Pure logic: works on the gear Dictionaries the Bag holds, using their "runes" and "fused" keys.
##   one rune:  gear["runes"] = [{"rune": "Fire", "value": 3.1}]
##   fused:     gear["runes"] = [], gear["fused"] = {"pair", "family", "tier", "tier_name", "a", "b", "values"}
## A fused piece is maxed until polished.

const STONE_PREFIX := "Rune stone: "
const POLISH_ITEM := "Polishing Grit"

var table: RuneTable


func _init(t: RuneTable = null) -> void:
	table = t if t != null else load("res://data/runes/rune_table.tres") as RuneTable


static func pair_key(a: String, b: String) -> String:
	var p := [a, b]
	p.sort()
	return "%s+%s" % p


func rune_info(rune_name: String) -> Dictionary:
	for r in table.runes:
		if r["name"] == rune_name:
			return r
	return {}


func is_element(rune_name: String) -> bool:
	return rune_info(rune_name).get("kind") == "element"


## What a designed twist does in a fight (R21). Empty while a twist has no design.
func twist_effects(a: String, b: String, tier_id: String) -> Array:
	return table.twist_effects.get(pair_key(a, b), {}).get(tier_id, [])


func family(a: String, b: String) -> String:
	return String(table.families.get(pair_key(a, b), "Unknown"))


func class_of_pair(a: String, b: String) -> StringName:
	return StringName(table.class_specific.get(pair_key(a, b), ""))


## The tier list a pair rolls on: the Pure table for the same rune twice, else the template.
func tiers_for(a: String, b: String) -> Array[Dictionary]:
	return table.pure_tiers if a == b else table.tiers


func twist_text(a: String, b: String, tier_id: String) -> String:
	if a == b:
		for t in table.pure_tiers:
			if t["id"] == tier_id:
				return String(t["note"])
		return ""
	var designed: Dictionary = table.twists.get(pair_key(a, b), {})
	return String(designed.get(tier_id, table.default_twists.get(tier_id, "")))


# ---------------------------------------------------------------- state of a piece

static func runes_on(gear: Dictionary) -> Array:
	return gear.get("runes", [])


static func is_maxed(gear: Dictionary) -> bool:
	return gear.has("fused")


static func has_runes(gear: Dictionary) -> bool:
	return is_maxed(gear) or not runes_on(gear).is_empty()


## A short line for tooltips and the bag: "Fire 1.9%" or "Phoenix (Twisted): Fire 1.8%, Haste +72".
func describe(gear: Dictionary) -> String:
	if is_maxed(gear):
		var f: Dictionary = gear["fused"]
		var names := [String(f.get("a", "")), String(f.get("b", ""))]
		var values: Array = f.get("values", [])
		var gives: Array[String] = []
		for i in values.size():
			gives.append(format_value(names[i], float(values[i])))
		var drain := ", drains %s" % f["drains"] if f.has("drains") else ""
		return "%s (%s): %s%s" % [f.get("family", "?"), f.get("tier_name", "?"), ", ".join(gives), drain]
	var parts: Array[String] = []
	for r: Dictionary in runes_on(gear):
		parts.append(format_value(String(r["rune"]), float(r["value"])))
	return ", ".join(parts)


func format_value(rune_name: String, value: float) -> String:
	var unit := String(rune_info(rune_name).get("unit", ""))
	return "%s %.1f%%" % [rune_name, value] if unit == "%" else "%s +%d" % [rune_name, int(round(value))]


# ---------------------------------------------------------------- preview (R9.1, R9.2, B14)

## What the player sees before the second carve. Undiscovered parts are "???".
## Returns {"kind": "single" | "fusion" | "maxed", "title", "lines": [String], "found", "total", "class_id"}.
func preview(gear: Dictionary, rune_name: String, book: RecipeBook, class_id: StringName) -> Dictionary:
	if is_maxed(gear):
		return {"kind": "maxed", "title": "This piece is maxed. Break its vows first.", "lines": [], "found": 0, "total": 0, "class_id": &""}
	var on := runes_on(gear)
	if on.is_empty():
		var r := rune_info(rune_name)
		return {"kind": "single", "title": "Swear %s" % rune_name,
			"lines": ["Rolls %s to %s." % [format_value(rune_name, r.get("min", 0.0)), format_value(rune_name, r.get("max", 0.0))]],
			"found": 0, "total": 0, "class_id": &""}
	var first := String((on[0] as Dictionary)["rune"])
	var key := pair_key(first, rune_name)
	var owner := class_of_pair(first, rune_name)
	var tiers := tiers_for(first, rune_name)
	var found_ids := book.tiers_found(key, owner)
	var lines: Array[String] = []
	for t in tiers:
		if found_ids.has(t["id"]):
			lines.append("%s  %d%%  %s" % [t["name"], int(round(float(t["chance"]) * 100.0)), twist_text(first, rune_name, String(t["id"]))])
		else:
			lines.append("???")
	var title := "%s + %s: %s" % [first, rune_name, family(first, rune_name) if not found_ids.is_empty() else "???"]
	return {"kind": "fusion", "title": title, "lines": lines, "found": found_ids.size(), "total": tiers.size(), "class_id": owner}


# ---------------------------------------------------------------- carving (R8, R9, B13, B15)

## Carves `rune_name` into `gear`. The caller removes the rune stone from the bag.
## Returns {"ok": bool, "message": String, "new_tier": bool, "tier": String}.
func carve(gear: Dictionary, rune_name: String, book: RecipeBook, rng: RandomNumberGenerator) -> Dictionary:
	if is_maxed(gear):
		return {"ok": false, "message": "This piece is maxed. Break its vows before swearing again.", "new_tier": false, "tier": ""}
	var r := rune_info(rune_name)
	if r.is_empty():
		return {"ok": false, "message": "Unknown vow " + rune_name, "new_tier": false, "tier": ""}
	var on := runes_on(gear).duplicate(true)
	if on.is_empty():
		var v := rng.randf_range(float(r["min"]), float(r["max"]))
		gear["runes"] = [{"rune": rune_name, "value": v}]
		return {"ok": true, "message": "Sworn: " + format_value(rune_name, v), "new_tier": false, "tier": ""}
	var first := String((on[0] as Dictionary)["rune"])
	var tiers := tiers_for(first, rune_name)
	var tier := roll_tier(tiers, rng)
	var values: Array = []
	if first == rune_name:
		var boosted := float(r["max"]) * table.pure_boost
		values = [boosted]
	else:
		for n in [first, rune_name]:
			var info := rune_info(n)
			values.append(float(info["max"]) * rng.randf_range(float(tier["low"]), float(tier["high"])))
	var key := pair_key(first, rune_name)
	var owner := class_of_pair(first, rune_name)
	gear["runes"] = []
	gear["fused"] = {"pair": key, "family": family(first, rune_name), "tier": tier["id"], "tier_name": tier["name"],
		"a": first, "b": rune_name, "values": values}
	if tier["id"] == "pure_drained":
		var others := GearStats.SECONDARIES.filter(func(s: String) -> bool: return s != first)
		gear["fused"]["drains"] = others[rng.randi_range(0, others.size() - 1)]
	var is_new := book.record(key, String(tier["id"]), owner)
	var msg := "%s + %s became the bargain %s (%s)" % [first, rune_name, family(first, rune_name), tier["name"]]
	return {"ok": true, "message": msg, "new_tier": is_new, "tier": String(tier["id"])}


## Picks a tier by its chance. Chances should sum to 1; any rounding gap goes to the first tier.
static func roll_tier(tiers: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randf()
	var acc := 0.0
	for i in range(tiers.size() - 1, -1, -1):
		acc += float(tiers[i]["chance"])
		if roll < acc:
			return tiers[i]
	return tiers[0]


## Polish (R11, B18): wipes every rune. The caller removes one Polishing Grit.
static func polish(gear: Dictionary) -> void:
	gear["runes"] = []
	gear.erase("fused")


## Rune names from the bag's rune stones, with how many of each.
static func stones_in(bag: Bag) -> Dictionary:
	var d := {}
	for it in bag.items:
		var n := String(it.get("name", ""))
		if it.get("kind") == "material" and n.begins_with(STONE_PREFIX):
			d[n.trim_prefix(STONE_PREFIX)] = int(it.get("count", 1))
	return d


## Uses up `count` of a stacked material. Returns false if there isn't enough.
static func use_material(bag: Bag, item_name: String, count: int = 1) -> bool:
	for i in bag.items.size():
		var it := bag.items[i]
		if it.get("kind") == "material" and it.get("name") == item_name:
			var have := int(it.get("count", 1))
			if have < count:
				return false
			if have == count:
				bag.remove_at(i)
			else:
				it["count"] = have - count
			return true
	return false
