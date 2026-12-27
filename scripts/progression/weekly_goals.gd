class_name WeeklyGoals
extends RefCounted
## The week: weekly reset, 3 weekly goals with rewards, Wyrd luck from goals and the Wyrd Cache
## (a weekly chest with up to 3 gear choices). Spec: specs/weekly-progression (WG5 to WG8).
## Pure logic: no scene nodes. Tests set `clock_override` and pass a seeded loot table.
##
## Hub API: week_id(), goals(), vault_options(), claim_vault(i), seconds_until_reset().

const SECONDS_PER_DAY := 86400
const SECONDS_PER_WEEK := 604800
## 1970-01-01 (Unix time 0) was a Thursday.
const EPOCH_WEEKDAY := 4

var tuning: ProgressionTuning
## Set by Game. Used for cache choices and paying rewards.
var equipment: Equipment
var bag: Bag
var loot_table: LootTable

## Testing: a fixed Unix time (-1 = the real clock) and extra weeks added by F8.
var clock_override: int = -1
var debug_week_offset: int = 0

## Saved state for the current week.
var week: int = -1
var counts: Dictionary = {}
var run_tiers: Array[int] = []
var paid: Array[String] = []
## Wyrd luck earned from goals, in percentage points, for good (WG7).
var wyrd_points: float = 0.0
## The cache earned last week: {from_week, tiers: [best first], options: [], claimed}.
var cache: Dictionary = {}


func _init(p_tuning: ProgressionTuning) -> void:
	tuning = p_tuning


# ---------------------------------------------------------------- the week (WG5)

func now_unix() -> int:
	var t := clock_override if clock_override >= 0 else int(Time.get_unix_time_from_system())
	return t + debug_week_offset * SECONDS_PER_WEEK


## Seconds from Unix time 0 to the first weekly reset.
func _reset_offset() -> int:
	var days := (tuning.reset_weekday - EPOCH_WEEKDAY + 7) % 7
	return days * SECONDS_PER_DAY + tuning.reset_hour_utc * 3600


## Whole weeks since the first reset (Tuesday 00:00 UTC by default). Same rule as MarkLadder.week_index.
func week_id(unix: int = -1) -> int:
	var t := now_unix() if unix < 0 else unix
	return floori(float(t - _reset_offset()) / SECONDS_PER_WEEK)


func seconds_until_reset() -> int:
	var t := now_unix()
	var next_start := (week_id(t) + 1) * SECONDS_PER_WEEK + _reset_offset()
	return next_start - t


## Starts a new week if the clock passed the reset. Returns true when it did.
func refresh() -> bool:
	var w := week_id()
	if week < 0:
		week = w
		return false
	if w <= week:
		return false
	# WG8.6: a week with clears makes a new cache, replacing an unopened old one.
	if not run_tiers.is_empty():
		var tiers := run_tiers.duplicate()
		tiers.sort()
		tiers.reverse()
		cache = {"from_week": week, "tiers": tiers, "options": [], "claimed": false}
	week = w
	counts = {}
	run_tiers.clear()
	paid.clear()
	return true


# ---------------------------------------------------------------- goals (WG6, WG7)

## WG6.1: this week's goals, picked from the weighted pool by the week number,
## so everyone sees the same ones.
func goal_defs(for_week: int = -1) -> Array[Dictionary]:
	var w := week if for_week < 0 else for_week
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(w * 7919 + 13)
	var pool: Array[Dictionary] = tuning.goal_pool.duplicate()
	var out: Array[Dictionary] = []
	while out.size() < tuning.goals_per_week and not pool.is_empty():
		var total := 0.0
		for g in pool:
			total += float(g.get("weight", 1))
		var r := rng.randf() * total
		var pick := pool.size() - 1
		for i in pool.size():
			r -= float(pool[i].get("weight", 1))
			if r <= 0.0:
				pick = i
				break
		out.append(pool[pick])
		pool.remove_at(pick)
	return out


## Goals for the board: [{id, title, progress, target, reward, done}].
func goals() -> Array[Dictionary]:
	refresh()
	var out: Array[Dictionary] = []
	for g in goal_defs():
		var target := int(g["target"])
		out.append({"id": g["id"], "title": g["title"], "progress": mini(int(counts.get(g["stat"], 0)), target),
			"target": target, "reward": reward_text(g), "done": paid.has(String(g["id"]))})
	return out


func reward_text(g: Dictionary) -> String:
	var parts: Array[String] = []
	var mats: Dictionary = g.get("materials", {})
	for m in mats:
		parts.append("%d %s" % [int(mats[m]), ShownNames.of(m)])
	parts.append("+%.2f%% Wyrd recipe luck" % tuning.wyrd_points_per_goal)
	return ", ".join(parts)


## WG6.2: a boss died. Returns the goals this completed.
func record_boss() -> Array[Dictionary]:
	refresh()
	_add(&"bosses", 1)
	return _check_goals()


## WG6.2, WG8.1: a full clear. info = {tier: 0 Normal / 1 Hard (later the Mark), feats: int, deaths: int}.
## Returns the goals this completed.
func record_run(info: Dictionary) -> Array[Dictionary]:
	refresh()
	var tier := int(info.get("tier", 0))
	run_tiers.append(tier)
	_add(&"clears", 1)
	if tier >= 1:
		_add(&"hard_clears", 1)
	_add(&"feats", int(info.get("feats", 0)))
	if int(info.get("deaths", 0)) == 0:
		_add(&"clean_clears", 1)
	return _check_goals()


