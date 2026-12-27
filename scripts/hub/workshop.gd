class_name Workshop
extends RefCounted
## The Carver's Workshop (hub spec H13 to H16, gearing spec R5 and R6). Pure logic on a Bag and
## the list of known recipes, so it can be unit tested. Calls return
## {"ok": bool, "message": String} plus extra keys noted per function.


## Breaks a gear piece into materials by rarity (H13, R5). Returns "materials": {name: count}.
## A piece with runes or an enchant needs confirmed = true (R5.2) and otherwise returns "confirm".
static func salvage(data: HubData, bag: Bag, index: int, rng: RandomNumberGenerator, confirmed: bool = false) -> Dictionary:
	if index < 0 or index >= bag.items.size():
		return {"ok": false, "message": "Nothing there to salvage."}
	var item := bag.items[index]
	if item.get("kind") != "gear":
		return {"ok": false, "message": "Only gear can be salvaged."}
	if Shop.needs_confirm(item) and not confirmed:
		return {"ok": false, "confirm": true, "message": "%s has vows or an enchant. They will be lost. Salvage anyway?" % ShownNames.of_item(item)}
	var rarity := String(item.get("rarity", "White"))
	var yields: Dictionary = data.salvage_yields.get(rarity, {})
	var got := {}
	for mat: String in yields:
		var r: Vector2i = yields[mat]
		var n := rng.randi_range(r.x, r.y)
		if n > 0:
			got[mat] = n
	var bonus: Dictionary = data.salvage_bonus_chance.get(rarity, {})
	for mat: String in bonus:
		if rng.randf() < float(bonus[mat]):
			got[mat] = int(got.get(mat, 0)) + 1
	# The piece frees one slot. Each material you don't carry yet needs one, or it would be lost.
	var new_stacks := got.keys().filter(func(mat: String) -> bool: return bag.count_of(mat) == 0).size()
	if new_stacks > bag.free_slots() + 1:
		return {"ok": false, "message": "Your bag is too full for the materials. Sell something first."}
	bag.remove_at(index)
	var parts: Array[String] = []
	for mat: String in got:
		bag.add({"kind": "material", "name": mat, "count": got[mat]})
		parts.append("%s x%d" % [ShownNames.of(mat), got[mat]])
	var text := ", ".join(parts) if not parts.is_empty() else "nothing"
	return {"ok": true, "materials": got, "message": "Salvaged %s into %s." % [ShownNames.of_item(item), text]}


## "Recipe: Enchant Waist: Undertow Coil" -> "Enchant Waist: Undertow Coil".
static func recipe_name(item: Dictionary) -> String:
	return String(item.get("name", "")).trim_prefix("Recipe: ")


## Moves a recipe item from the bag into the enchant book (H14, R6.1).
static func learn(bag: Bag, known: Array, index: int) -> Dictionary:
	if index < 0 or index >= bag.items.size() or bag.items[index].get("kind") != "recipe":
		return {"ok": false, "message": "That isn't a recipe."}
	var r := recipe_name(bag.items[index])
	if r in known:
		return {"ok": false, "message": "You already know %s. Sell the spare instead." % ShownNames.of(r)}
	known.append(r)
	bag.remove_at(index)
	return {"ok": true, "message": "Learned %s." % ShownNames.of(r)}


## The slot a recipe enchants: from the data file, else read from "Enchant <Slot>: <Name>".
static func recipe_slot(data: HubData, recipe: String) -> String:
	if data.enchant_recipes.has(recipe):
		return String(data.enchant_recipes[recipe].get("slot", ""))
	var rest := recipe.trim_prefix("Enchant ")
	return rest.get_slice(":", 0).strip_edges()


static func recipe_cost(data: HubData, recipe: String) -> Dictionary:
	if data.enchant_recipes.has(recipe):
		return data.enchant_recipes[recipe].get("cost", {})
	return data.default_enchant_cost


## What a recipe gives, read from its numbers so the text can't be wrong (R20.2).
static func recipe_effect(data: HubData, recipe: String) -> String:
	var r: Dictionary = data.enchant_recipes.get(recipe, {})
	var parts: Array[String] = []
	var stats: Dictionary = r.get("stats", {})
	for stat: String in stats:
		parts.append("+%d %s" % [int(stats[stat]), stat])
	if r.has("text"):
		parts.append(String(r["text"]))
	if r.has("set"):
		parts.append("part of the %s set" % r["set"])
	return ", ".join(parts) + "." if not parts.is_empty() else "Effect not designed yet."


static func can_afford(bag: Bag, cost: Dictionary) -> bool:
	for mat: String in cost:
		if bag.count_of(mat) < int(cost[mat]):
			return false
	return true


static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for mat: String in cost:
		parts.append("%d %s" % [int(cost[mat]), ShownNames.of(mat)])
	return ", ".join(parts)


## Takes count of a stacked material out of the bag. Returns false if there isn't enough.
static func spend(bag: Bag, mat: String, count: int) -> bool:
	if bag.count_of(mat) < count:
		return false
	var left := count
	for i in range(bag.items.size() - 1, -1, -1):
		var it := bag.items[i]
		if it.get("kind") != "material" or it.get("name") != mat:
			continue
		var take := mini(left, int(it.get("count", 1)))
		it["count"] = int(it.get("count", 1)) - take
		left -= take
		if int(it["count"]) <= 0:
			bag.remove_at(i)
		if left <= 0:
			break
	return true


## Puts a known recipe on the gear piece at index in the bag (H15).
static func enchant(data: HubData, bag: Bag, known: Array, index: int, recipe: String, confirmed: bool = false) -> Dictionary:
	if index < 0 or index >= bag.items.size() or bag.items[index].get("kind") != "gear":
		return {"ok": false, "message": "Pick a gear piece to enchant."}
	return enchant_item(data, bag, known, bag.items[index], recipe, confirmed)


## Puts a known recipe on a piece in the bag or worn (H15, R6.2, R6.3). A piece that already has
## an enchant needs confirmed = true and otherwise returns "confirm".
static func enchant_item(data: HubData, bag: Bag, known: Array, item: Dictionary, recipe: String, confirmed: bool = false) -> Dictionary:
	if not (recipe in known):
		return {"ok": false, "message": "You don't know %s yet." % ShownNames.of(recipe)}
	var slot := recipe_slot(data, recipe)
	if String(item.get("slot", "")) != slot:
		return {"ok": false, "message": "%s only goes on %s gear." % [ShownNames.of(recipe), slot]}
	var cost := recipe_cost(data, recipe)
	if not can_afford(bag, cost):
		return {"ok": false, "message": "You need %s." % cost_text(cost)}
	var old := String(item.get("enchant", ""))
	if old == recipe:
		return {"ok": false, "message": "It already has that enchant."}
	if old != "" and not confirmed:
		return {"ok": false, "confirm": true, "message": "%s already has %s. Replace it?" % [ShownNames.of_item(item), ShownNames.of(old)]}
	for mat: String in cost:
		spend(bag, mat, int(cost[mat]))
	item["enchant"] = recipe
	return {"ok": true, "message": "Enchanted %s with %s." % [ShownNames.of_item(item), ShownNames.of(recipe)]}
