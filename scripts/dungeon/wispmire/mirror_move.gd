class_name MirrorMove
extends RefCounted
## How an enemy uses one of your abilities against you (Wispmire spec W13). A Changeling can't run your
## class's real combat code, so each ability becomes the closest thing an enemy can do: your bolt stays a
## bolt you can interrupt, your cone a cone on the floor, your dash a leap at you. Pure logic.

enum Kind { BOLT, LINE, CONE, BLAST, WARD, MEND, LEAP, HUSH }


static func of(a: AbilityData) -> Kind:
	match a.slot_kind:
		"interrupt":
			return Kind.HUSH
		"movement":
			return Kind.LEAP
		"guard":
			return Kind.WARD
	match a.targeting:
		AbilityData.Targeting.AIMED_CONE:
			return Kind.CONE
		AbilityData.Targeting.AIMED_LINE:
			return Kind.LINE
		AbilityData.Targeting.GROUND:
			return Kind.BLAST
		AbilityData.Targeting.SELF:
			return Kind.MEND if a.heal > 0.0 or a.heal_per_second_fraction > 0.0 else Kind.BLAST
	if a.range_style == "melee":
		return Kind.CONE
	return Kind.BLAST if a.is_spender() else Kind.BOLT


## The ability with this id from a class's pool, or null.
static func find(class_id: StringName, ability_id: StringName) -> AbilityData:
	for a: AbilityData in ClassData.of(class_id).load_pool().values():
		if a.id == ability_id:
			return a
	return null


## Up to `limit` abilities off a bar, spread over different kinds first so a copy feels like the player.
static func pick(bar: Array[AbilityData], limit: int) -> Array[AbilityData]:
	var out: Array[AbilityData] = []
	var kinds: Array[Kind] = []
	for a in bar:
		if out.size() < limit and not of(a) in kinds:
			kinds.append(of(a))
			out.append(a)
	for a in bar:
		if out.size() < limit and not a in out:
			out.append(a)
	return out
