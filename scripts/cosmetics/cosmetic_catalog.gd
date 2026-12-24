class_name CosmeticCatalog
extends Resource
## Every cosmetic in the game (data/cosmetics/catalog.tres).

const PATH := "res://data/cosmetics/catalog.tres"
const SLOTS: Array[StringName] = [&"head", &"outfit", &"weapon"]

@export var items: Array[CosmeticItem] = []


func find(id: StringName) -> CosmeticItem:
	for it in items:
		if it.id == id:
			return it
	return null


func of_kind(kind: CosmeticItem.Kind) -> Array[CosmeticItem]:
	var out: Array[CosmeticItem] = []
	for it in items:
		if it.kind == kind:
			out.append(it)
	return out


## Looks for one slot that this class can wear (K9).
func looks_for(slot: StringName, player_class: StringName) -> Array[CosmeticItem]:
	var out: Array[CosmeticItem] = []
	for it in items:
		if it.kind == CosmeticItem.Kind.LOOK and it.slot == slot and it.fits_class(player_class):
			out.append(it)
	return out


## Checks K14 and basic sanity. An empty list means the catalog is fine.
## loot_items: every item name the loot tables can drop. feat_ids: every feat id.
func problems(loot_items: Array, feat_ids: Array) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for it in items:
		if it.id == &"" or seen.has(it.id):
			out.append("missing or duplicate id: '%s'" % it.id)
		seen[it.id] = true
		if it.display_name == "":
			out.append("%s has no name" % it.id)
		if it.kind == CosmeticItem.Kind.LOOK and not (it.slot in SLOTS):
			out.append("%s has an unknown slot '%s'" % [it.id, it.slot])
		match it.source:
			CosmeticItem.Source.LOOT:
				if not (it.source_id in loot_items):
					out.append("%s drops from '%s', which no loot table has" % [it.id, it.source_id])
			CosmeticItem.Source.FEAT:
				if not (StringName(it.source_id) in feat_ids):
					out.append("%s needs unknown feat '%s'" % [it.id, it.source_id])
			CosmeticItem.Source.CLEARS, CosmeticItem.Source.HARD_CLEARS:
				if it.source_count < 1:
					out.append("%s needs a clear count of 1 or more" % it.id)
			CosmeticItem.Source.BOSS_KILL:
				if it.source_id == "":
					out.append("%s needs a boss id" % it.id)
	return out
