class_name CosmeticCollection
extends RefCounted
## What the player has unlocked, and the records that unlock things (cosmetics spec K12, K14, K16).
## Pure logic: Game feeds it events and saves it.

## Cosmetic ids unlocked, as a set (id -> true). Shared by every class.
var unlocked: Dictionary = {}
## Feat ids ever completed, boss ids ever killed, loot item names ever dropped.
var feats_done: Dictionary = {}
var bosses_killed: Dictionary = {}
var looted: Dictionary = {}


func is_unlocked(id: StringName) -> bool:
	return unlocked.has(id)


func earned(it: CosmeticItem, normal_clears: int, hard_clears: int) -> bool:
	match it.source:
		CosmeticItem.Source.STARTER:
			return true
		CosmeticItem.Source.LOOT:
			return looted.has(it.source_id)
		CosmeticItem.Source.FEAT:
			return feats_done.has(it.source_id)
		CosmeticItem.Source.CLEARS:
			return normal_clears + hard_clears >= it.source_count
		CosmeticItem.Source.HARD_CLEARS:
			return hard_clears >= it.source_count
		CosmeticItem.Source.BOSS_KILL:
			return bosses_killed.has(it.source_id)
	return false


## Unlocks everything now earned and returns what is new. Nothing is ever taken away (K16).
func refresh(catalog: CosmeticCatalog, normal_clears: int, hard_clears: int) -> Array[CosmeticItem]:
	var fresh: Array[CosmeticItem] = []
	for it in catalog.items:
		if not unlocked.has(it.id) and earned(it, normal_clears, hard_clears):
			unlocked[it.id] = true
			fresh.append(it)
	return fresh


func to_save() -> Dictionary:
	return {
		"unlocked": unlocked.keys().map(func(k): return String(k)),
		"feats": feats_done.keys(), "bosses": bosses_killed.keys(), "looted": looted.keys(),
	}


static func from_save(d: Dictionary) -> CosmeticCollection:
	var c := CosmeticCollection.new()
	for k in d.get("unlocked", []):
		c.unlocked[StringName(str(k))] = true
	for k in d.get("feats", []):
		c.feats_done[str(k)] = true
	for k in d.get("bosses", []):
		c.bosses_killed[str(k)] = true
	for k in d.get("looted", []):
		c.looted[str(k)] = true
	return c
