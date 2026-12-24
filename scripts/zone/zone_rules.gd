class_name ZoneRules
extends RefCounted
## Small pure rules for open zones (zone spec). No scene nodes, so they are unit tested.

const TIER_NONE := 0
const TIER_BRONZE := 1
const TIER_SILVER := 2
const TIER_GOLD := 3
const TIER_NAMES: Array[String] = ["None", "Bronze", "Silver", "Gold"]


## Z7: true when a flat position is inside any shelter ring.
static func is_sheltered(p: Vector3, shelters: Array[Vector3], radius: float) -> bool:
	for s in shelters:
		if Vector2(p.x - s.x, p.z - s.z).length() <= radius:
			return true
	return false


## Z16: Gold, Silver or Bronze from a share of the reference score (the top score or the event's
## full score, whichever is higher). Failure drops one tier. Anyone who took part gets at least
## Bronze on success.
static func tier_for(score: float, reference: float, gold_fraction: float, silver_fraction: float, succeeded: bool) -> int:
	if score <= 0.0 or reference <= 0.0:
		return TIER_NONE
	var share := score / reference
	var tier := TIER_BRONZE
	if share >= gold_fraction:
		tier = TIER_GOLD
	elif share >= silver_fraction:
		tier = TIER_SILVER
	if not succeeded:
		tier -= 1
	return tier


## Z16: the bag items a tier earns. Shared materials only (naming rule: zones carry no themed loot).
static func rewards_for(tier: int, rune_dust: Array[int], sigil_shards: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if tier <= TIER_NONE:
		return out
	var i := clampi(tier - 1, 0, rune_dust.size() - 1)
	if rune_dust[i] > 0:
		out.append({"kind": "material", "name": "Rune Dust", "count": rune_dust[i]})
	if i < sigil_shards.size() and sigil_shards[i] > 0:
		out.append({"kind": "material", "name": "Sigil Shards", "count": sigil_shards[i]})
	return out


## Z15: a wave's members: the base list plus one extra per extra participant.
static func wave_members(base: Array[StringName], extras: Array[StringName], participants: int) -> Array[StringName]:
	var out: Array[StringName] = base.duplicate()
	for i in clampi(participants - 1, 0, extras.size()):
		out.append(extras[i])
	return out


## Z12: carve speed (fraction of a ring per second) for this many players with no enemy inside.
static func carve_rate(players: int, enemies: int, carve_seconds: float, bonus_per_player: float) -> float:
	if players <= 0 or enemies > 0 or carve_seconds <= 0.0:
		return 0.0
	return (1.0 + bonus_per_player * (players - 1)) / carve_seconds
