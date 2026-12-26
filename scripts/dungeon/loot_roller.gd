class_name LootRoller
extends RefCounted
## Rolls personal loot for one boss kill (dungeon spec D17 to D19, gearing spec loot split).
## Returns {"items": [...], "lines": [...BBCode...], "recipe_won": name or ""}. Items use the Bag format.
## Pure apart from the random numbers, so tests can pass a seeded RandomNumberGenerator.

const RARITY_COLORS := {
	"White": "#e6e6e6", "Green": "#3ddc4a", "Blue": "#4aa3ff", "Purple": "#b46cff", "Orange": "#ff9a2e", "Cyan": "#3ff0f0",
}


## mark: 0 = Normal, 1+ = that Mark (mark ladder spec L15).
## bonus_chance: extra super rare recipe luck on top of feats and clears (weekly goals, WG7).
static func roll(table: LootTable, boss_id: String, mark: int, feats_done: int, clears: int, won_recipes: Array, rng: RandomNumberGenerator, party_size: int = 1, bonus_chance: float = 0.0) -> Dictionary:
	var b: Dictionary = table.bosses[boss_id]
	var items: Array[Dictionary] = []
	# Every drop uses the gear / materials / both split. 1 to 2 players get 1 drop, 3 get 2,
	# with a small chance of one extra.
	for _d in drop_count(table, party_size, rng):
		var r := rng.randf()
		var give_gear := r < table.gear_chance + table.both_chance
		var give_mats := r >= table.gear_chance
		if give_gear:
			items.append(_gear(table, b, mark, rng))
		if give_mats:
			items.append_array(_mats(table, b, rng))
	# Rare best-in-slot enchant recipe for your class: group roll, boosted by Wyrd luck if not owned yet.
	var recipe: String = b["recipe"]
	var chance := table.recipe_base_chance
	var owned := recipe in won_recipes
	if not owned:
		chance += table.feat_bonus_per_feat * feats_done + table.clear_bonus_per_clear * clears + bonus_chance
	var won := rng.randf() < chance
	if won:
		items.append({"kind": "recipe", "name": "Recipe: " + recipe})
	var lines: Array[String] = []
	for it in items:
		lines.append(describe(it))
	lines.append("[color=#9aa]Recipe roll chance this kill: %.2f%%%s[/color]" % [chance * 100.0, " (already owned)" if owned else ""])
	return {"items": items, "lines": lines, "recipe_won": recipe if won else ""}


## How many drops a boss kill gives for this party size.
static func drop_count(table: LootTable, party_size: int, rng: RandomNumberGenerator) -> int:
	var i := clampi(party_size, 1, table.drops_by_party_size.size()) - 1
	var n := table.drops_by_party_size[i]
	if rng.randf() < table.extra_drop_chance:
		n += 1
	return n


## One line of BBCode for the loot window and the bag.
static func describe(it: Dictionary) -> String:
	match it.get("kind"):
		"gear":
			return "[color=%s]%s[/color] (%s %s, item level %d)  %s" % [RARITY_COLORS.get(it["rarity"], "#fff"), ShownNames.of_item(it), it["rarity"], it["slot"], int(it["item_level"]), it["stats"]]
		"material":
			var color := "#7fd3ff" if String(it["name"]).begins_with(RuneFusion.STONE_PREFIX) else "#ddd"
			return "[color=%s]%s[/color] x%d" % [color, ShownNames.of_item(it), int(it["count"])]
		"recipe":
			return "[color=#ff9a2e]%s[/color]" % ShownNames.of_item(it)
	return ShownNames.of_item(it)


static func _gear(table: LootTable, b: Dictionary, mark: int, rng: RandomNumberGenerator) -> Dictionary:
	var marked := mark >= 1
	var item_names: Array = b["items"]
	var slot_names: Array = b["slots"]
	var i := rng.randi_range(0, item_names.size() - 1)
	var item: String = item_names[i]
	var slot: String = slot_names[i]
	var rarity := _pick_rarity(b["rarity"], rng)
	if marked:
		var idx := table.rarity_order.find(rarity)
		rarity = table.rarity_order[mini(idx + 1, 3)]
	# Chase items (Hrafnkel only)
	if b.has("orange") and rng.randf() < float(b.get("orange_chance", 0.0)):
		item = b["orange"]
		slot = "Head"
		rarity = "Orange"
	if marked and b.has("cyan") and rng.randf() < float(b.get("cyan_chance", 0.0)):
		item = b["cyan"]
		slot = "Weapon"
		rarity = "Cyan"
	return {"kind": "gear", "name": item, "rarity": rarity, "slot": slot,
		"item_level": table.base_item_level + item_level_bonus(mark), "stats": roll_stats(table, rng)}


## Extra item levels for a Mark: +5 at Mark 1, +2 per Mark above (numbers in data/difficulty/marks.tres).
static func item_level_bonus(mark: int) -> int:
	var ladder := MarkLadder.load_default()
	return ladder.item_level_bonus(mark) if ladder != null else 0


static func _pick_rarity(odds: Dictionary, rng: RandomNumberGenerator) -> String:
	var r := rng.randf()
	var acc := 0.0
	var last := ""
	for k: String in odds.keys():
		acc += float(odds[k])
		last = k
		if r < acc:
			return k
	return last


## Two random secondary stats from the table's weighted pool, as text.
static func roll_stats(table: LootTable, rng: RandomNumberGenerator) -> String:
	var pool: Dictionary = table.stat_weights.duplicate()
	var parts: Array[String] = []
	for n in 2:
		var total := 0.0
		for k in pool:
			total += float(pool[k])
		var r := rng.randf() * total
		var pick := ""
		for k: String in pool.keys():
			r -= float(pool[k])
			if r <= 0.0:
				pick = k
				break
		if pick == "":
			pick = pool.keys()[0]
		pool.erase(pick)
		parts.append("+%d %s" % [int(40.0 * rng.randf_range(0.8, 1.2)), pick])
	return ", ".join(parts)


static func _mats(table: LootTable, b: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_add_mat(out, table.common_material, rng.randi_range(table.common_count.x, table.common_count.y))
	_add_mat(out, table.uncommon_material, rng.randi_range(table.uncommon_count.x, table.uncommon_count.y))
	_add_mat(out, table.dungeon_material, rng.randi_range(table.dungeon_count.x, table.dungeon_count.y))
	if rng.randf() < table.rune_stone_chance:
		for n in rng.randi_range(1, 2):
			out.append({"kind": "material", "name": RuneFusion.STONE_PREFIX + pick_rune(table, b["favored_runes"], rng), "count": 1})
	if rng.randf() < table.polish_chance:
		_add_mat(out, table.polish_item, 1)
	return out


static func _add_mat(out: Array[Dictionary], mat_name: String, count: int) -> void:
	if count > 0:
		out.append({"kind": "material", "name": mat_name, "count": count})


## Favoured rune types are 3x as likely as the others.
static func pick_rune(table: LootTable, favored: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for t in table.rune_types:
		total += 3.0 if t in favored else 1.0
	var r := rng.randf() * total
	for t in table.rune_types:
		r -= 3.0 if t in favored else 1.0
		if r <= 0.0:
			return t
	return table.rune_types[0]
