class_name HitInfo
extends RefCounted
## One hit of damage, passed to whatever takes it.

var amount: float = 0.0
var is_crit: bool = false
var school: StringName = &"none"
var ability_id: StringName = &""
var ability_name: String = ""
## True for builders and fillers; Morrigh's Devour cares.
var is_small: bool = true
## True for aimed abilities (cones, lines). Aimed hits break a Runeward Sentinel's Ward Glyph.
var is_aimed: bool = false
var source: Node = null


## Only aimed hits that deal damage break a Ward Glyph (an aimed heal hitting an enemy won't).
func breaks_ward() -> bool:
	return is_aimed and amount > 0.0


static func make(p_amount: float, p_school: StringName, p_ability_id: StringName = &"", p_name: String = "", p_source: Node = null) -> HitInfo:
	var h := HitInfo.new()
	h.amount = p_amount
	h.school = p_school
	h.ability_id = p_ability_id
	h.ability_name = p_name
	h.source = p_source
	return h