func _add(stat: StringName, n: int) -> void:
	counts[String(stat)] = int(counts.get(String(stat), 0)) + n


## WG6.3: pays each goal that just reached its target, once per week. Materials go to the bag
## (if there is one) and Wyrd luck is added.
func _check_goals() -> Array[Dictionary]:
	var done: Array[Dictionary] = []
	for g in goal_defs():
		var id := String(g["id"])
		if paid.has(id) or int(counts.get(g["stat"], 0)) < int(g["target"]):
			continue
		paid.append(id)
		wyrd_points += tuning.wyrd_points_per_goal
		if bag != null:
			var mats: Dictionary = g.get("materials", {})
			for m in mats:
				bag.add({"kind": "material", "name": String(m), "count": int(mats[m])})
		done.append(g)
	return done


## Luck added to super rare recipe rolls, as a chance (0.0025 = 0.25%).
func wyrd_bonus_chance() -> float:
	return wyrd_points / 100.0


# ---------------------------------------------------------------- Wyrd Cache (WG8)

## How many cache choices a number of clears unlocks (WG8.1).
func unlocked_choices(clears: int) -> int:
	var n := 0
	for t in tuning.cache_thresholds:
		if clears >= t:
			n += 1
	return n


func clears_this_week() -> int:
	return run_tiers.size()


## True when last week's cache is waiting to be opened.
func cache_ready() -> bool:
	refresh()
	return not cache.is_empty() and not bool(cache.get("claimed", false)) and unlocked_choices(cache["tiers"].size()) > 0


## The cache's choices: [{index, unlocked, item, needs}]. Rolled once, then saved (WG8.5).
func vault_options() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not cache_ready():
		return out
	if (cache["options"] as Array).is_empty():
		cache["options"] = _roll_options()
	var opts: Array = cache["options"]
	for i in tuning.cache_thresholds.size():
		if i < opts.size():
			out.append({"index": i, "unlocked": true, "item": opts[i], "needs": ""})
		else:
			out.append({"index": i, "unlocked": false, "item": {}, "needs": "%d clears last week" % tuning.cache_thresholds[i]})
	return out


## WG8.2, WG8.7: takes choice i into the bag. Returns the item, or {} if it can't.
func claim_vault(i: int) -> Dictionary:
	var opts := vault_options()
	if i < 0 or i >= opts.size() or not opts[i]["unlocked"]:
		return {}
	var item: Dictionary = opts[i]["item"]
	if bag != null and not bag.add(item):
		return {}
	cache["claimed"] = true
	return item


func _roll_options() -> Array:
	var tiers: Array = cache["tiers"]
	var n := unlocked_choices(tiers.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(int(cache.get("from_week", 0)) * 104729 + 7)
	# WG8.3: choice 1 is Wyrd's pick (the lowest slot); the others are random different slots.
	var free_slots: Array[String] = tuning.slots.duplicate()
	var picks: Array[String] = []
	var lowest := equipment.lowest_slot() if equipment != null else free_slots[0]
	picks.append(lowest)
	free_slots.erase(lowest)
	while picks.size() < n and not free_slots.is_empty():
		var s: String = free_slots[rng.randi_range(0, free_slots.size() - 1)]
		picks.append(s)
		free_slots.erase(s)
	var out: Array = []
	for i in picks.size():
		var tier := clampi(int(tiers[i]), 0, tuning.cache_item_level_by_tier.size() - 1)
		var item := _cache_item(picks[i], tier, rng)
		if i == 0:
			item["wyrd_pick"] = true
		out.append(item)
	return out


func _cache_item(slot: String, tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var names: Array[String] = []
	if loot_table != null:
		for b in loot_table.bosses.values():
			var items: Array = b["items"]
			var slots: Array = b["slots"]
			for k in items.size():
				if String(slots[k]) == slot:
					names.append(String(items[k]))
	var item_name := ("Wyrd-touched " + slot) if names.is_empty() else names[rng.randi_range(0, names.size() - 1)]
	var rarity := tuning.cache_rarity_by_tier[mini(tier, tuning.cache_rarity_by_tier.size() - 1)]
	var weights: Dictionary = loot_table.stat_weights if loot_table != null else {}
	return GearItem.create(item_name, slot, rarity, tuning.cache_item_level_by_tier[tier], weights, rng)


# ---------------------------------------------------------------- saving

func to_save() -> Dictionary:
	return {"week": week, "counts": counts.duplicate(), "run_tiers": run_tiers.duplicate(), "paid": paid.duplicate(),
		"wyrd_points": wyrd_points, "cache": cache.duplicate(true), "debug_week_offset": debug_week_offset}


func load_from(d: Dictionary) -> void:
	week = int(d.get("week", -1))
	counts = d.get("counts", {})
	run_tiers.clear()
	for t in d.get("run_tiers", []):
		run_tiers.append(int(t))
	paid.clear()
	for p in d.get("paid", []):
		paid.append(String(p))
	wyrd_points = float(d.get("wyrd_points", 0.0))
	cache = d.get("cache", {})
	for option: Variant in cache.get("options", []):
		GearItem.bring_up_to_date(option)
	debug_week_offset = int(d.get("debug_week_offset", 0))
